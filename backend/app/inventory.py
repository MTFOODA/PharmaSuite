"""إدارة استلام الدفعات وقراءة الكميات المتاحة داخل الصيدلية.

Inventory receipts are atomic, idempotent, and cost-preserving.
"""

from datetime import date
from decimal import Decimal
from typing import Annotated, Literal
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, ConfigDict, Field, field_validator
from sqlalchemy import (
    Boolean,
    Date,
    DateTime,
    Integer,
    Numeric,
    String,
    Uuid,
    case,
    column,
    func,
    insert,
    or_,
    select,
    table,
    text,
)
from sqlalchemy.engine import Connection, RowMapping

from app.authorization import authorize_pharmacy_roles
from app.database import get_connection
from app.security import authenticated_subject

router = APIRouter(prefix="/v1/pharmacies/{pharmacy_id}/inventory", tags=["inventory"])
RECEIPT_ROLES = frozenset({"owner", "pharmacist", "warehouse_employee"})
READ_ROLES = RECEIPT_ROLES
products = table(
    "pharmacy_products",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("category_id", Uuid()),
    column("name_en", String()),
    column("name_ar", String()),
    column("product_kind", String()),
    column("verification_status", String()),
    column("listing_status", String()),
    column("selling_price", Numeric(12, 2)),
    column("minimum_stock", Integer()),
)
categories = table(
    "categories",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("name_en", String()),
    column("name_ar", String()),
)
thresholds = table(
    "product_location_thresholds",
    column("pharmacy_id", Uuid()),
    column("pharmacy_product_id", Uuid()),
    column("location_id", Uuid()),
    column("minimum_stock", Integer()),
)
barcodes = table(
    "product_barcodes",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("pharmacy_product_id", Uuid()),
    column("barcode", String()),
)
locations = table(
    "stock_locations",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("name", String()),
    column("location_type", String()),
    column("is_active", Boolean()),
)
positions = table(
    "storage_positions",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("location_id", Uuid()),
    column("code", String()),
    column("is_active", Boolean()),
)
batches = table(
    "inventory_batches",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("pharmacy_product_id", Uuid()),
    column("lot_number", String()),
    column("expires_on", Date()),
    column("received_quantity", Integer()),
    column("unit_cost", Numeric(12, 2)),
    column("created_at", DateTime(timezone=True)),
)
balances = table(
    "inventory_balances",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("batch_id", Uuid()),
    column("location_id", Uuid()),
    column("storage_position_id", Uuid()),
    column("quantity_on_hand", Integer()),
    column("quantity_reserved", Integer()),
    column("updated_at", DateTime(timezone=True)),
)
movements = table(
    "stock_movements",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("batch_id", Uuid()),
    column("location_id", Uuid()),
    column("movement_type", String()),
    column("quantity_delta", Integer()),
    column("idempotency_key", Uuid()),
    column("line_number", Integer()),
    column("actor_profile_id", Uuid()),
    column("reference", String()),
    column("created_at", DateTime(timezone=True)),
)


class StockReceiptCreate(BaseModel):
    """بيانات استلام دفعة واحدة إلى موقع مخزون محدد."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    product_id: UUID
    location_id: UUID
    storage_position_id: UUID | None = None
    lot_number: str = Field(min_length=1, max_length=100)
    expires_on: date | None = None
    quantity: int = Field(gt=0, le=2_147_483_647)
    unit_cost: Decimal = Field(ge=0, max_digits=12, decimal_places=2)
    idempotency_key: UUID
    reference: str | None = Field(default=None, max_length=120)

    @field_validator("lot_number")
    @classmethod
    def validate_lot_number(cls, value: str) -> str:
        """ارفض أرقام الدفعات الفارغة أو محارف NUL."""
        if not value.strip() or "\x00" in value:
            raise ValueError("Lot number must be nonblank and contain no NUL")
        return value

    @field_validator("reference")
    @classmethod
    def validate_reference(cls, value: str | None) -> str | None:
        """امنع محارف NUL في مرجع الاستلام الاختياري."""
        if value is not None and "\x00" in value:
            raise ValueError("Reference must not contain NUL")
        return value


class ReceiptResponse(BaseModel):
    """نتيجة الاستلام مع تفاصيل التكلفة والحركة والكميات."""

    pharmacy_id: UUID
    product_id: UUID
    batch_id: UUID
    movement_id: UUID
    lot_number: str
    expires_on: date | None
    quantity_received: int
    unit_cost: Decimal
    location_id: UUID
    storage_position_id: UUID | None
    quantity_on_hand: int
    quantity_reserved: int
    available_quantity: int
    idempotency_key: UUID
    replayed: bool


class StockLocationResponse(BaseModel):
    """بيانات موقع المخزون النشط المتاحة لموظفي الصيدلية."""

    id: UUID
    name: str
    location_type: Literal["warehouse", "store", "other"]


class AvailableBatchResponse(BaseModel):
    """كمية متاحة لدفعة وموقع بعينهما بعد استبعاد المنتهي."""

    batch_id: UUID
    lot_number: str
    expires_on: date | None
    unit_cost: Decimal
    location_id: UUID
    storage_position_id: UUID | None
    quantity_on_hand: int
    quantity_reserved: int
    available_quantity: int


class ProductAvailabilityResponse(BaseModel):
    """إجمالي المتاح والدفعات مرتبة حسب FEFO."""

    product_id: UUID
    total_available: int
    batches: list[AvailableBatchResponse]


class InventoryItemResponse(BaseModel):
    """بيانات مخزون المنتج والدفعة والموقع مع الكمية القابلة للبيع."""

    product_id: UUID
    name_en: str
    name_ar: str | None
    product_kind: str
    verification_status: str
    listing_status: str
    category_id: UUID | None
    category_name_en: str | None
    category_name_ar: str | None
    selling_price: Decimal
    batch_id: UUID | None
    lot_number: str | None
    expires_on: date | None
    unit_cost: Decimal | None
    location_id: UUID
    location_name: str
    location_type: Literal["warehouse", "store", "other"]
    storage_position_id: UUID | None
    storage_position_code: str | None
    quantity_on_hand: int
    quantity_reserved: int
    available_quantity: int
    minimum_stock: int


def _receipt_select():
    """اربط حركة الاستلام بالدفعة والرصيد لتكوين استجابة واحدة."""
    return (
        select(
            movements.c.id.label("movement_id"),
            movements.c.movement_type,
            movements.c.quantity_delta,
            movements.c.idempotency_key,
            movements.c.actor_profile_id,
            movements.c.reference,
            batches.c.id.label("batch_id"),
            batches.c.pharmacy_id,
            batches.c.pharmacy_product_id.label("product_id"),
            batches.c.lot_number,
            batches.c.expires_on,
            batches.c.received_quantity,
            batches.c.unit_cost,
            balances.c.location_id,
            balances.c.storage_position_id,
            balances.c.quantity_on_hand,
            balances.c.quantity_reserved,
        )
        .select_from(
            movements.join(
                batches,
                (batches.c.id == movements.c.batch_id)
                & (batches.c.pharmacy_id == movements.c.pharmacy_id),
            ).join(
                balances,
                (balances.c.batch_id == batches.c.id)
                & (balances.c.pharmacy_id == batches.c.pharmacy_id)
                & (balances.c.location_id == movements.c.location_id),
            )
        )
    )


def _receipt_response(row: RowMapping, replayed: bool) -> ReceiptResponse:
    """حوّل سجل الاستلام إلى استجابة دقيقة قابلة لإعادة التشغيل."""
    return ReceiptResponse(
        pharmacy_id=row["pharmacy_id"],
        product_id=row["product_id"],
        batch_id=row["batch_id"],
        movement_id=row["movement_id"],
        lot_number=row["lot_number"],
        expires_on=row["expires_on"],
        quantity_received=row["quantity_delta"],
        unit_cost=row["unit_cost"],
        location_id=row["location_id"],
        storage_position_id=row["storage_position_id"],
        quantity_on_hand=row["quantity_on_hand"],
        quantity_reserved=row["quantity_reserved"],
        available_quantity=row["quantity_on_hand"] - row["quantity_reserved"],
        idempotency_key=row["idempotency_key"],
        replayed=replayed,
    )


def _matches_receipt(
    row: RowMapping,
    pharmacy_id: UUID,
    subject: UUID,
    payload: StockReceiptCreate,
) -> bool:
    """تحقق من تطابق كل حقول الطلب عند إعادة استخدام مفتاحه."""
    return (
        row["movement_type"] == "receipt"
        and row["actor_profile_id"] == subject
        and row["pharmacy_id"] == pharmacy_id
        and row["product_id"] == payload.product_id
        and row["lot_number"] == payload.lot_number
        and row["expires_on"] == payload.expires_on
        and row["quantity_delta"] == payload.quantity
        and row["unit_cost"] == payload.unit_cost
        and row["location_id"] == payload.location_id
        and row["storage_position_id"] == payload.storage_position_id
        and row["reference"] == payload.reference
    )


@router.post("/receipts", response_model=ReceiptResponse, status_code=201)
def receive_stock(
    pharmacy_id: UUID,
    payload: StockReceiptCreate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> ReceiptResponse:
    """أنشئ الدفعة ورصيد الموقع وحركة الاستلام في معاملة واحدة."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, RECEIPT_ROLES)
        lock_key = f"{pharmacy_id}:{payload.idempotency_key}"
        connection.execute(
            text("SELECT pg_advisory_xact_lock(hashtextextended(:lock_key, 0))"),
            {"lock_key": lock_key},
        )
        existing = connection.execute(
            _receipt_select().where(
                movements.c.pharmacy_id == pharmacy_id,
                movements.c.idempotency_key == payload.idempotency_key,
                movements.c.line_number == 0,
            )
        ).mappings().first()
        if existing is not None:
            if not _matches_receipt(existing, pharmacy_id, subject, payload):
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Idempotency key was already used for a different receipt",
                )
            return _receipt_response(existing, replayed=True)

        product_exists = connection.execute(
            select(products.c.id).where(
                products.c.id == payload.product_id,
                products.c.pharmacy_id == pharmacy_id,
            )
        ).first()
        if product_exists is None:
            raise HTTPException(status_code=404, detail="Product not found")
        location = connection.execute(
            select(locations.c.id).where(
                locations.c.id == payload.location_id,
                locations.c.pharmacy_id == pharmacy_id,
                locations.c.is_active.is_(True),
            )
        ).first()
        if location is None:
            raise HTTPException(status_code=404, detail="Active stock location not found")
        if payload.storage_position_id is not None:
            position = connection.execute(
                select(positions.c.id).where(
                    positions.c.id == payload.storage_position_id,
                    positions.c.pharmacy_id == pharmacy_id,
                    positions.c.location_id == payload.location_id,
                    positions.c.is_active.is_(True),
                )
            ).first()
            if position is None:
                raise HTTPException(status_code=404, detail="Active storage position not found")
        if payload.expires_on is not None:
            current_date = connection.execute(select(func.current_date())).scalar_one()
            if payload.expires_on < current_date:
                raise HTTPException(
                    status_code=422,
                    detail="Expired stock cannot be received into sellable inventory",
                )

        batch_id, movement_id = uuid4(), uuid4()
        connection.execute(
            insert(batches).values(
                id=batch_id,
                pharmacy_id=pharmacy_id,
                pharmacy_product_id=payload.product_id,
                lot_number=payload.lot_number,
                expires_on=payload.expires_on,
                received_quantity=payload.quantity,
                unit_cost=payload.unit_cost,
            )
        )
        connection.execute(
            insert(balances).values(
                id=uuid4(),
                pharmacy_id=pharmacy_id,
                batch_id=batch_id,
                location_id=payload.location_id,
                storage_position_id=payload.storage_position_id,
                quantity_on_hand=payload.quantity,
                quantity_reserved=0,
            )
        )
        connection.execute(
            insert(movements).values(
                id=movement_id,
                pharmacy_id=pharmacy_id,
                batch_id=batch_id,
                location_id=payload.location_id,
                movement_type="receipt",
                quantity_delta=payload.quantity,
                idempotency_key=payload.idempotency_key,
                line_number=0,
                actor_profile_id=subject,
                reference=payload.reference,
            )
        )
        result = connection.execute(
            _receipt_select().where(movements.c.id == movement_id)
        ).mappings().one()
        response = _receipt_response(result, replayed=False)
    return response


@router.get("/products", response_model=list[InventoryItemResponse])
def list_inventory_items(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
    location_id: Annotated[UUID | None, Query()] = None,
    search: Annotated[str | None, Query(max_length=120)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 100,
    offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> list[InventoryItemResponse]:
    """اعرض صفحات المخزون حسب الدفعة والموقع مع احترام صلاحيات الصيدلية."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, READ_ROLES)
        if location_id is not None:
            active_location = connection.execute(
                select(locations.c.id).where(
                    locations.c.id == location_id,
                    locations.c.pharmacy_id == pharmacy_id,
                    locations.c.is_active.is_(True),
                )
            ).first()
            if active_location is None:
                raise HTTPException(status_code=404, detail="Location not found")

        stock_rows = (
            select(
                batches.c.pharmacy_id.label("pharmacy_id"),
                batches.c.pharmacy_product_id.label("product_id"),
                batches.c.id.label("batch_id"),
                batches.c.lot_number.label("lot_number"),
                batches.c.expires_on.label("expires_on"),
                batches.c.unit_cost.label("unit_cost"),
                balances.c.location_id.label("location_id"),
                balances.c.storage_position_id.label("storage_position_id"),
                balances.c.quantity_on_hand.label("quantity_on_hand"),
                balances.c.quantity_reserved.label("quantity_reserved"),
            )
            .select_from(
                batches.join(
                    balances,
                    (balances.c.batch_id == batches.c.id)
                    & (balances.c.pharmacy_id == batches.c.pharmacy_id),
                )
            )
            .subquery()
        )
        available = or_(
            stock_rows.c.expires_on.is_(None),
            stock_rows.c.expires_on >= func.current_date(),
        )
        available_quantity = case(
            (
                available,
                func.greatest(
                    0,
                    func.coalesce(stock_rows.c.quantity_on_hand, 0)
                    - func.coalesce(stock_rows.c.quantity_reserved, 0),
                ),
            ),
            else_=0,
        )
        statement = (
            select(
                products.c.id.label("product_id"),
                products.c.name_en,
                products.c.name_ar,
                products.c.product_kind,
                products.c.verification_status,
                products.c.listing_status,
                products.c.category_id,
                categories.c.name_en.label("category_name_en"),
                categories.c.name_ar.label("category_name_ar"),
                products.c.selling_price,
                stock_rows.c.batch_id,
                stock_rows.c.lot_number,
                stock_rows.c.expires_on,
                stock_rows.c.unit_cost,
                locations.c.id.label("location_id"),
                locations.c.name.label("location_name"),
                locations.c.location_type,
                stock_rows.c.storage_position_id,
                positions.c.code.label("storage_position_code"),
                func.coalesce(stock_rows.c.quantity_on_hand, 0).label(
                    "quantity_on_hand"
                ),
                func.coalesce(stock_rows.c.quantity_reserved, 0).label(
                    "quantity_reserved"
                ),
                available_quantity.label("available_quantity"),
                func.coalesce(
                    thresholds.c.minimum_stock,
                    products.c.minimum_stock,
                ).label("minimum_stock"),
            )
            .select_from(
                products.join(
                    locations,
                    (locations.c.pharmacy_id == products.c.pharmacy_id)
                    & locations.c.is_active.is_(True),
                )
                .outerjoin(
                    categories,
                    (categories.c.id == products.c.category_id)
                    & (categories.c.pharmacy_id == products.c.pharmacy_id),
                )
                .outerjoin(
                    thresholds,
                    (thresholds.c.pharmacy_id == products.c.pharmacy_id)
                    & (thresholds.c.pharmacy_product_id == products.c.id)
                    & (thresholds.c.location_id == locations.c.id),
                )
                .outerjoin(
                    stock_rows,
                    (stock_rows.c.pharmacy_id == products.c.pharmacy_id)
                    & (stock_rows.c.product_id == products.c.id)
                    & (stock_rows.c.location_id == locations.c.id),
                )
                .outerjoin(
                    positions,
                    (positions.c.id == stock_rows.c.storage_position_id)
                    & (positions.c.pharmacy_id == products.c.pharmacy_id)
                    & (positions.c.location_id == locations.c.id),
                )
            )
            .where(products.c.pharmacy_id == pharmacy_id)
        )
        if location_id is not None:
            statement = statement.where(locations.c.id == location_id)
        if search and search.strip():
            pattern = f"%{search.strip()}%"
            barcode_match = (
                select(barcodes.c.id)
                .where(
                    barcodes.c.pharmacy_id == pharmacy_id,
                    barcodes.c.pharmacy_product_id == products.c.id,
                    barcodes.c.barcode.ilike(pattern),
                )
                .exists()
            )
            statement = statement.where(
                or_(
                    products.c.name_en.ilike(pattern),
                    products.c.name_ar.ilike(pattern),
                    stock_rows.c.lot_number.ilike(pattern),
                    barcode_match,
                )
            )
        statement = statement.order_by(
            products.c.name_en,
            locations.c.name,
            stock_rows.c.expires_on.asc().nulls_last(),
            stock_rows.c.lot_number,
            stock_rows.c.batch_id,
        ).limit(limit).offset(offset)
        rows = connection.execute(statement).mappings()
        return [InventoryItemResponse.model_validate(row) for row in rows]


@router.get(
    "/products/{product_id}/availability",
    response_model=ProductAvailabilityResponse,
)
def get_product_availability(
    pharmacy_id: UUID,
    product_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
    location_id: Annotated[UUID | None, Query()] = None,
) -> ProductAvailabilityResponse:
    """اعرض الرصيد المتاح ورتبه حسب الأقرب انتهاءً مع استبعاد المنتهي."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, READ_ROLES)
        product = connection.execute(
            select(products.c.id).where(
                products.c.id == product_id,
                products.c.pharmacy_id == pharmacy_id,
            )
        ).first()
        if product is None:
            raise HTTPException(status_code=404, detail="Product not found")
        available = balances.c.quantity_on_hand - balances.c.quantity_reserved
        statement = (
            select(
                batches.c.id.label("batch_id"),
                batches.c.lot_number,
                batches.c.expires_on,
                batches.c.unit_cost,
                balances.c.location_id,
                balances.c.storage_position_id,
                balances.c.quantity_on_hand,
                balances.c.quantity_reserved,
                available.label("available_quantity"),
            )
            .select_from(
                batches.join(
                    balances,
                    (balances.c.batch_id == batches.c.id)
                    & (balances.c.pharmacy_id == batches.c.pharmacy_id),
                ).join(
                    locations,
                    (locations.c.id == balances.c.location_id)
                    & (locations.c.pharmacy_id == balances.c.pharmacy_id),
                )
            )
            .where(
                batches.c.pharmacy_id == pharmacy_id,
                batches.c.pharmacy_product_id == product_id,
                locations.c.is_active.is_(True),
                available > 0,
                (batches.c.expires_on.is_(None))
                | (batches.c.expires_on >= func.current_date()),
            )
        )
        if location_id is not None:
            statement = statement.where(balances.c.location_id == location_id)
        rows = connection.execute(
            statement.order_by(batches.c.expires_on.asc().nulls_last(), batches.c.created_at, batches.c.id)
        ).mappings()
        batch_rows = [AvailableBatchResponse.model_validate(row) for row in rows]
    return ProductAvailabilityResponse(
        product_id=product_id,
        total_available=sum(row.available_quantity for row in batch_rows),
        batches=batch_rows,
    )


@router.get("/locations", response_model=list[StockLocationResponse])
def list_stock_locations(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> list[StockLocationResponse]:
    """اعرض مواقع المخزون النشطة داخل الصيدلية بعد التحقق من الدور."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, READ_ROLES)
        rows = connection.execute(
            select(
                locations.c.id,
                locations.c.name,
                locations.c.location_type,
            )
            .where(
                locations.c.pharmacy_id == pharmacy_id,
                locations.c.is_active.is_(True),
            )
            .order_by(locations.c.name, locations.c.id)
        ).mappings()
        result = [StockLocationResponse.model_validate(row) for row in rows]
    return result
