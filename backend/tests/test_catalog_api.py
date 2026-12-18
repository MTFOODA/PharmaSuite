"""اختبر واجهات الكتالوج وعزل الصيدليات ببيانات اصطناعية."""

import os
from pathlib import Path
from uuid import uuid4

import pytest
from alembic.config import Config
from alembic.script import ScriptDirectory
from fastapi.testclient import TestClient
from sqlalchemy import (
    Boolean,
    Column,
    DateTime,
    Integer,
    MetaData,
    Numeric,
    String,
    Table,
    Uuid,
    create_engine,
    delete,
    insert,
    text,
)
from sqlalchemy.engine import make_url

from app import database, security
from app.catalog import _barcode_is_valid
from app.main import app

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
global_products = Table(
    "global_products",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("name_en", String(200), nullable=False),
    Column("name_ar", String(200)),
    Column("active_ingredient", String(200)),
    Column("manufacturer", String(200)),
    Column("product_kind", String(24), nullable=False),
    Column("verification_status", String(24), nullable=False),
    Column("source_label", String(100), nullable=False),
    Column("created_at", DateTime(timezone=True), nullable=False),
)
products = Table(
    "pharmacy_products",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("global_product_id", Uuid()),
    Column("category_id", Uuid()),
    Column("name_en", String(200), nullable=False),
    Column("name_ar", String(200)),
    Column("description_en", String(1000)),
    Column("description_ar", String(1000)),
    Column("product_kind", String(24), nullable=False),
    Column("verification_status", String(24), nullable=False),
    Column("listing_status", String(24), nullable=False),
    Column("selling_price", Numeric(12, 2), nullable=False),
    Column("minimum_stock", Integer(), nullable=False),
    Column("created_at", DateTime(timezone=True), nullable=False),
    Column("updated_at", DateTime(timezone=True), nullable=False),
)
categories = Table(
    "categories",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("parent_id", Uuid()),
    Column("slug", String(140), nullable=False),
    Column("name_en", String(120), nullable=False),
    Column("name_ar", String(120)),
    Column("description_en", String(500)),
    Column("description_ar", String(500)),
    Column("display_order", Integer(), nullable=False),
    Column("is_visible", Boolean(), nullable=False),
    Column("archived_at", DateTime(timezone=True)),
    Column("created_at", DateTime(timezone=True), nullable=False),
)


@pytest.fixture
def api_state(monkeypatch):
    """استخدم قاعدة PostgreSQL مهاجرة وبمعرفات اصطناعية فريدة لكل اختبار."""
    url = os.environ.get("GREENCARE_TEST_DATABASE_URL")
    if not url:
        pytest.skip("Set GREENCARE_TEST_DATABASE_URL to an isolated migrated test database")
    parsed = make_url(url)
    if (
        parsed.drivername != "postgresql+psycopg"
        or not parsed.database
        or not parsed.database.startswith("greencare_test_")
    ):
        pytest.fail("Catalog API tests require a greencare_test_ PostgreSQL database")

    engine = create_engine(url)
    owner, cashier, other_owner, no_membership = (uuid4() for _ in range(4))
    pharmacy, other_pharmacy = uuid4(), uuid4()
    approved_id, unverified_id = uuid4(), uuid4()
    with engine.begin() as connection:
        config = Config(str(Path(__file__).resolve().parents[1] / "alembic.ini"))
        head = ScriptDirectory.from_config(config).get_current_head()
        revision = connection.execute(
            text("SELECT version_num FROM alembic_version")
        ).scalar_one()
        assert revision == head
        connection.execute(
            insert(profiles),
            [{"id": user} for user in (owner, cashier, other_owner, no_membership)],
        )
        connection.execute(
            insert(pharmacies),
            [
                {"id": pharmacy, "name_en": "Test Pharmacy", "name_ar": None},
                {"id": other_pharmacy, "name_en": "Other Pharmacy", "name_ar": None},
            ],
        )
        connection.execute(
            insert(memberships),
            [
                {
                    "pharmacy_id": pharmacy,
                    "profile_id": owner,
                    "role": "owner",
                    "is_active": True,
                },
                {
                    "pharmacy_id": pharmacy,
                    "profile_id": cashier,
                    "role": "cashier",
                    "is_active": True,
                },
                {
                    "pharmacy_id": other_pharmacy,
                    "profile_id": other_owner,
                    "role": "owner",
                    "is_active": True,
                },
            ],
        )
        connection.execute(
            insert(global_products),
            [
                {
                    "id": approved_id,
                    "name_en": "Verified test supplement",
                    "name_ar": None,
                    "active_ingredient": "test compound",
                    "manufacturer": "Fictional Labs",
                    "product_kind": "health_product",
                    "verification_status": "verified",
                    "source_label": "fictional-test",
                },
                {
                    "id": unverified_id,
                    "name_en": "Unverified test supplement",
                    "name_ar": None,
                    "active_ingredient": "test compound",
                    "manufacturer": "Fictional Labs",
                    "product_kind": "health_product",
                    "verification_status": "unverified",
                    "source_label": "fictional-test",
                },
            ],
        )

    monkeypatch.setattr(database, "get_engine", lambda: engine)
    subjects = {"id": owner}
    app.dependency_overrides[security.authenticated_subject] = lambda: subjects["id"]
    try:
        with TestClient(app) as client:
            yield client, engine, subjects, {
                "owner": owner,
                "cashier": cashier,
                "other_owner": other_owner,
                "no_membership": no_membership,
                "pharmacy": pharmacy,
                "other_pharmacy": other_pharmacy,
                "approved_global": approved_id,
                "unverified_global": unverified_id,
            }
    finally:
        app.dependency_overrides.clear()
        with engine.begin() as connection:
            connection.execute(
                delete(products).where(products.c.pharmacy_id == pharmacy)
            )
            connection.execute(
                delete(categories).where(categories.c.pharmacy_id == pharmacy)
            )
            connection.execute(
                delete(memberships).where(
                    memberships.c.profile_id.in_(
                        (owner, cashier, other_owner, no_membership)
                    )
                )
            )
            connection.execute(
                delete(pharmacies).where(
                    pharmacies.c.id.in_((pharmacy, other_pharmacy))
                )
            )
            connection.execute(
                delete(profiles).where(
                    profiles.c.id.in_((owner, cashier, other_owner, no_membership))
                )
            )
            connection.execute(
                delete(global_products).where(
                    global_products.c.id.in_((approved_id, unverified_id))
                )
            )
        engine.dispose()


def _create_category(client, pharmacy_id, **overrides):
    """أنشئ فئة اختبارية من خلال واجهة HTTP."""
    payload = {
        "slug": f"test-{uuid4().hex[:12]}",
        "name_en": "Test category",
        "name_ar": "فئة اختبار",
    }
    payload.update(overrides)
    return client.post(f"/v1/pharmacies/{pharmacy_id}/categories", json=payload)


def _create_product(client, pharmacy_id, **overrides):
    """أنشئ مسودة منتج اختبارية من خلال واجهة HTTP."""
    payload = {
        "name_en": "Test medicine",
        "product_kind": "medicine",
        "selling_price": "1.25",
        "minimum_stock": 2,
    }
    payload.update(overrides)
    return client.post(f"/v1/pharmacies/{pharmacy_id}/products", json=payload)


def test_categories_and_role_denial_are_tenant_scoped(api_state):
    """يعزل الفئات ويمنع دور الصندوق وغير الأعضاء من إدارة الكتالوج."""
    client, _, subjects, data = api_state
    pharmacy_id = data["pharmacy"]
    created = _create_category(client, pharmacy_id)
    assert created.status_code == 201
    assert created.json()["name_ar"] == "فئة اختبار"
    assert client.get(f"/v1/pharmacies/{pharmacy_id}/categories").json() == [
        created.json()
    ]

    subjects["id"] = data["cashier"]
    assert _create_category(client, pharmacy_id).status_code == 403
    subjects["id"] = data["no_membership"]
    assert _create_category(client, pharmacy_id).status_code == 404
    subjects["id"] = data["owner"]
    assert client.get(
        f"/v1/pharmacies/{data['other_pharmacy']}/categories"
    ).status_code == 404


def test_products_start_as_drafts_and_updates_validate_required_nulls(api_state):
    """يبدأ المنتج غير موثق كمسودة ويرفض النشر أو null غير صالح."""
    client, _, _, data = api_state
    pharmacy_id = data["pharmacy"]
    product = _create_product(client, pharmacy_id)
    assert product.status_code == 201
    product_id = product.json()["id"]
    assert product.json()["verification_status"] == "unverified"
    assert product.json()["listing_status"] == "draft"

    rejected_extra = _create_product(
        client, pharmacy_id, verification_status="verified"
    )
    assert rejected_extra.status_code == 422
    assert client.post(
        f"/v1/pharmacies/{pharmacy_id}/products/{product_id}/publish"
    ).status_code == 409
    assert client.patch(
        f"/v1/pharmacies/{pharmacy_id}/products/{product_id}",
        json={"selling_price": None},
    ).status_code == 422
    assert client.patch(
        f"/v1/pharmacies/{pharmacy_id}/products/{product_id}",
        json={"minimum_stock": None},
    ).status_code == 422
    assert client.patch(
        f"/v1/pharmacies/{pharmacy_id}/products/{product_id}",
        json={"name_en": None},
    ).status_code == 422

    updated = client.patch(
        f"/v1/pharmacies/{pharmacy_id}/products/{product_id}",
        json={"selling_price": "2.10", "description_en": None},
    )
    assert updated.status_code == 200
    assert updated.json()["selling_price"] == "2.10"
    assert updated.json()["description_en"] is None
    assert client.get(
        f"/v1/pharmacies/{pharmacy_id}/products", params={"query": "medicine"}
    ).json()[0]["id"] == product_id


def test_barcode_validation_conflicts_and_lookup_are_tenant_scoped(api_state):
    """يتحقق من أرقام الفحص ويرفض التكرار ولا يكشف باركود مستأجر آخر."""
    client, _, _, data = api_state
    pharmacy_id = data["pharmacy"]
    product = _create_product(client, pharmacy_id).json()
    base = f"/v1/pharmacies/{pharmacy_id}/products/{product['id']}/barcodes"
    payload = {"barcode": "4006381333931", "format": "ean13"}
    added = client.post(base, json=payload)
    assert added.status_code == 201
    assert added.json()["product"]["id"] == product["id"]
    duplicate = client.post(base, json=payload)
    assert duplicate.status_code == 409
    invalid = client.post(base, json={"barcode": "4006381333932", "format": "ean13"})
    assert invalid.status_code == 422
    assert client.get(
        f"/v1/pharmacies/{pharmacy_id}/products/by-barcode/4006381333931"
    ).json()["barcode"] == "4006381333931"
    assert client.get(
        f"/v1/pharmacies/{data['other_pharmacy']}/products/by-barcode/4006381333931"
    ).status_code == 404


def test_local_catalog_search_excludes_unverified_reference_rows(api_state):
    """لا يعرض البحث المرجعي سوى السجلات المعتمدة محلياً."""
    client, _, _, data = api_state
    response = client.get(
        f"/v1/pharmacies/{data['pharmacy']}/global-catalog",
        params={"query": "test compound"},
    )
    assert response.status_code == 200
    assert [row["id"] for row in response.json()] == [str(data["approved_global"])]
    assert client.get(
        f"/v1/pharmacies/{data['pharmacy']}/global-catalog", params={"query": "  "}
    ).status_code == 422


@pytest.mark.parametrize(
    ("barcode", "barcode_format", "valid"),
    [
        ("96385074", "ean8", True),
        ("96385075", "ean8", False),
        ("4006381333931", "ean13", True),
        ("4006381333932", "ean13", False),
        ("036000291452", "upca", True),
        ("036000291453", "upca", False),
        ("04252614", "upce", True),
        ("04252615", "upce", False),
        ("AB 12", "code128", True),
        ("AB\n12", "code128", False),
        ("(01)09506000134352", "gs1", True),
    ],
)
def test_barcode_check_vectors(barcode, barcode_format, valid):
    """تحقق من أمثلة رقم التحقق وصيغ الإدخال المقبولة."""
    assert _barcode_is_valid(barcode, barcode_format) is valid
