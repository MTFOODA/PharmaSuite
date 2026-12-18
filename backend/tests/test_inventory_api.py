"""اختبر معاملات استلام المخزون وتوافر الدفعات ببيانات اصطناعية."""

import os
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta, timezone
from decimal import Decimal
from pathlib import Path
from threading import Barrier
from uuid import UUID, uuid4

import pytest
from alembic.config import Config
from alembic.script import ScriptDirectory
from fastapi.testclient import TestClient
from sqlalchemy import (
    Boolean,
    Column,
    Date,
    DateTime,
    Integer,
    MetaData,
    Numeric,
    String,
    Table,
    Uuid,
    create_engine,
    event,
    func,
    insert,
    select,
    text,
    update,
)
from sqlalchemy.engine import make_url
from sqlalchemy.exc import SQLAlchemyError

from app import database, security
from app.database import get_engine as configured_engine
from app.main import app

metadata = MetaData()
profiles = Table(
    "profiles",
    metadata,
    Column("id", Uuid(), primary_key=True),
)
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
barcodes = Table(
    "product_barcodes",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("pharmacy_product_id", Uuid(), nullable=False),
    Column("barcode", String(64), nullable=False),
    Column("format", String(16), nullable=False),
)
locations = Table(
    "stock_locations",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("name", String(120), nullable=False),
    Column("location_type", String(24), nullable=False),
    Column("is_active", Boolean(), nullable=False),
    Column("created_at", DateTime(timezone=True), nullable=False),
)
positions = Table(
    "storage_positions",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("location_id", Uuid(), nullable=False),
    Column("code", String(40), nullable=False),
    Column("description", String(200)),
    Column("is_active", Boolean(), nullable=False),
)
batches = Table(
    "inventory_batches",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("pharmacy_product_id", Uuid(), nullable=False),
    Column("lot_number", String(100), nullable=False),
    Column("expires_on", Date()),
    Column("received_quantity", Integer(), nullable=False),
    Column("unit_cost", Numeric(12, 2), nullable=False),
    Column("created_at", DateTime(timezone=True), nullable=False),
)
balances = Table(
    "inventory_balances",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("batch_id", Uuid(), nullable=False),
    Column("location_id", Uuid(), nullable=False),
    Column("storage_position_id", Uuid()),
    Column("quantity_on_hand", Integer(), nullable=False),
    Column("quantity_reserved", Integer(), nullable=False),
    Column("updated_at", DateTime(timezone=True), nullable=False),
)
thresholds = Table(
    "product_location_thresholds",
    metadata,
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("pharmacy_product_id", Uuid(), nullable=False),
    Column("location_id", Uuid(), nullable=False),
    Column("minimum_stock", Integer(), nullable=False),
)
stock_alerts = Table(
    "stock_alerts",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("location_id", Uuid()),
    Column("pharmacy_product_id", Uuid(), nullable=False),
    Column("alert_type", String(20), nullable=False),
    Column("condition_key", String(240), nullable=False),
    Column("message", String(500)),
    Column("created_at", DateTime(timezone=True), nullable=False),
    Column("resolved_at", DateTime(timezone=True)),
)
movements = Table(
    "stock_movements",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("batch_id", Uuid(), nullable=False),
    Column("location_id", Uuid(), nullable=False),
    Column("movement_type", String(24), nullable=False),
    Column("quantity_delta", Integer(), nullable=False),
    Column("idempotency_key", Uuid(), nullable=False),
    Column("line_number", Integer(), nullable=False),
    Column("actor_profile_id", Uuid(), nullable=False),
    Column("reference", String(120)),
    Column("created_at", DateTime(timezone=True), nullable=False),
)
stock_transfers = Table(
    "stock_transfers",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("source_location_id", Uuid(), nullable=False),
    Column("destination_location_id", Uuid(), nullable=False),
    Column("status", String(20), nullable=False),
    Column("idempotency_key", Uuid(), nullable=False),
    Column("created_by", Uuid(), nullable=False),
    Column("created_at", DateTime(timezone=True), nullable=False),
    Column("received_at", DateTime(timezone=True)),
    Column("note", String(500)),
    Column("request_hash", String(64)),
)
stock_transfer_items = Table(
    "stock_transfer_items",
    metadata,
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("transfer_id", Uuid(), primary_key=True),
    Column("line_number", Integer(), primary_key=True),
    Column("batch_id", Uuid(), nullable=False),
    Column("source_location_id", Uuid(), nullable=False),
    Column("destination_location_id", Uuid(), nullable=False),
    Column("source_storage_position_id", Uuid()),
    Column("destination_storage_position_id", Uuid()),
    Column("quantity", Integer(), nullable=False),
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
supplier_rows = Table(
    "suppliers",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("company_name", String(200), nullable=False),
    Column("contact_name", String(200)),
    Column("phone", String(40)),
    Column("email", String(254)),
    Column("address", String(500)),
    Column("payment_terms", String(500)),
    Column("notes", String(1000)),
    Column("is_active", Boolean(), nullable=False),
    Column("created_by", Uuid(), nullable=False),
    Column("created_at", DateTime(timezone=True), nullable=False),
    Column("updated_at", DateTime(timezone=True), nullable=False),
)
supplier_category_rows = Table(
    "supplier_categories",
    metadata,
    Column("pharmacy_id", Uuid(), primary_key=True),
    Column("supplier_id", Uuid(), primary_key=True),
    Column("category_id", Uuid(), primary_key=True),
)
purchase_rows = Table(
    "purchases",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("supplier_id", Uuid(), nullable=False),
    Column("supplier_invoice_number", String(120), nullable=False),
    Column("purchase_date", Date(), nullable=False),
    Column("location_id", Uuid(), nullable=False),
    Column("idempotency_key", Uuid(), nullable=False),
    Column("request_hash", String(64), nullable=False),
    Column("subtotal", Numeric(14, 2), nullable=False),
    Column("created_by", Uuid(), nullable=False),
    Column("created_at", DateTime(timezone=True), nullable=False),
)
purchase_item_rows = Table(
    "purchase_items",
    metadata,
    Column("purchase_id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("location_id", Uuid(), nullable=False),
    Column("line_number", Integer(), primary_key=True),
    Column("batch_id", Uuid(), nullable=False),
    Column("storage_position_id", Uuid()),
    Column("quantity", Integer(), nullable=False),
    Column("unit_cost", Numeric(12, 2), nullable=False),
    Column("line_total", Numeric(14, 2), nullable=False),
)


@pytest.fixture
def inventory_api_state(monkeypatch):
    """استخدم سجلات خيالية فريدة في قاعدة اختبار مؤقتة منفصلة."""
    url = os.environ.get("GREENCARE_TEST_DATABASE_URL")
    if not url:
        pytest.skip("Set GREENCARE_TEST_DATABASE_URL to an isolated migrated test database")
    parsed = make_url(url)
    if (
        parsed.drivername != "postgresql+psycopg"
        or not parsed.database
        or not parsed.database.startswith("greencare_test_")
    ):
        pytest.fail("Inventory API tests require a greencare_test_ PostgreSQL database")
    engine = create_engine(url)

    owner, warehouse_user, cashier, other_owner = (uuid4() for _ in range(4))
    pharmacy, other_pharmacy = uuid4(), uuid4()
    product, other_product = uuid4(), uuid4()
    category, other_category = uuid4(), uuid4()
    location, other_location = uuid4(), uuid4()
    store_location = uuid4()
    position, second_position, destination_position = uuid4(), uuid4(), uuid4()
    now = date.today()
    created_at = datetime.now(timezone.utc)
    with engine.begin() as connection:
        config = Config(str(Path(__file__).resolve().parents[1] / "alembic.ini"))
        head = ScriptDirectory.from_config(config).get_current_head()
        revision = connection.execute(
            text("SELECT version_num FROM alembic_version")
        ).scalar_one()
        assert revision == head == "20261218_06"
        connection.execute(
            insert(profiles),
            [{"id": user} for user in (owner, warehouse_user, cashier, other_owner)],
        )
        connection.execute(
            insert(pharmacies),
            [
                {"id": pharmacy, "name_en": "Inventory Test", "name_ar": None},
                {"id": other_pharmacy, "name_en": "Other Test", "name_ar": None},
            ],
        )
        for category_id, pharmacy_id, slug in (
            (category, pharmacy, "fictional-category"),
            (other_category, other_pharmacy, "other-category"),
        ):
            connection.execute(
                insert(categories).values(
                    id=category_id,
                    pharmacy_id=pharmacy_id,
                    parent_id=None,
                    slug=slug,
                    name_en="Fictional category",
                    name_ar=None,
                    description_en=None,
                    description_ar=None,
                    display_order=0,
                    is_visible=True,
                    archived_at=None,
                    created_at=created_at,
                )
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
                    "profile_id": warehouse_user,
                    "role": "warehouse_employee",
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
        for product_id, pharmacy_id in ((product, pharmacy), (other_product, other_pharmacy)):
            connection.execute(
                insert(products).values(
                    id=product_id,
                    pharmacy_id=pharmacy_id,
                    global_product_id=None,
                    category_id=None,
                    name_en="Fictional inventory product",
                    name_ar=None,
                    description_en=None,
                    description_ar=None,
                    product_kind="health_product",
                    verification_status="unverified",
                    listing_status="draft",
                    selling_price=Decimal("3.25"),
                    minimum_stock=0,
                    created_at=created_at,
                    updated_at=created_at,
                )
            )
        for location_id, pharmacy_id, name, location_type in (
            (location, pharmacy, "Main", "warehouse"),
            (store_location, pharmacy, "Retail", "store"),
            (other_location, other_pharmacy, "Other", "warehouse"),
        ):
            connection.execute(
                insert(locations).values(
                    id=location_id,
                    pharmacy_id=pharmacy_id,
                    name=name,
                    location_type=location_type,
                    is_active=True,
                    created_at=created_at,
                )
            )
        connection.execute(
            insert(positions).values(
                id=position,
                pharmacy_id=pharmacy,
                location_id=location,
                code="A-1",
                description=None,
                is_active=True,
            )
        )
        for position_id, location_id, code in (
            (second_position, location, "A-2"),
            (destination_position, store_location, "S-1"),
        ):
            connection.execute(
                insert(positions).values(
                    id=position_id,
                    pharmacy_id=pharmacy,
                    location_id=location_id,
                    code=code,
                    description=None,
                    is_active=True,
                )
            )

    monkeypatch.setattr(database, "get_engine", lambda: engine)
    subject = {"id": owner}
    app.dependency_overrides[security.authenticated_subject] = lambda: subject["id"]
    try:
        with TestClient(app) as client:
            yield client, engine, subject, {
                "owner": owner,
                "warehouse_user": warehouse_user,
                "cashier": cashier,
                "other_owner": other_owner,
                "pharmacy": pharmacy,
                "other_pharmacy": other_pharmacy,
                "product": product,
                "other_product": other_product,
                "category": category,
                "other_category": other_category,
                "location": location,
                "store_location": store_location,
                "other_location": other_location,
                "position": position,
                "second_position": second_position,
                "destination_position": destination_position,
                "created_at": created_at,
                "today": now,
            }
    finally:
        app.dependency_overrides.clear()
        engine.dispose()


def _receipt_payload(data, **overrides):
    """أعد طلب استلام خيالياً ذا مفتاح idempotency جديد."""
    result = {
        "product_id": str(data["product"]),
        "location_id": str(data["location"]),
        "storage_position_id": str(data["position"]),
        "lot_number": "LOT-SHARED",
        "expires_on": (data["today"] + timedelta(days=30)).isoformat(),
        "quantity": 7,
        "unit_cost": "1.20",
        "idempotency_key": str(uuid4()),
        "reference": "FICTIONAL-PO-001",
    }
    result.update(overrides)
    return result


def test_receipt_is_atomic_exact_cost_and_idempotent(inventory_api_state):
    """يسجل الاستلام مرة واحدة ويحفظ التكلفة والدفعة الأصلية عند الإعادة."""
    client, engine, subject, data = inventory_api_state
    pharmacy_id = data["pharmacy"]
    subject["id"] = data["warehouse_user"]
    url = f"/v1/pharmacies/{pharmacy_id}/inventory/receipts"
    payload = _receipt_payload(data)
    first = client.post(url, json=payload)
    assert first.status_code == 201
    result = first.json()
    assert result["replayed"] is False
    assert result["quantity_on_hand"] == 7
    assert result["available_quantity"] == 7
    assert result["unit_cost"] == "1.20"

    replay = client.post(url, json=payload)
    assert replay.status_code == 201
    assert replay.json()["replayed"] is True
    assert replay.json()["batch_id"] == result["batch_id"]
    mismatch = dict(payload, quantity=8)
    assert client.post(url, json=mismatch).status_code == 409

    second_receipt = dict(payload, idempotency_key=str(uuid4()), unit_cost="1.75")
    second = client.post(url, json=second_receipt)
    assert second.status_code == 201
    assert second.json()["batch_id"] != result["batch_id"]
    assert second.json()["unit_cost"] == "1.75"
    assert second.json()["lot_number"] == result["lot_number"]
    with engine.connect() as connection:
        assert len(connection.execute(
            select(batches.c.id).where(
                batches.c.pharmacy_id == pharmacy_id,
                batches.c.pharmacy_product_id == data["product"],
                batches.c.lot_number == "LOT-SHARED",
            )
        ).all()) == 2
        assert len(connection.execute(
            select(movements.c.id).where(
                movements.c.pharmacy_id == pharmacy_id,
                movements.c.idempotency_key == payload["idempotency_key"],
            )
        ).all()) == 1


def test_concurrent_retries_create_one_receipt(inventory_api_state):
    """يمنع قفل idempotency تكرار استلام الطلبات المتزامنة."""
    client, engine, _, data = inventory_api_state
    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/receipts"
    payload = _receipt_payload(data)
    barrier = Barrier(2)

    def submit_receipt():
        barrier.wait()
        return client.post(url, json=payload)

    with ThreadPoolExecutor(max_workers=2) as pool:
        responses = list(pool.map(lambda _: submit_receipt(), range(2)))
    assert [response.status_code for response in responses] == [201, 201]
    assert sorted(response.json()["replayed"] for response in responses) == [
        False,
        True,
    ]
    assert responses[0].json()["batch_id"] == responses[1].json()["batch_id"]
    with engine.connect() as connection:
        assert len(
            connection.execute(
                select(movements.c.id).where(
                    movements.c.pharmacy_id == data["pharmacy"],
                    movements.c.idempotency_key == payload["idempotency_key"],
                )
            ).all()
        ) == 1


def test_configured_tls_pool_preserves_concurrent_receipt_idempotency(
    inventory_api_state, monkeypatch
):
    """Verify real inventory retries through the configured TLS connection pool."""
    url = os.environ.get("GREENCARE_TEST_DATABASE_URL", "")
    if not url or make_url(url).query.get("sslmode") != "verify-full":
        pytest.skip("Requires a disposable PostgreSQL test URL with verified TLS")

    client, _, _, data = inventory_api_state
    monkeypatch.setenv("GREENCARE_DATABASE_URL", url)
    configured_engine.cache_clear()
    monkeypatch.setattr(database, "get_engine", configured_engine)
    engine = configured_engine()
    try:
        with engine.connect() as connection:
            assert connection.execute(
                text("SELECT ssl FROM pg_stat_ssl WHERE pid = pg_backend_pid()")
            ).scalar_one() is True

        payload = _receipt_payload(data)
        path = f"/v1/pharmacies/{data['pharmacy']}/inventory/receipts"
        barrier = Barrier(2)

        def submit_receipt():
            barrier.wait()
            return client.post(path, json=payload)

        with ThreadPoolExecutor(max_workers=2) as pool:
            responses = list(pool.map(lambda _: submit_receipt(), range(2)))
        assert [response.status_code for response in responses] == [201, 201]
        assert sorted(response.json()["replayed"] for response in responses) == [
            False,
            True,
        ]
        assert responses[0].json()["batch_id"] == responses[1].json()["batch_id"]
        with engine.connect() as connection:
            assert len(
                connection.execute(
                    select(movements.c.id).where(
                        movements.c.pharmacy_id == data["pharmacy"],
                        movements.c.idempotency_key == payload["idempotency_key"],
                    )
                ).all()
            ) == 1
    finally:
        engine.dispose()
        configured_engine.cache_clear()


def test_receipt_movement_failure_rolls_back_batch_and_balance(inventory_api_state):
    """تتراجع الدفعة والرصيد إذا تعذر تسجيل الحركة الإلزامية."""
    client, engine, _, data = inventory_api_state
    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/receipts"
    payload = _receipt_payload(data)

    def fail_movement_insert(*args: object) -> None:
        statement = args[2]
        if isinstance(statement, str) and statement.lstrip().upper().startswith(
            "INSERT INTO STOCK_MOVEMENTS"
        ):
            raise SQLAlchemyError("injected receipt ledger failure")

    event.listen(engine, "before_cursor_execute", fail_movement_insert)
    try:
        response = client.post(url, json=payload)
    finally:
        event.remove(engine, "before_cursor_execute", fail_movement_insert)
    assert response.status_code == 503
    with engine.connect() as connection:
        assert connection.execute(
            select(batches.c.id).where(
                batches.c.pharmacy_id == data["pharmacy"],
                batches.c.lot_number == payload["lot_number"],
            )
        ).first() is None
        assert connection.execute(
            select(movements.c.id).where(
                movements.c.pharmacy_id == data["pharmacy"],
                movements.c.idempotency_key == payload["idempotency_key"],
            )
        ).first() is None


def test_receipt_denies_roles_cross_tenant_references_and_expired_stock(inventory_api_state):
    """يرفض الدور غير المخول ومراجع المستأجر الآخر والمخزون المنتهي."""
    client, engine, subject, data = inventory_api_state
    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/receipts"
    payload = _receipt_payload(data)
    subject["id"] = data["cashier"]
    assert client.post(url, json=payload).status_code == 403
    subject["id"] = data["owner"]
    assert client.post(
        url,
        json=dict(payload, location_id=str(data["other_location"])),
    ).status_code == 404
    assert client.post(
        url,
        json=dict(payload, product_id=str(data["other_product"])),
    ).status_code == 404
    assert client.post(
        url,
        json=dict(
            payload,
            idempotency_key=str(uuid4()),
            expires_on=(data["today"] - timedelta(days=1)).isoformat(),
        ),
    ).status_code == 422
    with engine.connect() as connection:
        assert connection.execute(
            select(batches.c.id).where(batches.c.pharmacy_id == data["pharmacy"])
        ).first() is None


def test_stock_locations_are_active_tenant_and_role_scoped(inventory_api_state):
    """لا تكشف القائمة إلا المواقع النشطة التي يحق للموظف قراءتها."""
    client, engine, subject, data = inventory_api_state
    inactive_location = uuid4()
    with engine.begin() as connection:
        connection.execute(
            insert(locations).values(
                id=inactive_location,
                pharmacy_id=data["pharmacy"],
                name="Archived Location",
                location_type="warehouse",
                is_active=False,
                created_at=data["created_at"],
            )
        )

    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/locations"
    response = client.get(url)
    assert response.status_code == 200
    assert [row["name"] for row in response.json()] == ["Main", "Retail"]
    assert all(row["id"] != str(inactive_location) for row in response.json())

    subject["id"] = data["warehouse_user"]
    assert client.get(url).status_code == 200
    subject["id"] = data["cashier"]
    assert client.get(url).status_code == 403
    subject["id"] = data["other_owner"]
    assert client.get(url).status_code == 404


def test_availability_is_fefo_expiry_safe_reserved_adjusted_and_tenant_scoped(
    inventory_api_state,
):
    """يرتب FEFO ويستبعد المنتهي والرصيد المحجوز كاملاً."""
    client, engine, _, data = inventory_api_state
    today = data["today"]
    batch_specs = [
        ("NEAR", today + timedelta(days=2), 8, 3, data["location"]),
        ("FAR", today + timedelta(days=15), 4, 0, data["location"]),
        ("EXPIRED", today - timedelta(days=1), 20, 0, data["location"]),
        ("RESERVED", today + timedelta(days=1), 5, 5, data["location"]),
        ("NO-EXPIRY", None, 6, 1, data["location"]),
    ]
    ids = []
    with engine.begin() as connection:
        for lot, expires_on, quantity, reserved, location_id in batch_specs:
            batch_id = uuid4()
            ids.append((lot, batch_id))
            connection.execute(
                insert(batches).values(
                    id=batch_id,
                    pharmacy_id=data["pharmacy"],
                    pharmacy_product_id=data["product"],
                    lot_number=lot,
                    expires_on=expires_on,
                    received_quantity=quantity,
                    unit_cost=Decimal("2.37"),
                    created_at=data["created_at"],
                )
            )
            connection.execute(
                insert(balances).values(
                    id=uuid4(),
                    pharmacy_id=data["pharmacy"],
                    batch_id=batch_id,
                    location_id=location_id,
                    storage_position_id=None,
                    quantity_on_hand=quantity,
                    quantity_reserved=reserved,
                    updated_at=data["created_at"],
                )
            )

    url = (
        f"/v1/pharmacies/{data['pharmacy']}/inventory/"
        f"products/{data['product']}/availability"
    )
    response = client.get(url)
    assert response.status_code == 200
    result = response.json()
    assert [row["lot_number"] for row in result["batches"]] == [
        "NEAR",
        "FAR",
        "NO-EXPIRY",
    ]
    assert [row["available_quantity"] for row in result["batches"]] == [5, 4, 5]
    assert result["total_available"] == 14
    assert client.get(
        url, params={"location_id": str(data["other_location"])}
    ).json()["batches"] == []


def test_inventory_listing_is_location_and_role_scoped(inventory_api_state):
    """يعرض المواقع النشطة فقط ويمنع قراءة مخزون صيدلية أخرى."""
    client, _, subject, data = inventory_api_state
    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/products"

    empty_stock = client.get(url, params={"location_id": str(data["location"])})
    assert empty_stock.status_code == 200
    assert len(empty_stock.json()) == 1
    assert empty_stock.json()[0]["batch_id"] is None
    assert empty_stock.json()[0]["quantity_on_hand"] == 0

    subject["id"] = data["warehouse_user"]
    assert client.get(url).status_code == 200
    subject["id"] = data["cashier"]
    assert client.get(url).status_code == 403
    subject["id"] = data["owner"]
    assert client.get(
        url, params={"location_id": str(data["other_location"])}
    ).status_code == 404


def test_inventory_listing_preserves_expired_on_hand_and_threshold_override(
    inventory_api_state,
):
    """يعرض الدفعات المنتهية مادياً لكن لا يحسبها متاحة للبيع."""
    client, engine, _, data = inventory_api_state
    expired_batch = uuid4()
    valid_batch = uuid4()
    with engine.begin() as connection:
        for batch_id, lot, expires_on, quantity, reserved in (
            (
                expired_batch,
                "LOT-EXPIRED",
                data["today"] - timedelta(days=1),
                7,
                1,
            ),
            (
                valid_batch,
                "LOT-VALID",
                data["today"] + timedelta(days=10),
                5,
                2,
            ),
        ):
            connection.execute(
                insert(batches).values(
                    id=batch_id,
                    pharmacy_id=data["pharmacy"],
                    pharmacy_product_id=data["product"],
                    lot_number=lot,
                    expires_on=expires_on,
                    received_quantity=quantity,
                    unit_cost=Decimal("2.37"),
                    created_at=data["created_at"],
                )
            )
            connection.execute(
                insert(balances).values(
                    id=uuid4(),
                    pharmacy_id=data["pharmacy"],
                    batch_id=batch_id,
                    location_id=data["location"],
                    storage_position_id=data["position"],
                    quantity_on_hand=quantity,
                    quantity_reserved=reserved,
                    updated_at=data["created_at"],
                )
            )
        connection.execute(
            insert(thresholds).values(
                pharmacy_id=data["pharmacy"],
                pharmacy_product_id=data["product"],
                location_id=data["location"],
                minimum_stock=12,
            )
        )

    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/products"
    response = client.get(
        url,
        params={
            "location_id": str(data["location"]),
            "search": "LOT-EXPIRED",
        },
    )
    assert response.status_code == 200
    expired = response.json()[0]
    assert expired["batch_id"] == str(expired_batch)
    assert expired["quantity_on_hand"] == 7
    assert expired["quantity_reserved"] == 1
    assert expired["available_quantity"] == 0
    assert expired["unit_cost"] == "2.37"
    assert expired["minimum_stock"] == 12
    assert expired["storage_position_code"] == "A-1"

    valid = client.get(
        url,
        params={
            "location_id": str(data["location"]),
            "search": "LOT-VALID",
        },
    ).json()[0]
    assert valid["quantity_on_hand"] == 5
    assert valid["available_quantity"] == 3

    with engine.begin() as connection:
        connection.execute(
            insert(barcodes).values(
                id=uuid4(),
                pharmacy_id=data["pharmacy"],
                pharmacy_product_id=data["product"],
                barcode="INV-TEST-001",
                format="code128",
            )
        )
    barcode_rows = client.get(
        url,
        params={
            "location_id": str(data["location"]),
            "search": "INV-TEST-001",
        },
    ).json()
    assert {row["lot_number"] for row in barcode_rows} == {
        "LOT-EXPIRED",
        "LOT-VALID",
    }


def test_shelves_thresholds_and_alert_reconciliation_are_tenant_scoped(
    inventory_api_state,
):
    """ينشئ المواقع والحدود وينشئ التنبيه مرة واحدة ثم يحل الشرط الزائل."""
    client, engine, subject, data = inventory_api_state
    pharmacy_id = data["pharmacy"]
    position_url = f"/v1/pharmacies/{pharmacy_id}/storage-positions"
    created_position = client.post(
        position_url,
        json={
            "location_id": str(data["location"]),
            "code": "B-2",
            "description": "Fictional test shelf",
        },
    )
    assert created_position.status_code == 201
    positions_url = (
        f"/v1/pharmacies/{pharmacy_id}/locations/{data['location']}/positions"
    )
    assert {
        row["code"] for row in client.get(positions_url).json()
    } == {"A-1", "A-2", "B-2"}
    assert client.post(
        position_url,
        json={"location_id": str(data["location"]), "code": "B-2"},
    ).status_code == 409
    assert client.post(
        position_url,
        json={"location_id": str(data["other_location"]), "code": "OTHER"},
    ).status_code == 404

    threshold_url = (
        f"/v1/pharmacies/{pharmacy_id}/products/{data['product']}/locations/"
        f"{data['location']}/minimum-stock"
    )
    assert client.put(threshold_url, json={"minimum_stock": 2}).json()[
        "minimum_stock"
    ] == 2
    subject["id"] = data["cashier"]
    assert client.put(threshold_url, json={"minimum_stock": 2}).status_code == 403
    subject["id"] = data["owner"]
    assert client.put(
        f"/v1/pharmacies/{pharmacy_id}/products/{data['other_product']}/locations/"
        f"{data['location']}/minimum-stock",
        json={"minimum_stock": 2},
    ).status_code == 404

    near_batch, expired_batch = uuid4(), uuid4()
    with engine.begin() as connection:
        for batch_id, lot, expiry, quantity, reserved in (
            (
                near_batch,
                "NEAR-ALERT",
                data["today"] + timedelta(days=14),
                3,
                2,
            ),
            (
                expired_batch,
                "EXPIRED-ALERT",
                data["today"] - timedelta(days=2),
                4,
                0,
            ),
        ):
            connection.execute(
                insert(batches).values(
                    id=batch_id,
                    pharmacy_id=pharmacy_id,
                    pharmacy_product_id=data["product"],
                    lot_number=lot,
                    expires_on=expiry,
                    received_quantity=quantity,
                    unit_cost=Decimal("1.11"),
                    created_at=data["created_at"],
                )
            )
            connection.execute(
                insert(balances).values(
                    id=uuid4(),
                    pharmacy_id=pharmacy_id,
                    batch_id=batch_id,
                    location_id=data["location"],
                    storage_position_id=None,
                    quantity_on_hand=quantity,
                    quantity_reserved=reserved,
                    updated_at=data["created_at"],
                )
            )

    reconcile_url = f"/v1/pharmacies/{pharmacy_id}/alerts/reconcile"
    barrier = Barrier(2)

    def reconcile():
        barrier.wait(timeout=10)
        return client.post(reconcile_url)

    with ThreadPoolExecutor(max_workers=2) as pool:
        responses = list(pool.map(lambda _: reconcile(), range(2)))
    assert [response.status_code for response in responses] == [200, 200]
    assert sorted(response.json()["created"] for response in responses) == [0, 4]
    assert all(response.json()["active"] == 4 for response in responses)
    repeated = client.post(reconcile_url)
    assert repeated.json() == {"created": 0, "resolved": 0, "active": 4}
    current = client.get(f"/v1/pharmacies/{pharmacy_id}/alerts")
    assert current.status_code == 200
    assert {row["alert_type"] for row in current.json()} == {
        "low_stock",
        "near_expiry",
        "expired",
        "out_of_stock",
    }

    with engine.begin() as connection:
        connection.execute(
            update(balances)
            .where(balances.c.batch_id == near_batch)
            .values(quantity_on_hand=5, quantity_reserved=0)
        )
        connection.execute(
            update(batches)
            .where(batches.c.id == near_batch)
            .values(expires_on=data["today"] + timedelta(days=120))
        )
        connection.execute(
            update(balances)
            .where(balances.c.batch_id == expired_batch)
            .values(quantity_on_hand=0)
        )
    resolved = client.post(reconcile_url)
    assert resolved.json() == {"created": 0, "resolved": 3, "active": 1}
    assert {
        row["alert_type"]
        for row in client.get(f"/v1/pharmacies/{pharmacy_id}/alerts").json()
    } == {"out_of_stock"}
    assert len(
        client.get(
            f"/v1/pharmacies/{pharmacy_id}/alerts", params={"active_only": "false"}
        ).json()
    ) == 4


def _transfer_payload(data, **overrides):
    """أعد طلب تحويل اصطناعياً صالحاً بمفتاح فريد."""
    result = {
        "source_location_id": str(data["location"]),
        "destination_location_id": str(data["store_location"]),
        "items": [
            {
                "product_id": str(data["product"]),
                "quantity": 1,
                "destination_storage_position_id": str(
                    data["destination_position"]
                ),
            }
        ],
        "idempotency_key": str(uuid4()),
        "note": "Fictional stock movement",
    }
    result.update(overrides)
    return result


def _receive_transfer_batch(client, data, lot, quantity, expires_on):
    """أدخل دفعة اختبارية إلى رف المصدر عبر واجهة الاستلام الفعلية."""
    payload = _receipt_payload(
        data,
        lot_number=lot,
        quantity=quantity,
        expires_on=expires_on.isoformat() if expires_on else None,
        idempotency_key=str(uuid4()),
    )
    response = client.post(
        f"/v1/pharmacies/{data['pharmacy']}/inventory/receipts",
        json=payload,
    )
    assert response.status_code == 201
    return UUID(response.json()["batch_id"])


def test_transfer_posts_fefo_stock_atomically_and_replays(inventory_api_state):
    """ينقل FEFO عبر موقعين ويحفظ الكمية والتدقيق وإعادة الطلب."""
    client, engine, subject, data = inventory_api_state
    subject["id"] = data["warehouse_user"]
    today = data["today"]
    near_batch = _receive_transfer_batch(
        client, data, "TRANSFER-NEAR", 3, today + timedelta(days=4)
    )
    far_batch = _receive_transfer_batch(
        client, data, "TRANSFER-FAR", 6, today + timedelta(days=20)
    )
    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/transfers"
    payload = _transfer_payload(
        data,
        items=[
            {
                "product_id": str(data["product"]),
                "quantity": 7,
                "destination_storage_position_id": str(
                    data["destination_position"]
                ),
            }
        ],
    )
    response = client.post(url, json=payload)
    assert response.status_code == 201
    result = response.json()
    assert result["status"] == "received"
    assert result["replayed"] is False
    assert result["note"] == payload["note"]
    assert [row["batch_id"] for row in result["items"]] == [
        str(near_batch),
        str(far_batch),
    ]
    assert [row["quantity"] for row in result["items"]] == [3, 4]
    assert all(
        row["source_storage_position_id"] == str(data["position"])
        for row in result["items"]
    )
    replay = client.post(url, json=payload)
    assert replay.status_code == 201
    assert replay.json()["replayed"] is True
    assert replay.json()["transfer_id"] == result["transfer_id"]
    assert (
        client.post(url, json={**payload, "note": "Different transfer"}).status_code
        == 409
    )
    detail = client.get(f"{url}/{result['transfer_id']}")
    assert detail.status_code == 200
    assert detail.json()["items"] == result["items"]

    with engine.connect() as connection:
        source_and_destination = connection.execute(
            select(
                balances.c.location_id,
                func.sum(balances.c.quantity_on_hand).label("on_hand"),
            )
            .where(
                balances.c.pharmacy_id == data["pharmacy"],
                balances.c.batch_id.in_([near_batch, far_batch]),
            )
            .group_by(balances.c.location_id)
        ).mappings().all()
        assert {
            row["location_id"]: row["on_hand"] for row in source_and_destination
        } == {
            data["location"]: 2,
            data["store_location"]: 7,
        }
        movement_rows = connection.execute(
            select(movements.c.quantity_delta).where(
                movements.c.pharmacy_id == data["pharmacy"],
                movements.c.idempotency_key == payload["idempotency_key"],
            )
        ).scalars().all()
        assert sorted(movement_rows) == [-4, -3, 3, 4]
        assert sum(movement_rows) == 0
        assert connection.execute(
            select(func.count()).select_from(stock_transfers).where(
                stock_transfers.c.idempotency_key == payload["idempotency_key"]
            )
        ).scalar_one() == 1


def test_transfer_between_positions_preserves_total_stock(inventory_api_state):
    """ينقل جزءاً من دفعة بين رفّين في الموقع نفسه دون تغيير الإجمالي."""
    client, engine, _, data = inventory_api_state
    batch = _receive_transfer_batch(
        client,
        data,
        "POSITION-TRANSFER",
        5,
        data["today"] + timedelta(days=30),
    )
    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/transfers"
    payload = _transfer_payload(
        data,
        destination_location_id=str(data["location"]),
        items=[
            {
                "product_id": str(data["product"]),
                "batch_id": str(batch),
                "quantity": 3,
                "source_storage_position_id": str(data["position"]),
                "destination_storage_position_id": str(data["second_position"]),
            }
        ],
    )
    response = client.post(url, json=payload)
    assert response.status_code == 201
    line = response.json()["items"][0]
    assert line["source_storage_position_id"] == str(data["position"])
    assert line["destination_storage_position_id"] == str(data["second_position"])
    with engine.connect() as connection:
        stock = connection.execute(
            select(
                balances.c.storage_position_id,
                balances.c.quantity_on_hand,
            ).where(
                balances.c.pharmacy_id == data["pharmacy"],
                balances.c.batch_id == batch,
                balances.c.location_id == data["location"],
            )
        ).all()
    assert {(row.storage_position_id, row.quantity_on_hand) for row in stock} == {
        (data["position"], 2),
        (data["second_position"], 3),
    }
    assert sum(row.quantity_on_hand for row in stock) == 5


def test_concurrent_transfers_cannot_oversell_and_rollback_is_atomic(
    inventory_api_state,
):
    """يسلسل النقل المتزامن ويعيد كل الجداول عند فشل تسجيل الحركة."""
    client, engine, _, data = inventory_api_state
    batch = _receive_transfer_batch(
        client,
        data,
        "CONCURRENT-TRANSFER",
        5,
        data["today"] + timedelta(days=30),
    )
    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/transfers"
    payloads = [
        _transfer_payload(
            data,
            items=[
                {
                    "product_id": str(data["product"]),
                    "batch_id": str(batch),
                    "quantity": 4,
                    "destination_storage_position_id": str(
                        data["destination_position"]
                    ),
                }
            ],
        )
        for _ in range(2)
    ]
    barrier = Barrier(2)

    def submit(payload):
        barrier.wait(timeout=10)
        return client.post(url, json=payload)

    with ThreadPoolExecutor(max_workers=2) as pool:
        responses = list(pool.map(submit, payloads))
    assert sorted(response.status_code for response in responses) == [201, 409]
    with engine.connect() as connection:
        source_quantity = connection.execute(
            select(balances.c.quantity_on_hand).where(
                balances.c.pharmacy_id == data["pharmacy"],
                balances.c.batch_id == batch,
                balances.c.location_id == data["location"],
            )
        ).scalar_one()
        destination_quantity = connection.execute(
            select(func.sum(balances.c.quantity_on_hand)).where(
                balances.c.pharmacy_id == data["pharmacy"],
                balances.c.batch_id == batch,
                balances.c.location_id == data["store_location"],
            )
        ).scalar_one()
        assert source_quantity + destination_quantity == 5
        assert destination_quantity == 4

    failing_payload = _transfer_payload(
        data,
        items=[
            {
                "product_id": str(data["product"]),
                "batch_id": str(batch),
                "quantity": 1,
                "destination_storage_position_id": str(
                    data["destination_position"]
                ),
            }
        ],
    )

    def fail_transfer_movement(*args: object) -> None:
        statement = args[2]
        if isinstance(statement, str) and statement.lstrip().upper().startswith(
            "INSERT INTO STOCK_MOVEMENTS"
        ):
            raise SQLAlchemyError("injected transfer ledger failure")

    event.listen(engine, "before_cursor_execute", fail_transfer_movement)
    try:
        failed = client.post(url, json=failing_payload)
    finally:
        event.remove(engine, "before_cursor_execute", fail_transfer_movement)
    assert failed.status_code == 503
    with engine.connect() as connection:
        assert connection.execute(
            select(stock_transfers.c.id).where(
                stock_transfers.c.idempotency_key
                == failing_payload["idempotency_key"]
            )
        ).first() is None
        assert connection.execute(
            select(func.sum(balances.c.quantity_on_hand)).where(
                balances.c.pharmacy_id == data["pharmacy"],
                balances.c.batch_id == batch,
            )
        ).scalar_one() == 5


def test_transfer_rejects_unauthorized_invalid_and_insufficient_stock(
    inventory_api_state,
):
    """يرفض الأدوار والمراجع غير المخولة والنقل إلى رف غير صالح."""
    client, engine, subject, data = inventory_api_state
    batch = _receive_transfer_batch(
        client,
        data,
        "REJECTED-TRANSFER",
        2,
        data["today"] + timedelta(days=30),
    )
    url = f"/v1/pharmacies/{data['pharmacy']}/inventory/transfers"
    payload = _transfer_payload(
        data,
        items=[
            {
                "product_id": str(data["product"]),
                "batch_id": str(batch),
                "quantity": 1,
                "destination_storage_position_id": str(
                    data["destination_position"]
                ),
            }
        ],
    )
    subject["id"] = data["cashier"]
    assert client.post(url, json=payload).status_code == 403
    subject["id"] = data["owner"]
    assert client.post(
        url,
        json={**payload, "source_location_id": str(data["other_location"])},
    ).status_code == 404
    assert client.post(
        url,
        json={
            **payload,
            "items": [
                {**payload["items"][0], "product_id": str(data["other_product"])}
            ],
        },
    ).status_code == 404
    assert client.post(
        url,
        json={
            **payload,
            "items": [
                {
                    **payload["items"][0],
                    "destination_storage_position_id": str(data["position"]),
                }
            ],
        },
    ).status_code == 404
    same_position = {
        **payload,
        "idempotency_key": str(uuid4()),
        "destination_location_id": str(data["location"]),
        "items": [
            {
                **payload["items"][0],
                "source_storage_position_id": str(data["position"]),
                "destination_storage_position_id": str(data["position"]),
            }
        ],
    }
    assert client.post(url, json=same_position).status_code == 422
    insufficient = {
        **payload,
        "idempotency_key": str(uuid4()),
        "items": [{**payload["items"][0], "quantity": 3}],
    }
    assert client.post(url, json=insufficient).status_code == 409
    with engine.begin() as connection:
        connection.execute(
            update(balances)
            .where(balances.c.batch_id == batch)
            .values(quantity_reserved=2)
        )
    reserved = {**payload, "idempotency_key": str(uuid4())}
    assert client.post(url, json=reserved).status_code == 409
    with engine.begin() as connection:
        connection.execute(
            update(balances)
            .where(balances.c.batch_id == batch)
            .values(quantity_reserved=0)
        )
        connection.execute(
            update(batches)
            .where(batches.c.id == batch)
            .values(expires_on=data["today"] - timedelta(days=1))
        )
    expired = {**payload, "idempotency_key": str(uuid4())}
    assert client.post(url, json=expired).status_code == 409


def _create_supplier(client, data, **overrides):
    """أنشئ مورداً خيالياً للاختبارات باستخدام واجهة الصيدلية."""
    payload = {
        "company_name": "Fictional Medical Supply",
        "contact_name": "Test Contact",
        "phone": "+201000000000",
        "email": "supplier@example.invalid",
        "address": "Fictional address",
        "product_category_ids": [str(data["category"])],
        "payment_terms": "Net 30",
        "notes": "Synthetic test supplier",
    }
    payload.update(overrides)
    return client.post(
        f"/v1/pharmacies/{data['pharmacy']}/suppliers",
        json=payload,
    )


def _purchase_payload(data, supplier_id, **overrides):
    """كوّن طلب شراء اصطناعياً قابلاً لإعادة المحاولة."""
    payload = {
        "supplier_id": str(supplier_id),
        "supplier_invoice_number": f"INV-{uuid4()}",
        "purchase_date": data["today"].isoformat(),
        "location_id": str(data["location"]),
        "idempotency_key": str(uuid4()),
        "items": [
            {
                "product_id": str(data["product"]),
                "lot_number": "PURCHASE-LOT",
                "expires_on": (data["today"] + timedelta(days=20)).isoformat(),
                "quantity": 7,
                "unit_cost": "1.25",
                "storage_position_id": str(data["position"]),
            }
        ],
    }
    payload.update(overrides)
    return payload


def test_supplier_directory_categories_and_role_permissions(inventory_api_state):
    """يحفظ تصنيفات المورد ويمنع دور أمين المخزن من تعديل بيانات المورد."""
    client, _, subject, data = inventory_api_state
    url = f"/v1/pharmacies/{data['pharmacy']}/suppliers"
    created = _create_supplier(client, data)
    assert created.status_code == 201
    supplier = created.json()
    assert supplier["product_category_ids"] == [str(data["category"])]
    assert supplier["is_active"] is True

    subject["id"] = data["warehouse_user"]
    assert client.get(url).status_code == 200
    assert client.patch(
        f"{url}/{supplier['id']}",
        json={"notes": "unauthorized edit"},
    ).status_code == 403
    subject["id"] = data["owner"]

    assert client.post(
        url,
        json={
            "company_name": "Cross-tenant category",
            "product_category_ids": [str(data["other_category"])],
        },
    ).status_code == 404
    assert client.patch(
        f"{url}/{supplier['id']}",
        json={"product_category_ids": [str(data["other_category"])]},
    ).status_code == 404
    assert client.patch(
        f"{url}/{supplier['id']}",
        json={"is_active": False, "notes": None},
    ).json()["is_active"] is False
    assert client.patch(f"{url}/{supplier['id']}", json={}).status_code == 422
    assert client.patch(
        f"{url}/{supplier['id']}",
        json={"company_name": None},
    ).status_code == 422
    assert client.get(
        f"/v1/pharmacies/{data['other_pharmacy']}/suppliers/{supplier['id']}"
    ).status_code == 404
    listed = client.get(url, params={"query": "fictional", "is_active": False})
    assert listed.status_code == 200
    assert [item["id"] for item in listed.json()] == [supplier["id"]]


def test_purchase_receipt_is_atomic_exact_idempotent_and_updates_alerts(
    inventory_api_state,
):
    """يعيد الاستلام الأصلي ويزامن الدفعة والحركة والتنبيهات ذرياً."""
    client, engine, subject, data = inventory_api_state
    supplier = _create_supplier(client, data).json()
    payload = _purchase_payload(data, supplier["id"])
    url = f"/v1/pharmacies/{data['pharmacy']}/purchases"
    with engine.begin() as connection:
        connection.execute(
            insert(thresholds).values(
                pharmacy_id=data["pharmacy"],
                pharmacy_product_id=data["product"],
                location_id=data["location"],
                minimum_stock=10,
            )
        )

    subject["id"] = data["warehouse_user"]
    posted = client.post(url, json=payload)
    assert posted.status_code == 201
    result = posted.json()
    assert result["replayed"] is False
    assert result["subtotal"] == "8.75"
    assert result["items"][0]["unit_cost"] == "1.25"
    assert result["items"][0]["line_total"] == "8.75"
    assert result["items"][0]["storage_position_id"] == str(data["position"])

    replay = client.post(url, json=payload)
    assert replay.status_code == 201
    assert replay.json()["replayed"] is True
    assert replay.json()["id"] == result["id"]
    assert client.get(url).json()[0]["id"] == result["id"]
    assert client.get(f"{url}/{result['id']}").status_code == 200
    assert client.post(
        url,
        json={
            **payload,
            "items": [{**payload["items"][0], "quantity": 8}],
        },
    ).status_code == 409
    assert client.post(
        url,
        json={
            **payload,
            "supplier_invoice_number": payload["supplier_invoice_number"].swapcase(),
            "idempotency_key": str(uuid4()),
        },
    ).status_code == 409

    with engine.connect() as connection:
        purchase = connection.execute(
            select(purchase_rows).where(purchase_rows.c.id == result["id"])
        ).mappings().one()
        assert purchase["subtotal"] == Decimal("8.75")
        line = connection.execute(
            select(purchase_item_rows).where(
                purchase_item_rows.c.purchase_id == result["id"]
            )
        ).mappings().one()
        assert line["unit_cost"] == Decimal("1.25")
        assert line["line_total"] == Decimal("8.75")
        balance = connection.execute(
            select(balances).where(balances.c.batch_id == line["batch_id"])
        ).mappings().one()
        assert balance["quantity_on_hand"] == 7
        assert balance["storage_position_id"] == data["position"]
        movement_rows = connection.execute(
            select(movements).where(
                movements.c.pharmacy_id == data["pharmacy"],
                movements.c.idempotency_key == payload["idempotency_key"],
            )
        ).mappings().all()
        assert len(movement_rows) == 1
        assert movement_rows[0]["movement_type"] == "receipt"
        active_alert_types = set(
            connection.execute(
                select(stock_alerts.c.alert_type).where(
                    stock_alerts.c.pharmacy_id == data["pharmacy"],
                    stock_alerts.c.pharmacy_product_id == data["product"],
                    stock_alerts.c.resolved_at.is_(None),
                )
            ).scalars()
        )
        assert active_alert_types == {"low_stock", "near_expiry"}


def test_purchase_rejects_unauthorized_cross_tenant_and_expired_input(
    inventory_api_state,
):
    """يرفض الدور غير المسموح والمراجع الخارجية والمخزون المنتهي."""
    client, engine, subject, data = inventory_api_state
    supplier = _create_supplier(client, data).json()
    payload = _purchase_payload(data, supplier["id"])
    url = f"/v1/pharmacies/{data['pharmacy']}/purchases"

    subject["id"] = data["cashier"]
    assert client.post(url, json=payload).status_code == 403
    subject["id"] = data["owner"]
    assert client.post(
        url,
        json={**payload, "location_id": str(data["other_location"])},
    ).status_code == 404
    assert client.post(
        url,
        json={
            **payload,
            "idempotency_key": str(uuid4()),
            "items": [
                {**payload["items"][0], "product_id": str(data["other_product"])}
            ],
        },
    ).status_code == 404
    assert client.post(
        url,
        json={
            **payload,
            "idempotency_key": str(uuid4()),
            "items": [
                {
                    **payload["items"][0],
                    "storage_position_id": str(data["destination_position"]),
                }
            ],
        },
    ).status_code == 404
    assert client.post(
        url,
        json={
            **payload,
            "idempotency_key": str(uuid4()),
            "items": [
                {
                    **payload["items"][0],
                    "expires_on": (data["today"] - timedelta(days=1)).isoformat(),
                }
            ],
        },
    ).status_code == 422
    subject["id"] = data["other_owner"]
    assert client.post(
        f"/v1/pharmacies/{data['other_pharmacy']}/purchases",
        json=_purchase_payload(
            {**data, "pharmacy": data["other_pharmacy"], "location": data["other_location"]},
            supplier["id"],
        ),
    ).status_code == 404
    with engine.connect() as connection:
        assert connection.execute(
            select(purchase_rows.c.id).where(
                purchase_rows.c.pharmacy_id == data["pharmacy"]
            )
        ).first() is None


def test_purchase_movement_failure_rolls_back_every_record(inventory_api_state):
    """يتراجع رأس الفاتورة والدفعات والأرصدة عند تعذر كتابة سجل الحركة."""
    client, engine, _, data = inventory_api_state
    supplier = _create_supplier(client, data).json()
    payload = _purchase_payload(data, supplier["id"])
    url = f"/v1/pharmacies/{data['pharmacy']}/purchases"

    def fail_purchase_movement(*args: object) -> None:
        statement = args[2]
        if isinstance(statement, str) and statement.lstrip().upper().startswith(
            "INSERT INTO STOCK_MOVEMENTS"
        ):
            raise SQLAlchemyError("injected purchase ledger failure")

    event.listen(engine, "before_cursor_execute", fail_purchase_movement)
    try:
        failed = client.post(url, json=payload)
    finally:
        event.remove(engine, "before_cursor_execute", fail_purchase_movement)
    assert failed.status_code == 503
    with engine.connect() as connection:
        assert connection.execute(
            select(purchase_rows.c.id).where(
                purchase_rows.c.idempotency_key == payload["idempotency_key"]
            )
        ).first() is None
        assert connection.execute(
            select(batches.c.id).where(
                batches.c.pharmacy_id == data["pharmacy"],
                batches.c.lot_number == payload["items"][0]["lot_number"],
            )
        ).first() is None
        assert connection.execute(
            select(movements.c.id).where(
                movements.c.pharmacy_id == data["pharmacy"],
                movements.c.idempotency_key == payload["idempotency_key"],
            )
        ).first() is None


def test_concurrent_purchase_retries_post_once(inventory_api_state):
    """تنتظر محاولات الفاتورة المتزامنة قفل idempotency وتنفذ مرة واحدة."""
    client, engine, _, data = inventory_api_state
    supplier = _create_supplier(client, data).json()
    payload = _purchase_payload(data, supplier["id"])
    url = f"/v1/pharmacies/{data['pharmacy']}/purchases"
    barrier = Barrier(2)

    def submit_purchase():
        barrier.wait()
        return client.post(url, json=payload)

    with ThreadPoolExecutor(max_workers=2) as pool:
        responses = list(pool.map(lambda _: submit_purchase(), range(2)))
    assert [response.status_code for response in responses] == [201, 201]
    assert sorted(response.json()["replayed"] for response in responses) == [
        False,
        True,
    ]
    assert responses[0].json()["id"] == responses[1].json()["id"]
    with engine.connect() as connection:
        assert connection.execute(
            select(func.count()).select_from(purchase_rows).where(
                purchase_rows.c.idempotency_key == payload["idempotency_key"]
            )
        ).scalar_one() == 1
        assert connection.execute(
            select(func.count()).select_from(movements).where(
                movements.c.pharmacy_id == data["pharmacy"],
                movements.c.idempotency_key == payload["idempotency_key"],
            )
        ).scalar_one() == 1


def test_concurrent_duplicate_supplier_invoice_posts_once(inventory_api_state):
    """يمنع قفل رقم الفاتورة تكرار استلام مفتاحي طلب مختلفين."""
    client, engine, _, data = inventory_api_state
    supplier = _create_supplier(client, data).json()
    payloads = [
        _purchase_payload(
            data,
            supplier["id"],
            idempotency_key=str(uuid4()),
            supplier_invoice_number="CONCURRENT-INVOICE-01",
        )
        for _ in range(2)
    ]
    url = f"/v1/pharmacies/{data['pharmacy']}/purchases"
    barrier = Barrier(2)

    def submit_purchase(payload):
        barrier.wait()
        return client.post(url, json=payload)

    with ThreadPoolExecutor(max_workers=2) as pool:
        responses = list(pool.map(submit_purchase, payloads))
    assert sorted(response.status_code for response in responses) == [201, 409]
    with engine.connect() as connection:
        assert connection.execute(
            select(func.count()).select_from(purchase_rows).where(
                purchase_rows.c.pharmacy_id == data["pharmacy"],
                purchase_rows.c.supplier_invoice_number == "CONCURRENT-INVOICE-01",
            )
        ).scalar_one() == 1


def test_local_development_sessions_are_fictional_and_role_authorized(
    inventory_api_state,
    monkeypatch,
):
    """يصدر هويات خيالية محلية مع استمرار تفويض الأدوار من قاعدة البيانات."""
    client, engine, _, _ = inventory_api_state
    monkeypatch.setenv("APP_ENV", "development")
    monkeypatch.setenv("GREENCARE_DEV_SESSIONS_ENABLED", "true")
    monkeypatch.setenv("GREENCARE_DEV_SESSION_SECRET", "")
    response = client.post("/v1/dev/sessions")
    assert response.status_code == 200
    sessions = {entry["role"]: entry for entry in response.json()}
    assert set(sessions) == {
        "customer",
        "owner",
        "pharmacist",
        "cashier",
        "warehouse_employee",
    }
    assert all(entry["expires_in"] == 3600 for entry in sessions.values())

    original_override = app.dependency_overrides.pop(security.authenticated_subject)
    try:
        owner_headers = {
            "Authorization": f"Bearer {sessions['owner']['access_token']}"
        }
        owner = client.get("/v1/me", headers=owner_headers)
        assert owner.status_code == 200
        assert owner.json()["user_id"] == sessions["owner"]["user_id"]
        memberships_response = client.get("/v1/pharmacies", headers=owner_headers)
        assert memberships_response.status_code == 200
        assert memberships_response.json()[0]["role"] == "owner"
        assert memberships_response.json()[0]["pharmacy_id"] == sessions["owner"][
            "pharmacy_id"
        ]
        assert client.get(
            f"/v1/pharmacies/{sessions['owner']['pharmacy_id']}/suppliers",
            headers={"Authorization": f"Bearer {sessions['cashier']['access_token']}"},
        ).status_code == 403
        assert client.get(
            "/v1/pharmacies",
            headers={
                "Authorization": f"Bearer {sessions['customer']['access_token']}"
            },
        ).json() == []
    finally:
        app.dependency_overrides[security.authenticated_subject] = original_override

    session_ids = [UUID(entry["user_id"]) for entry in sessions.values()]
    with engine.connect() as connection:
        assert connection.execute(
            select(func.count())
            .select_from(profiles)
            .where(profiles.c.id.in_(session_ids))
        ).scalar_one() == 5
        assert connection.execute(
            select(func.count()).select_from(memberships).where(
                memberships.c.pharmacy_id == UUID(sessions["owner"]["pharmacy_id"])
            )
        ).scalar_one() == 4
    repeated = client.post("/v1/dev/sessions")
    assert repeated.status_code == 200
    assert {
        entry["role"]: entry["user_id"] for entry in repeated.json()
    } == {
        role: entry["user_id"] for role, entry in sessions.items()
    }


def test_local_development_sessions_and_tokens_are_disabled_in_production(
    inventory_api_state,
    monkeypatch,
):
    """يرفض إصدار الجلسات والتحقق من رموزها عندما لا تكون البيئة محلية."""
    client, _, _, _ = inventory_api_state
    monkeypatch.setenv("APP_ENV", "development")
    monkeypatch.setenv("GREENCARE_DEV_SESSIONS_ENABLED", "true")
    monkeypatch.setenv("GREENCARE_DEV_SESSION_SECRET", "synthetic-secret-for-tests-only-0001")
    issued = client.post("/v1/dev/sessions")
    assert issued.status_code == 200
    owner_token = next(
        entry["access_token"]
        for entry in issued.json()
        if entry["role"] == "owner"
    )

    original_override = app.dependency_overrides.pop(security.authenticated_subject)
    monkeypatch.setenv("APP_ENV", "production")
    try:
        assert client.post("/v1/dev/sessions").status_code == 404
        protected = client.get(
            "/v1/me",
            headers={"Authorization": f"Bearer {owner_token}"},
        )
        assert protected.status_code == 401
    finally:
        app.dependency_overrides[security.authenticated_subject] = original_override
