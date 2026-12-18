"""إدارة مواقع التخزين والتنبيهات المحسوبة من أرصدة المخزون الحقيقية."""

from datetime import datetime
from datetime import timedelta
from typing import Annotated, Literal
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import (
    Boolean,
    Date,
    DateTime,
    Integer,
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
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.engine import Connection
from sqlalchemy.exc import IntegrityError

from app.authorization import authorize_pharmacy_roles
from app.database import get_connection
from app.security import authenticated_subject

router = APIRouter(
    prefix="/v1/pharmacies/{pharmacy_id}",
    tags=["shelves-and-alerts"],
)
ALERT_ROLES = frozenset({"owner", "pharmacist", "warehouse_employee"})
locations = table(
    "stock_locations",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("name", String()),
    column("is_active", Boolean()),
)
positions = table(
    "storage_positions",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("location_id", Uuid()),
    column("code", String()),
    column("description", String()),
    column("is_active", Boolean()),
)
products = table(
    "pharmacy_products",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("name_en", String()),
    column("minimum_stock", Integer()),
)
batches = table(
    "inventory_batches",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("pharmacy_product_id", Uuid()),
    column("lot_number", String()),
    column("expires_on", Date()),
)
balances = table(
    "inventory_balances",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("batch_id", Uuid()),
    column("location_id", Uuid()),
    column("quantity_on_hand", Integer()),
    column("quantity_reserved", Integer()),
)
thresholds = table(
    "product_location_thresholds",
    column("pharmacy_id", Uuid()),
    column("pharmacy_product_id", Uuid()),
    column("location_id", Uuid()),
    column("minimum_stock", Integer()),
    column("updated_at", DateTime(timezone=True)),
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


class PositionCreate(BaseModel):
    """موقع رفّي تابع لموقع مخزون نشط."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    location_id: UUID
    code: str = Field(min_length=1, max_length=40)
    description: str | None = Field(default=None, max_length=200)


class PositionResponse(BaseModel):
    """بيانات موقع التخزين دون كشف مستأجر آخر."""

    id: UUID
    pharmacy_id: UUID
    location_id: UUID
    code: str
    description: str | None
    is_active: bool


class ThresholdUpdate(BaseModel):
    """الحد الأدنى للمنتج في موقع مخزون محدد."""

    model_config = ConfigDict(extra="forbid")
    minimum_stock: int = Field(ge=0, le=2_147_483_647)


class ThresholdResponse(BaseModel):
    """الحد الذي ستستخدمه عملية توليد التنبيهات."""

    pharmacy_id: UUID
    product_id: UUID
    location_id: UUID
    minimum_stock: int


class AlertResponse(BaseModel):
    """تنبيه مخزون نشط أو تاريخي."""

    id: UUID
    pharmacy_id: UUID
    location_id: UUID | None
    pharmacy_product_id: UUID
    alert_type: str
    condition_key: str
    message: str | None
    created_at: datetime
    resolved_at: datetime | None


class ReconcileResponse(BaseModel):
    """ملخص تشغيل آمن ومتكرر لمزامنة حالات التنبيه."""

    created: int
    resolved: int
    active: int


@router.get(
    "/locations/{location_id}/positions",
    response_model=list[PositionResponse],
)
def list_positions(
    pharmacy_id: UUID,
    location_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> list[PositionResponse]:
    """اعرض مواقع التخزين النشطة التابعة للصيدلية والموقع المطلوب."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, ALERT_ROLES)
        location = connection.execute(
            select(locations.c.id).where(
                locations.c.id == location_id,
                locations.c.pharmacy_id == pharmacy_id,
                locations.c.is_active.is_(True),
            )
        ).first()
        if location is None:
            raise HTTPException(status_code=404, detail="Active stock location not found")
        rows = connection.execute(
            select(positions)
            .where(
                positions.c.pharmacy_id == pharmacy_id,
                positions.c.location_id == location_id,
                positions.c.is_active.is_(True),
            )
            .order_by(positions.c.code, positions.c.id)
        )
        return [PositionResponse.model_validate(row._mapping) for row in rows]


@router.post(
    "/storage-positions",
    response_model=PositionResponse,
    status_code=201,
)
def create_position(
    pharmacy_id: UUID,
    payload: PositionCreate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> PositionResponse:
    """أنشئ موقع تخزين ضمن موقع نشط وبصلاحية المخزن أو الإدارة."""
    try:
        with connection.begin():
            authorize_pharmacy_roles(connection, pharmacy_id, subject, ALERT_ROLES)
            location = connection.execute(
                select(locations.c.id).where(
                    locations.c.id == payload.location_id,
                    locations.c.pharmacy_id == pharmacy_id,
                    locations.c.is_active.is_(True),
                )
            ).first()
            if location is None:
                raise HTTPException(status_code=404, detail="Active stock location not found")
            position_id = uuid4()
            connection.execute(
                insert(positions).values(
                    id=position_id,
                    pharmacy_id=pharmacy_id,
                    **payload.model_dump(),
                    is_active=True,
                )
            )
            row = connection.execute(
                select(positions).where(positions.c.id == position_id)
            ).mappings().one()
            return PositionResponse.model_validate(row)
    except IntegrityError as error:
        raise HTTPException(status_code=409, detail="Storage position code already exists") from error


@router.put(
    "/products/{product_id}/locations/{location_id}/minimum-stock",
    response_model=ThresholdResponse,
)
def set_location_threshold(
    pharmacy_id: UUID,
    product_id: UUID,
    location_id: UUID,
    payload: ThresholdUpdate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> ThresholdResponse:
    """احفظ حداً أدنى خاصاً بالموقع دون تعديل رصيد المنتج."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, ALERT_ROLES)
        product = connection.execute(
            select(products.c.id).where(
                products.c.id == product_id,
                products.c.pharmacy_id == pharmacy_id,
            )
        ).first()
        location = connection.execute(
            select(locations.c.id).where(
                locations.c.id == location_id,
                locations.c.pharmacy_id == pharmacy_id,
                locations.c.is_active.is_(True),
            )
        ).first()
        if product is None or location is None:
            raise HTTPException(status_code=404, detail="Product or active location not found")
        connection.execute(
            pg_insert(thresholds)
            .values(
                pharmacy_id=pharmacy_id,
                pharmacy_product_id=product_id,
                location_id=location_id,
                minimum_stock=payload.minimum_stock,
            )
            .on_conflict_do_update(
                index_elements=[
                    thresholds.c.pharmacy_id,
                    thresholds.c.pharmacy_product_id,
                    thresholds.c.location_id,
                ],
                set_={
                    "minimum_stock": payload.minimum_stock,
                    "updated_at": func.now(),
                },
            )
        )
        return ThresholdResponse(
            pharmacy_id=pharmacy_id,
            product_id=product_id,
            location_id=location_id,
            minimum_stock=payload.minimum_stock,
        )


@router.post("/alerts/reconcile", response_model=ReconcileResponse)
def reconcile_alerts(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
    expiry_days: Annotated[Literal[30, 60, 90], Query()] = 30,
) -> ReconcileResponse:
    """ولّد التنبيهات من المخزون الفعلي وأغلق الشروط التي زالت."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, ALERT_ROLES)
        connection.execute(
            text("SELECT pg_advisory_xact_lock(hashtextextended(:lock_key, 0))"),
            {"lock_key": f"alerts:{pharmacy_id}"},
        )
        current_date = connection.execute(select(func.current_date())).scalar_one()
        expiry_cutoff = current_date + timedelta(days=expiry_days)
        expected: dict[tuple[UUID, str], tuple[UUID | None, str, str]] = {}

        stock_rows = connection.execute(
            select(
                products.c.id.label("product_id"),
                products.c.name_en,
                locations.c.id.label("location_id"),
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
                        | (batches.c.expires_on >= current_date)
                    ),
                    0,
                ).label("available"),
            )
            .select_from(
                products.join(locations, locations.c.pharmacy_id == products.c.pharmacy_id)
                .outerjoin(
                    thresholds,
                    (thresholds.c.pharmacy_id == pharmacy_id)
                    & (thresholds.c.pharmacy_product_id == products.c.id)
                    & (thresholds.c.location_id == locations.c.id),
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
                    & (balances.c.location_id == locations.c.id),
                )
            )
            .where(
                products.c.pharmacy_id == pharmacy_id,
                locations.c.is_active.is_(True),
            )
            .group_by(
                products.c.id,
                products.c.name_en,
                locations.c.id,
                thresholds.c.minimum_stock,
            )
        ).mappings()
        for row in stock_rows:
            available = int(row["available"])
            alert_type = None
            if available == 0:
                alert_type = "out_of_stock"
            elif available <= row["minimum_stock"]:
                alert_type = "low_stock"
            if alert_type is not None:
                key = f"{alert_type}:{row['location_id']}"
                expected[(row["product_id"], key)] = (
                    row["location_id"],
                    alert_type,
                    f"{row['name_en']}: {available} available",
                )

        expiry_rows = connection.execute(
            select(
                batches.c.pharmacy_product_id.label("product_id"),
                batches.c.id.label("batch_id"),
                batches.c.expires_on,
                locations.c.id.label("location_id"),
                products.c.name_en,
                func.sum(
                    func.greatest(
                        balances.c.quantity_on_hand - balances.c.quantity_reserved,
                        0,
                    )
                ).label("available"),
            )
            .select_from(
                batches.join(
                    products,
                    (products.c.id == batches.c.pharmacy_product_id)
                    & (products.c.pharmacy_id == batches.c.pharmacy_id),
                )
                .join(
                    balances,
                    (balances.c.batch_id == batches.c.id)
                    & (balances.c.pharmacy_id == batches.c.pharmacy_id),
                )
                .join(
                    locations,
                    (locations.c.id == balances.c.location_id)
                    & (locations.c.pharmacy_id == balances.c.pharmacy_id),
                )
            )
            .where(
                batches.c.pharmacy_id == pharmacy_id,
                locations.c.is_active.is_(True),
                batches.c.expires_on.is_not(None),
                batches.c.expires_on <= expiry_cutoff,
            )
            .group_by(
                batches.c.pharmacy_product_id,
                batches.c.id,
                batches.c.expires_on,
                locations.c.id,
                products.c.name_en,
            )
        ).mappings()
        for row in expiry_rows:
            available = int(row["available"] or 0)
            if available <= 0:
                continue
            alert_type = "expired" if row["expires_on"] < current_date else "near_expiry"
            key = f"{alert_type}:{row['batch_id']}:{row['location_id']}:{expiry_days}"
            expected[(row["product_id"], key)] = (
                row["location_id"],
                alert_type,
                f"{row['name_en']} batch {row['batch_id']} expires {row['expires_on']}",
            )

        created = 0
        for (product_id, condition_key), (location_id, alert_type, message) in expected.items():
            inserted = connection.execute(
                pg_insert(alerts)
                .values(
                    id=uuid4(),
                    pharmacy_id=pharmacy_id,
                    location_id=location_id,
                    pharmacy_product_id=product_id,
                    alert_type=alert_type,
                    condition_key=condition_key,
                    message=message,
                )
                .on_conflict_do_nothing(
                    index_elements=[
                        alerts.c.pharmacy_id,
                        alerts.c.pharmacy_product_id,
                        alerts.c.condition_key,
                    ],
                    index_where=alerts.c.resolved_at.is_(None),
                )
                .returning(alerts.c.id)
            ).first()
            created += int(inserted is not None)

        active_rows = connection.execute(
            select(alerts.c.id, alerts.c.pharmacy_product_id, alerts.c.condition_key).where(
                alerts.c.pharmacy_id == pharmacy_id,
                alerts.c.resolved_at.is_(None),
            )
        ).mappings()
        stale_ids = [
            row["id"]
            for row in active_rows
            if (row["pharmacy_product_id"], row["condition_key"]) not in expected
        ]
        resolved = 0
        if stale_ids:
            resolved = connection.execute(
                update(alerts)
                .where(alerts.c.id.in_(stale_ids), alerts.c.resolved_at.is_(None))
                .values(resolved_at=func.now())
            ).rowcount or 0
        active_count = connection.execute(
            select(func.count()).select_from(alerts).where(
                alerts.c.pharmacy_id == pharmacy_id,
                alerts.c.resolved_at.is_(None),
            )
        ).scalar_one()
    return ReconcileResponse(created=created, resolved=resolved, active=active_count)


@router.get("/alerts", response_model=list[AlertResponse])
def list_alerts(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
    alert_type: Annotated[
        Literal["low_stock", "out_of_stock", "near_expiry", "expired"] | None,
        Query(),
    ] = None,
    active_only: bool = True,
) -> list[AlertResponse]:
    """اعرض التنبيهات المسجلة مع إمكانية تصفية النوع والحالة."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, ALERT_ROLES)
        statement = select(alerts).where(alerts.c.pharmacy_id == pharmacy_id)
        if active_only:
            statement = statement.where(alerts.c.resolved_at.is_(None))
        if alert_type is not None:
            statement = statement.where(alerts.c.alert_type == alert_type)
        rows = connection.execute(statement.order_by(alerts.c.created_at.desc()))
        return [AlertResponse.model_validate(row._mapping) for row in rows]
