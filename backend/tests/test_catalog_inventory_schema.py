"""اختبر قيود مخطط الكتالوج والمخزون على PostgreSQL المعزول."""

import os
from datetime import datetime, timezone
from decimal import Decimal
from uuid import uuid4

import pytest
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
    insert,
    select,
    text,
    update,
)
from sqlalchemy.engine import Connection, make_url
from sqlalchemy.exc import DBAPIError, IntegrityError, SQLAlchemyError

NOW = datetime(2026, 1, 1, tzinfo=timezone.utc)
metadata = MetaData()
profiles = Table(
    "profiles",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("display_name", String(200)),
)
pharmacies = Table(
    "pharmacies",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("name_en", String(200), nullable=False),
    Column("name_ar", String(200)),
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
barcodes = Table(
    "product_barcodes",
    metadata,
    Column("id", Uuid(), primary_key=True),
    Column("pharmacy_id", Uuid(), nullable=False),
    Column("pharmacy_product_id", Uuid(), nullable=False),
    Column("barcode", String(64), nullable=False),
    Column("format", String(16), nullable=False),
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
transfers = Table(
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
)


@pytest.fixture
def inventory_fixture():
    """استخدم معاملة متراجعة في قاعدة PostgreSQL مخصصة للاختبارات فقط."""
    url = os.environ.get("GREENCARE_TEST_DATABASE_URL")
    if not url:
        pytest.skip("Set GREENCARE_TEST_DATABASE_URL to an isolated migrated test database")
    parsed = make_url(url)
    if (
        parsed.drivername != "postgresql+psycopg"
        or not parsed.database
        or not parsed.database.startswith("greencare_test_")
    ):
        pytest.fail("Schema tests require a greencare_test_ PostgreSQL database")
    engine = create_engine(parsed)
    try:
        with engine.connect() as connection:
            transaction = connection.begin()
            try:
                revision = connection.execute(
                    text("SELECT version_num FROM alembic_version")
                ).scalar_one()
                assert revision == "20261218_07"
                yield connection, _seed(connection)
            finally:
                transaction.rollback()
    finally:
        engine.dispose()


def test_business_tables_deny_public_api_roles(inventory_fixture):
    """تحمي سياسات RLS والصلاحيات جميع جداول العمل من واجهة البيانات العامة."""
    connection, _ = inventory_fixture
    tables = connection.execute(
        text(
            """
            SELECT c.oid, c.relname, c.relrowsecurity
            FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p')
            """
        )
    ).all()
    assert len(tables) >= 23
    assert all(row.relrowsecurity for row in tables)
    assert connection.execute(
        text(
            """
            SELECT count(*)
            FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            CROSS JOIN LATERAL aclexplode(c.relacl) a
            WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p')
              AND a.grantee = 0
            """
        )
    ).scalar_one() == 0

    privileges = "SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER"
    version = connection.dialect.server_version_info
    if version is not None and version >= (17,):
        privileges += ",MAINTAIN"
    for role in ("anon", "authenticated"):
        if not connection.execute(
            text("SELECT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :role)"),
            {"role": role},
        ).scalar_one():
            continue
        assert not connection.execute(
            text(
                """
                SELECT coalesce(bool_or(has_table_privilege(
                    :role, c.oid, :privileges
                )), false)
                FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
                WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p')
                """
            ),
            {"role": role, "privileges": privileges},
        ).scalar_one()


@pytest.mark.parametrize("role", ["anon", "authenticated"])
def test_public_api_roles_cannot_query_business_tables(inventory_fixture, role):
    """ارفض قراءة بيانات الصيدليات مباشرة حتى عند وجود أدوار Supabase."""
    connection, _ = inventory_fixture
    if not connection.execute(
        text("SELECT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :role)"),
        {"role": role},
    ).scalar_one():
        pytest.skip("Supabase-style API role is not present in the test server")
    savepoint = connection.begin_nested()
    try:
        connection.exec_driver_sql(f'SET LOCAL ROLE "{role}"')
        with pytest.raises(DBAPIError) as error:
            connection.exec_driver_sql("SELECT * FROM public.pharmacies LIMIT 1")
        assert error.value.orig.sqlstate == "42501"
    finally:
        savepoint.rollback()


def _seed(connection: Connection) -> dict[str, object]:
    """أدخل مستأجرين خياليين وبيانات مخزون مرتبطة للاختبارات."""
    first_user, second_user = uuid4(), uuid4()
    first_pharmacy, second_pharmacy = uuid4(), uuid4()
    first_category, second_category = uuid4(), uuid4()
    first_product, second_product = uuid4(), uuid4()
    warehouse, store, other_tenant_location = uuid4(), uuid4(), uuid4()
    shelf, other_shelf = uuid4(), uuid4()
    batch = uuid4()
    connection.execute(
        insert(profiles),
        [
            {"id": first_user, "display_name": "Test owner"},
            {"id": second_user, "display_name": "Other owner"},
        ],
    )
    connection.execute(
        insert(pharmacies),
        [
            {"id": first_pharmacy, "name_en": "Test Pharmacy", "name_ar": None},
            {"id": second_pharmacy, "name_en": "Other Pharmacy", "name_ar": None},
        ],
    )
    connection.execute(
        insert(categories),
        [
            {
                "id": first_category,
                "pharmacy_id": first_pharmacy,
                "parent_id": None,
                "slug": "medicines",
                "name_en": "Medicines",
                "name_ar": None,
                "description_en": None,
                "description_ar": None,
                "display_order": 0,
                "is_visible": True,
                "archived_at": None,
                "created_at": NOW,
            },
            {
                "id": second_category,
                "pharmacy_id": second_pharmacy,
                "parent_id": None,
                "slug": "medicines",
                "name_en": "Medicines",
                "name_ar": None,
                "description_en": None,
                "description_ar": None,
                "display_order": 0,
                "is_visible": True,
                "archived_at": None,
                "created_at": NOW,
            },
        ],
    )
    now = NOW
    for product_id, pharmacy_id, category_id, kind, verification, listing in [
        (first_product, first_pharmacy, first_category, "medicine", "verified", "published"),
        (second_product, second_pharmacy, second_category, "health_product", "unverified", "draft"),
    ]:
        connection.execute(
            insert(products).values(
                id=product_id,
                pharmacy_id=pharmacy_id,
                global_product_id=None,
                category_id=category_id,
                name_en="Test product",
                name_ar=None,
                description_en=None,
                description_ar=None,
                product_kind=kind,
                verification_status=verification,
                listing_status=listing,
                selling_price=Decimal("12.34"),
                minimum_stock=2,
                created_at=now,
                updated_at=now,
            )
        )
    for location_id, pharmacy_id, name in [
        (warehouse, first_pharmacy, "Warehouse"),
        (store, first_pharmacy, "Store"),
        (other_tenant_location, second_pharmacy, "Warehouse"),
    ]:
        connection.execute(
            insert(locations).values(
                id=location_id,
                pharmacy_id=pharmacy_id,
                name=name,
                location_type="warehouse",
                is_active=True,
                created_at=now,
            )
        )
    for position_id, pharmacy_id, location_id, code in [
        (shelf, first_pharmacy, warehouse, "A1"),
        (other_shelf, second_pharmacy, other_tenant_location, "A1"),
    ]:
        connection.execute(
            insert(positions).values(
                id=position_id,
                pharmacy_id=pharmacy_id,
                location_id=location_id,
                code=code,
                description=None,
                is_active=True,
            )
        )
    connection.execute(
        insert(batches).values(
            id=batch,
            pharmacy_id=first_pharmacy,
            pharmacy_product_id=first_product,
            lot_number="LOT-1",
            expires_on=None,
            received_quantity=5,
            unit_cost=Decimal("3.27"),
            created_at=now,
        )
    )
    connection.execute(
        insert(balances).values(
            id=uuid4(),
            pharmacy_id=first_pharmacy,
            batch_id=batch,
            location_id=warehouse,
            storage_position_id=shelf,
            quantity_on_hand=5,
            quantity_reserved=1,
            updated_at=now,
        )
    )
    return {
        "user": first_user,
        "pharmacy": first_pharmacy,
        "other_pharmacy": second_pharmacy,
        "category": first_category,
        "other_category": second_category,
        "product": first_product,
        "other_product": second_product,
        "warehouse": warehouse,
        "store": store,
        "other_location": other_tenant_location,
        "shelf": shelf,
        "other_shelf": other_shelf,
        "batch": batch,
    }


def _integrity_error(connection: Connection, statement) -> None:
    """تحقق من رفض القيد داخل نقطة حفظ كي تستمر المعاملة الخارجية."""
    with pytest.raises(IntegrityError), connection.begin_nested():
        connection.execute(statement)


def test_tenant_scoped_foreign_keys_and_exact_money(inventory_fixture):
    """تمنع المفاتيح المركبة خلط مستأجرين وتحفظ الأسعار الدقيقة."""
    connection, data = inventory_fixture
    _integrity_error(
        connection,
        insert(products).values(
            id=uuid4(),
            pharmacy_id=data["pharmacy"],
            global_product_id=None,
            category_id=data["other_category"],
            name_en="Cross tenant",
            name_ar=None,
            description_en=None,
            description_ar=None,
            product_kind="health_product",
            verification_status="verified",
            listing_status="draft",
            selling_price=Decimal("0.10"),
            minimum_stock=0,
            created_at=NOW,
            updated_at=NOW,
        ),
    )
    price = connection.execute(
        select(products.c.selling_price).where(products.c.id == data["product"])
    ).scalar_one()
    assert price == Decimal("12.34")


def test_unverified_medicine_cannot_be_published(inventory_fixture):
    """يرفض قيد قاعدة البيانات نشر دواء لم يتم التحقق منه."""
    connection, data = inventory_fixture
    _integrity_error(
        connection,
        update(products)
        .where(products.c.id == data["product"])
        .values(verification_status="unverified"),
    )


def test_inventory_checks_and_position_tenant_location_scope(inventory_fixture):
    """تمنع القيود الرصيد السالب والحجز الزائد والموقع الرفّي الخاطئ."""
    connection, data = inventory_fixture
    _integrity_error(
        connection,
        insert(balances).values(
            id=uuid4(),
            pharmacy_id=data["pharmacy"],
            batch_id=data["batch"],
            location_id=data["store"],
            storage_position_id=data["shelf"],
            quantity_on_hand=1,
            quantity_reserved=0,
            updated_at=NOW,
        ),
    )
    _integrity_error(
        connection,
        update(balances)
        .where(balances.c.batch_id == data["batch"])
        .values(quantity_reserved=6),
    )
    _integrity_error(
        connection,
        update(balances)
        .where(balances.c.batch_id == data["batch"])
        .values(quantity_on_hand=-1, quantity_reserved=0),
    )


def test_batch_balances_are_unique_per_storage_position(inventory_fixture):
    """يحفظ الرصيد المنقسم على الرفوف ويرفض تكرار موضع الدفعة نفسه."""
    connection, data = inventory_fixture
    second_shelf = uuid4()
    connection.execute(
        insert(positions).values(
            id=second_shelf,
            pharmacy_id=data["pharmacy"],
            location_id=data["warehouse"],
            code="A2",
            description=None,
            is_active=True,
        )
    )
    second_balance = {
        "id": uuid4(),
        "pharmacy_id": data["pharmacy"],
        "batch_id": data["batch"],
        "location_id": data["warehouse"],
        "storage_position_id": second_shelf,
        "quantity_on_hand": 2,
        "quantity_reserved": 0,
        "updated_at": NOW,
    }
    connection.execute(insert(balances).values(**second_balance))
    _integrity_error(
        connection,
        insert(balances).values(**{**second_balance, "id": uuid4()}),
    )

    unassigned = {**second_balance, "id": uuid4(), "storage_position_id": None}
    connection.execute(insert(balances).values(**unassigned))
    _integrity_error(
        connection,
        insert(balances).values(
            **{**unassigned, "id": uuid4(), "quantity_on_hand": 1}
        ),
    )


def test_unverified_product_and_duplicate_barcode_constraints(inventory_fixture):
    """يرفض النشر غير المتحقق منه والباركود المكرر داخل الصيدلية."""
    connection, data = inventory_fixture
    _integrity_error(
        connection,
        insert(products).values(
            id=uuid4(),
            pharmacy_id=data["pharmacy"],
            global_product_id=None,
            category_id=data["category"],
            name_en="Unverified medicine",
            name_ar=None,
            description_en=None,
            description_ar=None,
            product_kind="medicine",
            verification_status="unverified",
            listing_status="published",
            selling_price=Decimal("1.00"),
            minimum_stock=0,
            created_at=NOW,
            updated_at=NOW,
        ),
    )
    statement = insert(barcodes).values(
        id=uuid4(),
        pharmacy_id=data["pharmacy"],
        pharmacy_product_id=data["product"],
        barcode="1234567890123",
        format="ean13",
    )
    connection.execute(statement)
    _integrity_error(connection, statement.values(id=uuid4()))


def test_stock_movement_idempotency_and_append_only_trigger(inventory_fixture):
    """يمنع القيد التكرار والتعديل أو الحذف من سجل المخزون."""
    connection, data = inventory_fixture
    key = uuid4()
    movement = insert(movements).values(
        id=uuid4(),
        pharmacy_id=data["pharmacy"],
        batch_id=data["batch"],
        location_id=data["warehouse"],
        movement_type="receipt",
        quantity_delta=5,
        idempotency_key=key,
        line_number=0,
        actor_profile_id=data["user"],
        reference=None,
        created_at=NOW,
    )
    connection.execute(movement)
    _integrity_error(connection, movement.values(id=uuid4()))
    with pytest.raises(SQLAlchemyError, match="append-only"), connection.begin_nested():
        connection.execute(
            update(movements)
            .where(movements.c.idempotency_key == key)
            .values(quantity_delta=4)
        )
    with pytest.raises(SQLAlchemyError, match="append-only"), connection.begin_nested():
        connection.execute(
            movements.delete().where(movements.c.idempotency_key == key)
        )


def test_fefo_index_exists_for_tenant_product_expiry(inventory_fixture):
    """يضمن وجود فهرس FEFO المحدد لاستعلامات التخصيص اللاحقة."""
    connection, _ = inventory_fixture
    indexes = connection.execute(
        text(
            "SELECT indexname FROM pg_indexes "
            "WHERE schemaname = current_schema() AND tablename = 'inventory_batches'"
        )
    ).scalars()
    assert "ix_inventory_batches_fefo" in set(indexes)
