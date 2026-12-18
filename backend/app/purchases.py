"""تسجيل المشتريات واستلامها ذرياً في مخزون الصيدلية."""

import hashlib
import json
from datetime import date, datetime
from decimal import Decimal
from typing import Annotated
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
    column,
    func,
    insert,
    select,
    table,
    text,
    update,
)
from sqlalchemy.dialects.postgresql import insert as postgresql_insert
from sqlalchemy.engine import Connection, RowMapping

from app.authorization import authorize_pharmacy_roles
from app.database import get_connection
from app.security import authenticated_subject

router = APIRouter(prefix="/v1/pharmacies/{pharmacy_id}/purchases", tags=["purchases"])
PURCHASE_ROLES = frozenset({"owner", "pharmacist", "warehouse_employee"})

suppliers = table(
    "suppliers",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("company_name", String()),
    column("is_active", Boolean()),
)
products = table(
    "pharmacy_products",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("name_en", String()),
    column("minimum_stock", Integer()),
)
locations = table(
    "stock_locations",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("is_active", Boolean()),
)
positions = table(
    "storage_positions",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("location_id", Uuid()),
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
)
thresholds = table(
    "product_location_thresholds",
    column("pharmacy_id", Uuid()),
    column("pharmacy_product_id", Uuid()),
    column("location_id", Uuid()),
    column("minimum_stock", Integer()),
)
alerts = table(
    "stock_alerts",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("location_id", Uuid()),
    column("pharmacy_product_id", Uuid()),
    column("alert_type", String()),
    column("condition_key", String()),
    column("message", String()),
    column("created_at", DateTime(timezone=True)),
    column("resolved_at", DateTime(timezone=True)),
)
purchases = table(
    "purchases",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("supplier_id", Uuid()),
    column("supplier_invoice_number", String()),
    column("purchase_date", Date()),
    column("location_id", Uuid()),
    column("idempotency_key", Uuid()),
    column("request_hash", String()),
    column("subtotal", Numeric(14, 2)),
    column("created_by", Uuid()),
    column("created_at", DateTime(timezone=True)),
)
purchase_items = table(
    "purchase_items",
    column("purchase_id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("location_id", Uuid()),
    column("line_number", Integer()),
    column("batch_id", Uuid()),
    column("storage_position_id", Uuid()),
    column("quantity", Integer()),
    column("unit_cost", Numeric(12, 2)),
    column("line_total", Numeric(14, 2)),
)
MAX_TOTAL = Decimal("999999999999.99")


class PurchaseItemCreate(BaseModel):
    """بيانات المنتج والدفعة والموضع والتكلفة لسطر استلام واحد."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    product_id: UUID
    lot_number: str = Field(min_length=1, max_length=100)
    expires_on: date | None = None
    quantity: int = Field(gt=0, le=2_147_483_647)
    unit_cost: Decimal = Field(ge=0, max_digits=12, decimal_places=2)
    storage_position_id: UUID | None = None

    @field_validator("lot_number")
    @classmethod
    def validate_lot_number(cls, value: str) -> str:
        """ارفض رقم الدفعة الفارغ أو المحتوي على محارف NUL."""
        if not value.strip() or "\x00" in value:
            raise ValueError("Lot number must be nonblank and contain no NUL")
        return value


class PurchaseCreate(BaseModel):
    """فاتورة مورد كاملة ترسل كوحدة واحدة غير قابلة للتجزئة."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    supplier_id: UUID
    supplier_invoice_number: str = Field(min_length=1, max_length=120)
    purchase_date: date
    location_id: UUID
    idempotency_key: UUID
    items: list[PurchaseItemCreate] = Field(min_length=1, max_length=100)

    @field_validator("supplier_invoice_number")
    @classmethod
    def validate_invoice_number(cls, value: str) -> str:
        """ارفض رقم الفاتورة الفارغ أو محارف NUL."""
        if not value.strip() or "\x00" in value:
            raise ValueError("Invoice number must be nonblank and contain no NUL")
        return value


class PurchaseItemResponse(BaseModel):
    """تكلفة وكمية سطر شراء مرتبط بدفعة مخزون فعلية."""

    line_number: int
    product_id: UUID
    batch_id: UUID
    lot_number: str
    expires_on: date | None
    quantity: int
    unit_cost: Decimal
    line_total: Decimal
    storage_position_id: UUID | None


class PurchaseResponse(BaseModel):
    """رأس الفاتورة وأسطر الاستلام وحالة إعادة الطلب."""

    id: UUID
    pharmacy_id: UUID
    supplier_id: UUID
    supplier_invoice_number: str
    purchase_date: date
    location_id: UUID
    subtotal: Decimal
    created_by: UUID
    created_at: datetime
    idempotency_key: UUID
    replayed: bool
    items: list[PurchaseItemResponse]


def _request_hash(payload: PurchaseCreate) -> str:
    """أنشئ بصمة ثابتة تمنع إعادة استخدام المفتاح مع طلب مختلف."""
    data = json.dumps(
        payload.model_dump(mode="json"),
        ensure_ascii=True,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return hashlib.sha256(data).hexdigest()


def _purchase_response(
    connection: Connection,
    header: RowMapping,
    replayed: bool,
) -> PurchaseResponse:
    """اقرأ أسطر الفاتورة وبيانات الدفعات من سجل الاستلام المحفوظ."""
    rows = connection.execute(
        select(
            purchase_items.c.line_number,
            batches.c.pharmacy_product_id.label("product_id"),
            purchase_items.c.batch_id,
            batches.c.lot_number,
            batches.c.expires_on,
            purchase_items.c.quantity,
            purchase_items.c.unit_cost,
            purchase_items.c.line_total,
            purchase_items.c.storage_position_id,
        )
        .select_from(
            purchase_items.join(
                batches,
                (batches.c.id == purchase_items.c.batch_id)
                & (batches.c.pharmacy_id == purchase_items.c.pharmacy_id),
            )
        )
        .where(
            purchase_items.c.pharmacy_id == header["pharmacy_id"],
            purchase_items.c.purchase_id == header["id"],
        )
        .order_by(purchase_items.c.line_number)
    ).mappings()
    return PurchaseResponse(
        id=header["id"],
        pharmacy_id=header["pharmacy_id"],
        supplier_id=header["supplier_id"],
        supplier_invoice_number=header["supplier_invoice_number"],
        purchase_date=header["purchase_date"],
        location_id=header["location_id"],
        subtotal=header["subtotal"],
        created_by=header["created_by"],
        created_at=header["created_at"],
        idempotency_key=header["idempotency_key"],
        replayed=replayed,
        items=[PurchaseItemResponse.model_validate(row) for row in rows],
    )


def _reconcile_receiving_alerts(
    connection: Connection,
    pharmacy_id: UUID,
    received_lines: list[tuple[UUID, UUID, date | None, UUID]],
) -> None:
    """حدّث تنبيهات الحد الأدنى والانتهاء المتأثرة بالاستلام الجديد."""
    connection.execute(
        text("SELECT pg_advisory_xact_lock(hashtextextended(:lock_key, 0))"),
        {"lock_key": f"alerts:{pharmacy_id}"},
    )
    for product_id, location_id, expires_on, batch_id in received_lines:
        row = connection.execute(
            select(
                products.c.name_en,
                func.coalesce(
                    thresholds.c.minimum_stock,
                    products.c.minimum_stock,
                ).label("minimum_stock"),
                func.coalesce(
                    func.sum(
                        func.greatest(
                            balances.c.quantity_on_hand - balances.c.quantity_reserved,
                            0,
                        )
                    ).filter(
                        batches.c.expires_on.is_(None)
                        | (batches.c.expires_on >= func.current_date())
                    ),
                    0,
                ).label("available"),
            )
            .select_from(
                products.outerjoin(
                    thresholds,
                    (thresholds.c.pharmacy_id == products.c.pharmacy_id)
                    & (thresholds.c.pharmacy_product_id == products.c.id)
                    & (thresholds.c.location_id == location_id),
                )
                .outerjoin(
                    batches,
                    (batches.c.pharmacy_id == products.c.pharmacy_id)
                    & (batches.c.pharmacy_product_id == products.c.id),
                )
                .outerjoin(
                    balances,
                    (balances.c.pharmacy_id == batches.c.pharmacy_id)
                    & (balances.c.batch_id == batches.c.id)
                    & (balances.c.location_id == location_id),
                )
            )
            .where(
                products.c.id == product_id,
                products.c.pharmacy_id == pharmacy_id,
            )
            .group_by(
                products.c.name_en,
                products.c.minimum_stock,
                thresholds.c.minimum_stock,
            )
        ).mappings().one()
        available = int(row["available"])
        alert_type = (
            "out_of_stock"
            if available == 0
            else "low_stock"
            if available <= row["minimum_stock"]
            else None
        )
        condition_keys = [
            f"{kind}:{location_id}" for kind in ("low_stock", "out_of_stock")
        ]
        if alert_type is None:
            connection.execute(
                update(alerts)
                .where(
                    alerts.c.pharmacy_id == pharmacy_id,
                    alerts.c.pharmacy_product_id == product_id,
                    alerts.c.condition_key.in_(condition_keys),
                    alerts.c.resolved_at.is_(None),
                )
                .values(resolved_at=func.now())
            )
        else:
            key = f"{alert_type}:{location_id}"
            connection.execute(
                update(alerts)
                .where(
                    alerts.c.pharmacy_id == pharmacy_id,
                    alerts.c.pharmacy_product_id == product_id,
                    alerts.c.condition_key.in_(condition_keys),
                    alerts.c.condition_key != key,
                    alerts.c.resolved_at.is_(None),
                )
                .values(resolved_at=func.now())
            )
            connection.execute(
                postgresql_insert(alerts)
                .values(
                    id=uuid4(),
                    pharmacy_id=pharmacy_id,
                    location_id=location_id,
                    pharmacy_product_id=product_id,
                    alert_type=alert_type,
                    condition_key=key,
                    message=f"{row['name_en']}: {available} available",
                )
                .on_conflict_do_nothing(
                    index_elements=[
                        alerts.c.pharmacy_id,
                        alerts.c.pharmacy_product_id,
                        alerts.c.condition_key,
                    ],
                    index_where=alerts.c.resolved_at.is_(None),
                )
            )

        if expires_on is not None:
            current_date = connection.execute(select(func.current_date())).scalar_one()
            if expires_on <= current_date + (date.resolution * 30):
                expiry_type = "expired" if expires_on < current_date else "near_expiry"
                expiry_key = f"{expiry_type}:{batch_id}:{location_id}:30"
                connection.execute(
                    postgresql_insert(alerts)
                    .values(
                        id=uuid4(),
                        pharmacy_id=pharmacy_id,
                        location_id=location_id,
                        pharmacy_product_id=product_id,
                        alert_type=expiry_type,
                        condition_key=expiry_key,
                        message=f"{row['name_en']} batch {batch_id} expires {expires_on}",
                    )
                    .on_conflict_do_nothing(
                        index_elements=[
                            alerts.c.pharmacy_id,
                            alerts.c.pharmacy_product_id,
                            alerts.c.condition_key,
                        ],
                        index_where=alerts.c.resolved_at.is_(None),
                    )
                )


@router.post("", response_model=PurchaseResponse, status_code=status.HTTP_201_CREATED)
def post_purchase(
    pharmacy_id: UUID,
    payload: PurchaseCreate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> PurchaseResponse:
    """سجّل الفاتورة والدفعات والأرصدة والحركات في معاملة واحدة."""
    request_hash = _request_hash(payload)
    total = sum(
        (Decimal(item.quantity) * item.unit_cost for item in payload.items),
        start=Decimal("0.00"),
    )
    if total > MAX_TOTAL:
        raise HTTPException(status_code=422, detail="Purchase total exceeds supported precision")

    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, PURCHASE_ROLES)
        connection.execute(
            text("SELECT pg_advisory_xact_lock(hashtextextended(:lock_key, 0))"),
            {"lock_key": f"purchase-idempotency:{pharmacy_id}:{payload.idempotency_key}"},
        )
        existing = connection.execute(
            select(purchases).where(
                purchases.c.pharmacy_id == pharmacy_id,
                purchases.c.idempotency_key == payload.idempotency_key,
            )
        ).mappings().first()
        if existing is not None:
            if existing["created_by"] != subject or existing["request_hash"] != request_hash:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Idempotency key was already used for a different purchase",
                )
            return _purchase_response(connection, existing, replayed=True)
        movement_reuse = connection.execute(
            select(movements.c.id).where(
                movements.c.pharmacy_id == pharmacy_id,
                movements.c.idempotency_key == payload.idempotency_key,
            )
        ).first()
        if movement_reuse is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Idempotency key was already used by another stock operation",
            )

        invoice_lock = (
            f"purchase-invoice:{pharmacy_id}:{payload.supplier_id}:"
            f"{payload.supplier_invoice_number.lower()}"
        )
        connection.execute(
            text("SELECT pg_advisory_xact_lock(hashtextextended(:lock_key, 0))"),
            {"lock_key": invoice_lock},
        )
        supplier = connection.execute(
            select(suppliers)
            .where(
                suppliers.c.id == payload.supplier_id,
                suppliers.c.pharmacy_id == pharmacy_id,
                suppliers.c.is_active.is_(True),
            )
            .with_for_update()
        ).first()
        if supplier is None:
            raise HTTPException(status_code=404, detail="Active supplier not found")
        duplicate_invoice = connection.execute(
            select(purchases.c.id).where(
                purchases.c.pharmacy_id == pharmacy_id,
                purchases.c.supplier_id == payload.supplier_id,
                func.lower(purchases.c.supplier_invoice_number)
                == payload.supplier_invoice_number.lower(),
            )
        ).first()
        if duplicate_invoice is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Supplier invoice has already been posted",
            )

        location = connection.execute(
            select(locations.c.id).where(
                locations.c.id == payload.location_id,
                locations.c.pharmacy_id == pharmacy_id,
                locations.c.is_active.is_(True),
            )
        ).first()
        if location is None:
            raise HTTPException(status_code=404, detail="Active stock location not found")
        current_date = connection.execute(select(func.current_date())).scalar_one()
        validated_products: set[UUID] = set()
        for item in payload.items:
            if item.product_id not in validated_products:
                product = connection.execute(
                    select(products.c.id).where(
                        products.c.id == item.product_id,
                        products.c.pharmacy_id == pharmacy_id,
                    )
                ).first()
                if product is None:
                    raise HTTPException(status_code=404, detail="Product not found")
                validated_products.add(item.product_id)
            if item.storage_position_id is not None:
                position = connection.execute(
                    select(positions.c.id).where(
                        positions.c.id == item.storage_position_id,
                        positions.c.pharmacy_id == pharmacy_id,
                        positions.c.location_id == payload.location_id,
                        positions.c.is_active.is_(True),
                    )
                ).first()
                if position is None:
                    raise HTTPException(status_code=404, detail="Active storage position not found")
            if item.expires_on is not None and item.expires_on < current_date:
                raise HTTPException(
                    status_code=422,
                    detail="Expired stock cannot be received into sellable inventory",
                )

        purchase_id = uuid4()
        header = connection.execute(
            insert(purchases)
            .values(
                id=purchase_id,
                pharmacy_id=pharmacy_id,
                supplier_id=payload.supplier_id,
                supplier_invoice_number=payload.supplier_invoice_number,
                purchase_date=payload.purchase_date,
                location_id=payload.location_id,
                idempotency_key=payload.idempotency_key,
                request_hash=request_hash,
                subtotal=total,
                created_by=subject,
            )
            .returning(purchases)
        ).mappings().one()
        received_lines: list[tuple[UUID, UUID, date | None, UUID]] = []
        for line_number, item in enumerate(payload.items):
            batch_id = uuid4()
            line_total = Decimal(item.quantity) * item.unit_cost
            connection.execute(
                insert(batches).values(
                    id=batch_id,
                    pharmacy_id=pharmacy_id,
                    pharmacy_product_id=item.product_id,
                    lot_number=item.lot_number,
                    expires_on=item.expires_on,
                    received_quantity=item.quantity,
                    unit_cost=item.unit_cost,
                )
            )
            connection.execute(
                insert(purchase_items).values(
                    purchase_id=purchase_id,
                    pharmacy_id=pharmacy_id,
                    location_id=payload.location_id,
                    line_number=line_number,
                    batch_id=batch_id,
                    storage_position_id=item.storage_position_id,
                    quantity=item.quantity,
                    unit_cost=item.unit_cost,
                    line_total=line_total,
                )
            )
            connection.execute(
                insert(balances).values(
                    id=uuid4(),
                    pharmacy_id=pharmacy_id,
                    batch_id=batch_id,
                    location_id=payload.location_id,
                    storage_position_id=item.storage_position_id,
                    quantity_on_hand=item.quantity,
                    quantity_reserved=0,
                )
            )
            connection.execute(
                insert(movements).values(
                    id=uuid4(),
                    pharmacy_id=pharmacy_id,
                    batch_id=batch_id,
                    location_id=payload.location_id,
                    movement_type="receipt",
                    quantity_delta=item.quantity,
                    idempotency_key=payload.idempotency_key,
                    line_number=line_number,
                    actor_profile_id=subject,
                    reference=f"purchase:{purchase_id}:{line_number}",
                )
            )
            received_lines.append(
                (item.product_id, payload.location_id, item.expires_on, batch_id)
            )

        _reconcile_receiving_alerts(connection, pharmacy_id, received_lines)
        response = _purchase_response(connection, header, replayed=False)
    return response


@router.get("", response_model=list[PurchaseResponse])
def list_purchases(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
    supplier_id: UUID | None = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> list[PurchaseResponse]:
    """اعرض تاريخ فواتير الصيدلية مع تفاصيلها دون كشف مستأجر آخر."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, PURCHASE_ROLES)
        statement = select(purchases).where(purchases.c.pharmacy_id == pharmacy_id)
        if supplier_id is not None:
            statement = statement.where(purchases.c.supplier_id == supplier_id)
        headers = connection.execute(
            statement.order_by(
                purchases.c.purchase_date.desc(),
                purchases.c.created_at.desc(),
                purchases.c.id,
            )
            .limit(limit)
            .offset(offset)
        ).mappings()
        return [
            _purchase_response(connection, header, replayed=False)
            for header in headers
        ]


@router.get("/{purchase_id}", response_model=PurchaseResponse)
def get_purchase(
    pharmacy_id: UUID,
    purchase_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> PurchaseResponse:
    """اعرض فاتورة واحدة وأسطرها للمستخدم المخول في الصيدلية."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, PURCHASE_ROLES)
        header = connection.execute(
            select(purchases).where(
                purchases.c.id == purchase_id,
                purchases.c.pharmacy_id == pharmacy_id,
            )
        ).mappings().first()
        if header is None:
            raise HTTPException(status_code=404, detail="Purchase not found")
        return _purchase_response(connection, header, replayed=False)
