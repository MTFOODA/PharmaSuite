"""اختبر عزل عضوية الصيدلية والتحقق من الأدوار دون بيانات حقيقية."""

import os
from datetime import datetime, timedelta, timezone
from pathlib import Path
from uuid import UUID

import jwt
import pytest
from alembic.config import Config
from alembic.script import ScriptDirectory
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi import Depends, FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import (
    Boolean,
    Column,
    MetaData,
    String,
    Table,
    Uuid,
    create_engine,
    insert,
    text,
    update,
)
from sqlalchemy.engine import make_url
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.pool import StaticPool

from app import database, security
from app.main import app as main_app
from app.pharmacies import StaffRole, require_pharmacy_roles, router

USER = UUID("11111111-1111-4111-8111-111111111111")
OTHER_USER = UUID("22222222-2222-4222-8222-222222222222")
OWNER_PHARMACY = UUID("aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa")
CASHIER_PHARMACY = UUID("bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb")
INACTIVE_PHARMACY = UUID("cccccccc-cccc-4ccc-8ccc-cccccccccccc")
OTHER_PHARMACY = UUID("dddddddd-dddd-4ddd-8ddd-dddddddddddd")

metadata = MetaData()
profiles = Table("profiles", metadata, Column("id", Uuid(), primary_key=True))
pharmacies = Table(
    "pharmacies",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("name_en", String(200), nullable=False),
    Column("name_ar", String(200)),
)
memberships = Table(
    "pharmacy_memberships",
    metadata,
    Column("pharmacy_id", Uuid(), primary_key=True),
    Column("profile_id", Uuid(), primary_key=True),
    Column("role", String(32), nullable=False),
    Column("is_active", Boolean(), nullable=False),
)


@pytest.fixture(params=["sqlite", "postgresql"])
def connection(request):
    """استخدم معاملة متراجعة وقاعدة اختبار معزولة عند اختبار PostgreSQL."""
    if request.param == "sqlite":
        engine = create_engine(
            "sqlite://",
            connect_args={"check_same_thread": False},
            poolclass=StaticPool,
        )
        metadata.create_all(engine)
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
        engine = create_engine(url)

    with engine.connect() as conn:
        transaction = conn.begin()
        try:
            if request.param == "postgresql":
                config = Config(str(Path(__file__).resolve().parents[1] / "alembic.ini"))
                head = ScriptDirectory.from_config(config).get_current_head()
                revision = conn.execute(
                    text("SELECT version_num FROM alembic_version")
                ).scalar_one()
                assert revision == head
            conn.execute(insert(profiles), [{"id": USER}, {"id": OTHER_USER}])
            conn.execute(
                insert(pharmacies),
                [
                    {"id": OWNER_PHARMACY, "name_en": "Owner", "name_ar": None},
                    {"id": CASHIER_PHARMACY, "name_en": "Cashier", "name_ar": None},
                    {"id": INACTIVE_PHARMACY, "name_en": "Inactive", "name_ar": None},
                    {"id": OTHER_PHARMACY, "name_en": "Other", "name_ar": None},
                ],
            )
            conn.execute(
                insert(memberships),
                [
                    {
                        "pharmacy_id": OWNER_PHARMACY,
                        "profile_id": USER,
                        "role": "owner",
                        "is_active": True,
                    },
                    {
                        "pharmacy_id": CASHIER_PHARMACY,
                        "profile_id": USER,
                        "role": "cashier",
                        "is_active": True,
                    },
                    {
                        "pharmacy_id": INACTIVE_PHARMACY,
                        "profile_id": USER,
                        "role": "owner",
                        "is_active": False,
                    },
                    {
                        "pharmacy_id": OTHER_PHARMACY,
                        "profile_id": OTHER_USER,
                        "role": "owner",
                        "is_active": True,
                    },
                ],
            )
            yield conn
        finally:
            transaction.rollback()
    engine.dispose()


@pytest.fixture
def client(connection):
    """اختبر المسارات الحقيقية مع حارس أدوار إضافي للاختبار فقط."""
    application = FastAPI()
    application.include_router(router)

    @application.get("/v1/pharmacies/{pharmacy_id}/owner-only")
    def owner_only(
        membership=Depends(require_pharmacy_roles(StaffRole.OWNER)),
    ):
        return {"role": membership.role}

    application.dependency_overrides[security.authenticated_subject] = lambda: USER
    application.dependency_overrides[database.get_connection] = lambda: connection
    with TestClient(application) as test_client:
        yield test_client


def test_list_returns_only_subjects_active_memberships(client):
    """لا يؤثر معرف مستخدم مرسل في الطلب على العضويات المعروضة."""
    response = client.get("/v1/pharmacies", params={"user_id": str(OTHER_USER)})
    assert response.status_code == 200
    assert response.json() == [
        {
            "pharmacy_id": str(OWNER_PHARMACY),
            "name_en": "Owner",
            "name_ar": None,
            "role": "owner",
        },
        {
            "pharmacy_id": str(CASHIER_PHARMACY),
            "name_en": "Cashier",
            "name_ar": None,
            "role": "cashier",
        },
    ]


def test_customer_without_membership_receives_empty_list(client):
    """يرى العميل بلا عضوية قائمة فارغة لا صيدليات الآخرين."""
    client.app.dependency_overrides[security.authenticated_subject] = lambda: UUID(int=0)
    response = client.get("/v1/pharmacies")
    assert response.status_code == 200
    assert response.json() == []


@pytest.mark.parametrize("pharmacy_id", [INACTIVE_PHARMACY, OTHER_PHARMACY, UUID(int=0)])
def test_inactive_and_cross_tenant_memberships_are_indistinguishable(client, pharmacy_id):
    """لا يكشف الرفض وجود صيدلية أخرى أو عضوية غير فعالة."""
    response = client.get(f"/v1/pharmacies/{pharmacy_id}")
    assert response.status_code == 404
    assert response.json() == {"detail": "Not found"}


def test_active_membership_returns_only_own_role(client):
    """يعرض المسار دور العضوية الفعالة الخاصة بالمستخدم."""
    response = client.get(f"/v1/pharmacies/{CASHIER_PHARMACY}")
    assert response.status_code == 200
    assert response.json()["role"] == "cashier"


def test_role_guard_allows_only_explicitly_permitted_active_members(client):
    """تتطلب العملية التجريبية دور المالك وعضوية فعالة معاً."""
    assert client.get(f"/v1/pharmacies/{OWNER_PHARMACY}/owner-only").status_code == 200
    assert client.get(f"/v1/pharmacies/{CASHIER_PHARMACY}/owner-only").status_code == 403
    assert client.get(f"/v1/pharmacies/{INACTIVE_PHARMACY}/owner-only").status_code == 404
    assert client.get(f"/v1/pharmacies/{OTHER_PHARMACY}/owner-only").status_code == 404


def test_membership_revocation_is_observed_on_next_request(client, connection):
    """يمنع إلغاء العضوية الوصول في الطلب التالي مباشرة."""
    assert client.get(f"/v1/pharmacies/{OWNER_PHARMACY}/owner-only").status_code == 200
    connection.execute(
        update(memberships)
        .where(
            memberships.c.pharmacy_id == OWNER_PHARMACY,
            memberships.c.profile_id == USER,
        )
        .values(is_active=False)
    )
    assert client.get(f"/v1/pharmacies/{OWNER_PHARMACY}").status_code == 404
    assert client.get(f"/v1/pharmacies/{OWNER_PHARMACY}/owner-only").status_code == 404


def test_role_change_is_observed_on_next_request(client, connection):
    """يمنع تغيير الدور استخدام صلاحية المالك في الطلب التالي."""
    assert client.get(f"/v1/pharmacies/{OWNER_PHARMACY}/owner-only").status_code == 200
    connection.execute(
        update(memberships)
        .where(
            memberships.c.pharmacy_id == OWNER_PHARMACY,
            memberships.c.profile_id == USER,
        )
        .values(role="cashier")
    )
    assert client.get(f"/v1/pharmacies/{OWNER_PHARMACY}/owner-only").status_code == 403


def test_role_guard_requires_an_explicit_role():
    """لا يمكن إنشاء حارس بصلاحيات غير محددة."""
    with pytest.raises(ValueError):
        require_pharmacy_roles()


def test_real_endpoints_reject_missing_access_token():
    """ترفض مسارات التطبيق الحقيقية الطلبات غير المصادقة."""
    with TestClient(main_app) as client:
        assert client.get("/v1/pharmacies").status_code == 401
        assert client.get(f"/v1/pharmacies/{OWNER_PHARMACY}").status_code == 401


def test_signed_token_subject_controls_membership_lookup(client, monkeypatch):
    """يحدد الرمز الموقع صاحب العضوية مهما كانت معلمات العميل."""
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
    del client.app.dependency_overrides[security.authenticated_subject]
    token = jwt.encode(
        {
            "iss": "https://example.test/auth/v1",
            "aud": "authenticated",
            "sub": str(OTHER_USER),
            "role": "authenticated",
            "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
        },
        private_key,
        algorithm="ES256",
        headers={"kid": "test-key"},
    )
    response = client.get(
        "/v1/pharmacies",
        params={"user_id": str(USER)},
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 200
    assert [item["pharmacy_id"] for item in response.json()] == [str(OTHER_PHARMACY)]
    assert client.get(
        f"/v1/pharmacies/{OWNER_PHARMACY}",
        headers={"Authorization": f"Bearer {token}"},
    ).status_code == 404


def test_database_failure_returns_sanitized_503(monkeypatch, caplog):
    """لا تتضمن الاستجابة أو السجل تفاصيل فشل الاتصال الحساسة."""
    def fail():
        raise SQLAlchemyError("sensitive connection details")

    monkeypatch.setattr(database, "get_engine", fail)
    main_app.dependency_overrides[security.authenticated_subject] = lambda: USER
    try:
        with TestClient(main_app) as client:
            response = client.get("/v1/pharmacies")
        assert response.status_code == 503
        assert "sensitive connection details" not in response.text
        assert "sensitive connection details" not in caplog.text
    finally:
        main_app.dependency_overrides.clear()
