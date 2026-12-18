"""اختبر معاملات استلام المخزون وتوافر الدفعات ببيانات اصطناعية."""

import os
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta, timezone
from decimal import Decimal
from pathlib import Path
from threading import Barrier
from threading import Barrier
from uuid import uuid4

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
    insert,
    select,
    text,
    update,
)
from sqlalchemy.engine import make_url
from sqlalchemy.exc import SQLAlchemyError

from app import database, security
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
    location, other_location = uuid4(), uuid4()
    position = uuid4()
    now = date.today()
    created_at = datetime.now(timezone.utc)
    with engine.begin() as connection:
        config = Config(str(Path(__file__).resolve().parents[1] / "alembic.ini"))
        head = ScriptDirectory.from_config(config).get_current_head()
        revision = connection.execute(
            text("SELECT version_num FROM alembic_version")
        ).scalar_one()
        assert revision == head == "20261218_04"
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
        for location_id, pharmacy_id, name in (
            (location, pharmacy, "Main"),
            (other_location, other_pharmacy, "Other"),
        ):
            connection.execute(
                insert(locations).values(
                    id=location_id,
                    pharmacy_id=pharmacy_id,
                    name=name,
                    location_type="warehouse",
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
                "location": location,
                "other_location": other_location,
                "position": position,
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
    } == {"A-1", "B-2"}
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
    assert sorted(response.json()["created"] for response in responses) == [0, 3]
    assert all(response.json()["active"] == 3 for response in responses)
    repeated = client.post(reconcile_url)
    assert repeated.json() == {"created": 0, "resolved": 0, "active": 3}
    current = client.get(f"/v1/pharmacies/{pharmacy_id}/alerts")
    assert current.status_code == 200
    assert {row["alert_type"] for row in current.json()} == {
        "low_stock",
        "near_expiry",
        "expired",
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
    assert resolved.json() == {"created": 0, "resolved": 3, "active": 0}
    assert client.get(f"/v1/pharmacies/{pharmacy_id}/alerts").json() == []
    assert len(
        client.get(
            f"/v1/pharmacies/{pharmacy_id}/alerts", params={"active_only": "false"}
        ).json()
    ) == 3
