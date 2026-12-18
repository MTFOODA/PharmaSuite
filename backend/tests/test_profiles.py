"""اختبر إنشاء الملف الشخصي وعزل المستخدمين دون بيانات حقيقية."""

import os
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from pathlib import Path
from threading import Barrier
from uuid import uuid4

import jwt
import pytest
from alembic.config import Config
from alembic.script import ScriptDirectory
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi.testclient import TestClient
from sqlalchemy import (
    Boolean,
    Column,
    MetaData,
    String,
    Table,
    Uuid,
    create_engine,
    delete,
    event,
    func,
    select,
    text,
)
from sqlalchemy.engine import make_url
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.pool import StaticPool

from app import database, profiles as profile_api, security
from app.main import app

metadata = MetaData()
profiles = Table(
    "profiles",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("display_name", String(200)),
)
memberships = Table(
    "pharmacy_memberships",
    metadata,
    Column("pharmacy_id", Uuid(), primary_key=True),
    Column("profile_id", Uuid(), primary_key=True),
    Column("role", String(32), nullable=False),
    Column("is_active", Boolean(), nullable=False),
)


@pytest.fixture
def subjects():
    """استخدم معرفات جديدة لكل اختبار لتجنب ملامسة أي سجلات أخرى."""
    return (uuid4(), uuid4())


@pytest.fixture(params=["sqlite", "postgresql"])
def engine(request, subjects):
    """استخدم قاعدة مؤقتة مستقلة وامسح سجلات الاختبار المحددة فقط."""
    if request.param == "sqlite":
        result = create_engine(
            "sqlite://",
            connect_args={"check_same_thread": False},
            poolclass=StaticPool,
        )
        metadata.create_all(result)
    else:
        url = os.environ.get("GREENCARE_TEST_DATABASE_URL")
        if not url:
            pytest.skip(
                "Set GREENCARE_TEST_DATABASE_URL to an isolated migrated test database"
            )
        parsed = make_url(url)
        if (
            parsed.drivername != "postgresql+psycopg"
            or not parsed.database
            or not parsed.database.startswith("greencare_test_")
        ):
            pytest.fail("PostgreSQL tests require a greencare_test_ database")
        result = create_engine(url)
        with result.connect() as connection:
            config = Config(str(Path(__file__).resolve().parents[1] / "alembic.ini"))
            head = ScriptDirectory.from_config(config).get_current_head()
            revision = connection.execute(
                text("SELECT version_num FROM alembic_version")
            ).scalar_one()
            assert revision == head
    try:
        yield result
    finally:
        with result.begin() as connection:
            connection.execute(delete(profiles).where(profiles.c.id.in_(subjects)))
        result.dispose()


@pytest.fixture
def client(engine, subjects, monkeypatch):
    """نفذ مسارات التطبيق الفعلية باتصال قاعدة الاختبار."""
    monkeypatch.setattr(database, "get_engine", lambda: engine)
    app.dependency_overrides[security.authenticated_subject] = lambda: subjects[0]
    try:
        with TestClient(app) as test_client:
            yield test_client
    finally:
        app.dependency_overrides.clear()


def test_missing_profile_and_idempotent_provisioning(client, engine, subjects):
    """ينشئ التكرار ملفاً واحداً ويحافظ على الاسم الأول."""
    assert client.get("/v1/me/profile").status_code == 404
    first = client.post("/v1/me/profile", json={"display_name": "  مستخدم  "})
    assert first.status_code == 200
    assert first.json() == {"user_id": str(subjects[0]), "display_name": "مستخدم"}
    retry = client.post("/v1/me/profile", json={"display_name": "Replacement"})
    assert retry.status_code == 200
    assert retry.json() == first.json()
    assert client.get("/v1/me/profile").json() == first.json()
    with engine.connect() as connection:
        assert connection.execute(
            select(func.count())
            .select_from(profiles)
            .where(profiles.c.id == subjects[0])
        ).scalar_one() == 1
        assert connection.execute(
            select(func.count())
            .select_from(memberships)
            .where(memberships.c.profile_id == subjects[0])
        ).scalar_one() == 0


@pytest.mark.parametrize(
    "payload",
    [
        {"user_id": str(uuid4())},
        {"role": "owner"},
        {"pharmacy_id": str(uuid4())},
        {"display_name": "   "},
        {"display_name": "\x00"},
        {"display_name": "x" * 201},
    ],
)
def test_rejects_identity_privilege_and_invalid_name_fields(client, payload):
    """لا يقبل إنشاء الملف هوية أو دوراً من العميل أو اسماً غير صالح."""
    assert client.post("/v1/me/profile", json=payload).status_code == 422
    assert client.get("/v1/me/profile").status_code == 404


def test_name_limit_applies_after_trimming(client):
    """يقبل الاسم بطول مئتي حرف بعد إزالة المسافات المحيطة."""
    response = client.post(
        "/v1/me/profile", json={"display_name": f"  {'x' * 200}  "}
    )
    assert response.status_code == 200
    assert response.json()["display_name"] == "x" * 200


def test_each_subject_can_access_only_its_own_profile(client, subjects):
    """لا يغير معرف مرسل في الطلب هوية الملف المطلوب."""
    assert client.post("/v1/me/profile", json={"display_name": "First"}).status_code == 200
    app.dependency_overrides[security.authenticated_subject] = lambda: subjects[1]
    assert client.get(
        "/v1/me/profile", params={"user_id": str(subjects[0])}
    ).status_code == 404
    second = client.post("/v1/me/profile", json={})
    assert second.status_code == 200
    assert second.json() == {"user_id": str(subjects[1]), "display_name": None}
    app.dependency_overrides[security.authenticated_subject] = lambda: subjects[0]
    assert client.get("/v1/me/profile").json()["display_name"] == "First"


def test_failure_after_insert_rolls_back_and_hides_database_details(
    client, engine, subjects, monkeypatch, caplog
):
    """يتراجع الإدراج عند فشل المعاملة دون كشف تفاصيل قاعدة البيانات."""
    def fail(_connection, _subject):
        raise SQLAlchemyError("sensitive connection details")

    monkeypatch.setattr(profile_api, "_find_profile", fail)
    response = client.post("/v1/me/profile", json={})
    assert response.status_code == 503
    assert "sensitive connection details" not in response.text
    assert "sensitive connection details" not in caplog.text
    with engine.connect() as connection:
        assert connection.execute(
            select(profiles.c.id).where(profiles.c.id == subjects[0])
        ).first() is None


def test_commit_failure_does_not_return_success(client, engine, subjects):
    """لا تعيد الواجهة نجاحاً إذا تعذر تثبيت المعاملة."""
    def reject_commit(_connection):
        raise SQLAlchemyError("commit failed")

    event.listen(engine, "commit", reject_commit)
    try:
        response = client.post("/v1/me/profile", json={})
    finally:
        event.remove(engine, "commit", reject_commit)
    assert response.status_code == 503
    with engine.connect() as connection:
        assert connection.execute(
            select(profiles.c.id).where(profiles.c.id == subjects[0])
        ).first() is None


def test_signed_token_subject_identifies_profile(client, subjects, monkeypatch):
    """يحدد الرمز الموقع الملف حتى عند إرسال معرف مستخدم آخر."""
    private_key = ec.generate_private_key(ec.SECP256R1())
    public_key = jwt.PyJWK.from_json(
        jwt.algorithms.ECAlgorithm.to_jwk(private_key.public_key())
    )

    class TestKeys:
        def get_signing_key_from_jwt(self, _token):
            return public_key

    monkeypatch.setattr(
        security,
        "_verification_config",
        lambda: ("https://example.test/auth/v1", "authenticated", TestKeys()),
    )
    del app.dependency_overrides[security.authenticated_subject]
    token = jwt.encode(
        {
            "iss": "https://example.test/auth/v1",
            "aud": "authenticated",
            "sub": str(subjects[1]),
            "role": "authenticated",
            "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
        },
        private_key,
        algorithm="ES256",
        headers={"kid": "test-key"},
    )
    response = client.post(
        "/v1/me/profile",
        params={"user_id": str(subjects[0])},
        headers={"Authorization": f"Bearer {token}"},
        json={},
    )
    assert response.status_code == 200
    assert response.json() == {"user_id": str(subjects[1]), "display_name": None}


def test_unauthenticated_profile_requests_are_rejected():
    """ترفض واجهة الملف الشخصي الطلبات غير المصادقة."""
    with TestClient(app) as client:
        assert client.get("/v1/me/profile").status_code == 401
        assert client.post("/v1/me/profile", json={}).status_code == 401


def test_concurrent_provisioning_returns_one_persisted_profile(
    client, engine, subjects
):
    """تنتج الطلبات المتزامنة في PostgreSQL ملفاً واحداً بالاسم نفسه."""
    if engine.dialect.name != "postgresql":
        pytest.skip("Concurrent provisioning requires PostgreSQL")
    barrier = Barrier(2)

    def provision(name):
        barrier.wait(timeout=10)
        return client.post("/v1/me/profile", json={"display_name": name})

    with ThreadPoolExecutor(max_workers=2) as pool:
        first = pool.submit(provision, "First")
        second = pool.submit(provision, "Second")
        responses = [first.result(timeout=20), second.result(timeout=20)]
    assert [response.status_code for response in responses] == [200, 200]
    assert responses[0].json() == responses[1].json()
    assert responses[0].json()["display_name"] in {"First", "Second"}
    with engine.connect() as connection:
        assert connection.execute(
            select(func.count())
            .select_from(profiles)
            .where(profiles.c.id == subjects[0])
        ).scalar_one() == 1
