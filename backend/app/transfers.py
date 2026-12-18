"""تنفيذ تحويلات المخزون الذرية بين المواقع ومواضع التخزين."""

import hashlib
import json
from datetime import datetime
from typing import Annotated
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, ConfigDict, Field, model_validator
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
from sqlalchemy.dialects.postgresql import insert as postgresql_insert
from sqlalchemy.engine import Connection, RowMapping

from app.authorization import authorize_pharmacy_roles
from app.database import get_connection
from app.security import authenticated_subject

router = APIRouter(
    prefix="/v1/pharmacies/{pharmacy_id}/inventory/transfers",
    tags=["inventory transfers"],
)
TRANSFER_ROLES = frozenset({"owner", "pharmacist", "warehouse_employee"})

products = table(
    "pharmacy_products",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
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
    column("expires_on", Date()),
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
transfers = table(
    "stock_transfers",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("source_location_id", Uuid()),
    column("destination_location_id", Uuid()),
    column("status", String()),
    column("idempotency_key", Uuid()),
    column("created_by", Uuid()),
    column("created_at", DateTime(timezone=True)),
    column("received_at", DateTime(timezone=True)),
    column("note", String()),
    column("request_hash", String()),
)
transfer_items = table(
    "stock_transfer_items",
    column("pharmacy_id", Uuid()),
    column("transfer_id", Uuid()),
    column("line_number", Integer()),
    column("batch_id", Uuid()),
    column("source_location_id", Uuid()),
    column("destination_location_id", Uuid()),
    column("source_storage_position_id", Uuid()),
    column("destination_storage_position_id", Uuid()),
    column("quantity", Integer()),
)


class TransferItemCreate(BaseModel):
    """بيانات كمية منتج مع اختيار دفعة أو تخصيص FEFO تلقائي."""

    model_config = ConfigDict(extra="forbid")

    product_id: UUID
    quantity: int = Field(gt=0, le=2_147_483_647)
    batch_id: UUID | None = None
    source_storage_position_id: UUID | None = None
    destination_storage_position_id: UUID | None = None


class StockTransferCreate(BaseModel):
    """طلب تحويل يؤكد كل أسطر المخزون في معاملة واحدة."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    source_location_id: UUID
    destination_location_id: UUID
    items: list[TransferItemCreate] = Field(min_length=1, max_length=100)
    idempotency_key: UUID
    note: str | None = Field(default=None, max_length=500)

    @model_validator(mode="after")
    def validate_note(self) -> "StockTransferCreate":
        """ارفض الملاحظات الفارغة أو محارف NUL دون تعديل وصف التحويل."""
        if self.note is not None and (not self.note.strip() or "\x00" in self.note):
            raise ValueError("Transfer note must be nonblank and contain no NUL")
        return self


class TransferLineResponse(BaseModel):
    """سطر تحويل واحد يوثق الدفعة والموضعين والكمية المنقولة."""

    line_number: int
    product_id: UUID
    batch_id: UUID
    source_location_id: UUID
    destination_location_id: UUID
    source_storage_position_id: UUID | None
    destination_storage_position_id: UUID | None
    quantity: int


class StockTransferResponse(BaseModel):
    """حالة التحويل ومصدره ووجهته وسجل الأسطر دون كشف تكلفة الشراء."""

    transfer_id: UUID
    pharmacy_id: UUID
    source_location_id: UUID
    destination_location_id: UUID
    status: str
    idempotency_key: UUID
    created_by: UUID
    created_at: datetime
    received_at: datetime | None
    note: str | None
    replayed: bool
    items: list[TransferLineResponse]


def _request_hash(payload: StockTransferCreate) -> str:
    """أنشئ بصمة ثابتة للتحقق من إعادة الطلب نفسه."""
    encoded = json.dumps(
        payload.model_dump(mode="json"),
        ensure_ascii=True,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def _transfer_response(
    connection: Connection,
    header: RowMapping,
    replayed: bool,
) -> StockTransferResponse:
    """اجمع سجل التحويل وأسطره من قاعدة البيانات بعد اكتمال المعاملة."""
    rows = connection.execute(
        select(
            transfer_items.c.line_number,
            batches.c.pharmacy_product_id.label("product_id"),
            transfer_items.c.batch_id,
            transfer_items.c.source_location_id,
            transfer_items.c.destination_location_id,
            transfer_items.c.source_storage_position_id,
            transfer_items.c.destination_storage_position_id,
            transfer_items.c.quantity,
        )
        .select_from(
            transfer_items.join(
                batches,
                (batches.c.id == transfer_items.c.batch_id)
                & (batches.c.pharmacy_id == transfer_items.c.pharmacy_id),
            )
        )
        .where(
            transfer_items.c.pharmacy_id == header["pharmacy_id"],
            transfer_items.c.transfer_id == header["id"],
        )
        .order_by(transfer_items.c.line_number)
    ).mappings()
    return StockTransferResponse(
        transfer_id=header["id"],
        pharmacy_id=header["pharmacy_id"],
        source_location_id=header["source_location_id"],
        destination_location_id=header["destination_location_id"],
        status=header["status"],
        idempotency_key=header["idempotency_key"],
        created_by=header["created_by"],
        created_at=header["created_at"],
        received_at=header["received_at"],
        note=header["note"],
        replayed=replayed,
        items=[TransferLineResponse.model_validate(row) for row in rows],
    )


def _require_active_location(
    connection: Connection,
    pharmacy_id: UUID,
    location_id: UUID,
) -> None:
    """تحقق من أن الموقع نشط ويتبع الصيدلية الحالية."""
    found = connection.execute(
        select(locations.c.id).where(
            locations.c.id == location_id,
            locations.c.pharmacy_id == pharmacy_id,
            locations.c.is_active.is_(True),
        )
    ).first()
    if found is None:
        raise HTTPException(status_code=404, detail="Active stock location not found")


def _require_active_position(
    connection: Connection,
    pharmacy_id: UUID,
    location_id: UUID,
    position_id: UUID,
) -> None:
    """تحقق من موضع نشط داخل الموقع المحدد والمستأجر نفسه."""
    found = connection.execute(
        select(positions.c.id).where(
            positions.c.id == position_id,
            positions.c.pharmacy_id == pharmacy_id,
            positions.c.location_id == location_id,
            positions.c.is_active.is_(True),
        )
    ).first()
    if found is None:
        raise HTTPException(status_code=404, detail="Active storage position not found")


@router.post("", response_model=StockTransferResponse, status_code=201)
def post_stock_transfer(
    pharmacy_id: UUID,
    payload: StockTransferCreate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> StockTransferResponse:
    """انقل الكمية المتاحة ذرياً مع حركات متقابلة وسجل قابل لإعادة المحاولة."""
    request_hash = _request_hash(payload)
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, TRANSFER_ROLES)
        idempotency_lock = f"{pharmacy_id}:{payload.idempotency_key}"
        connection.execute(
            text("SELECT pg_advisory_xact_lock(hashtextextended(:lock_key, 0))"),
            {"lock_key": idempotency_lock},
        )
        existing = connection.execute(
            select(transfers).where(
                transfers.c.pharmacy_id == pharmacy_id,
                transfers.c.idempotency_key == payload.idempotency_key,
            )
        ).mappings().first()
        if existing is not None:
            if (
                existing["created_by"] != subject
                or existing["request_hash"] != request_hash
            ):
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Idempotency key was already used for a different transfer",
                )
            return _transfer_response(connection, existing, replayed=True)
        movement_exists = connection.execute(
            select(movements.c.id).where(
                movements.c.pharmacy_id == pharmacy_id,
                movements.c.idempotency_key == payload.idempotency_key,
            )
        ).first()
        if movement_exists is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Idempotency key was already used by another stock operation",
            )

        for location_id in sorted(
            {str(payload.source_location_id), str(payload.destination_location_id)}
        ):
            connection.execute(
                text("SELECT pg_advisory_xact_lock(hashtextextended(:lock_key, 0))"),
                {"lock_key": f"transfer-location:{pharmacy_id}:{location_id}"},
            )
        _require_active_location(
            connection, pharmacy_id, payload.source_location_id
        )
        _require_active_location(
            connection, pharmacy_id, payload.destination_location_id
        )
        same_location = payload.source_location_id == payload.destination_location_id
        for item in payload.items:
            product_exists = connection.execute(
                select(products.c.id).where(
                    products.c.id == item.product_id,
                    products.c.pharmacy_id == pharmacy_id,
                )
            ).first()
            if product_exists is None:
                raise HTTPException(status_code=404, detail="Product not found")
            if same_location and (
                item.source_storage_position_id is None
                or item.destination_storage_position_id is None
                or item.source_storage_position_id
                == item.destination_storage_position_id
            ):
                raise HTTPException(
                    status_code=422,
                    detail="Position transfers require distinct source and destination positions",
                )
            if item.source_storage_position_id is not None:
                _require_active_position(
                    connection,
                    pharmacy_id,
                    payload.source_location_id,
                    item.source_storage_position_id,
                )
            if item.destination_storage_position_id is not None:
                _require_active_position(
                    connection,
                    pharmacy_id,
                    payload.destination_location_id,
                    item.destination_storage_position_id,
                )
            if item.batch_id is not None:
                batch_exists = connection.execute(
                    select(batches.c.id).where(
                        batches.c.id == item.batch_id,
                        batches.c.pharmacy_id == pharmacy_id,
                        batches.c.pharmacy_product_id == item.product_id,
                    )
                ).first()
                if batch_exists is None:
                    raise HTTPException(status_code=404, detail="Product batch not found")

        transfer_id = uuid4()
        connection.execute(
            insert(transfers).values(
                id=transfer_id,
                pharmacy_id=pharmacy_id,
                source_location_id=payload.source_location_id,
                destination_location_id=payload.destination_location_id,
                status="received",
                idempotency_key=payload.idempotency_key,
                created_by=subject,
                received_at=func.now(),
                note=payload.note,
                request_hash=request_hash,
            )
        )

        allocation_line = 0
        for item in payload.items:
            available_quantity = balances.c.quantity_on_hand - balances.c.quantity_reserved
            candidate_query = (
                select(
                    balances.c.id.label("balance_id"),
                    balances.c.batch_id,
                    balances.c.storage_position_id,
                    balances.c.quantity_on_hand,
                    balances.c.quantity_reserved,
                )
                .select_from(
                    balances.join(
                        batches,
                        (batches.c.id == balances.c.batch_id)
                        & (batches.c.pharmacy_id == balances.c.pharmacy_id),
                    )
                )
                .where(
                    balances.c.pharmacy_id == pharmacy_id,
                    balances.c.location_id == payload.source_location_id,
                    batches.c.pharmacy_product_id == item.product_id,
                    available_quantity > 0,
                    (batches.c.expires_on.is_(None))
                    | (batches.c.expires_on >= func.current_date()),
                )
            )
            if item.batch_id is not None:
                candidate_query = candidate_query.where(
                    balances.c.batch_id == item.batch_id
                )
            if item.source_storage_position_id is not None:
                candidate_query = candidate_query.where(
                    balances.c.storage_position_id == item.source_storage_position_id
                )
            candidates = connection.execute(
                candidate_query.order_by(
                    batches.c.expires_on.asc().nulls_last(),
                    batches.c.created_at,
                    batches.c.id,
                    balances.c.storage_position_id.asc().nulls_first(),
                    balances.c.id,
                ).with_for_update(of=balances)
            ).mappings().all()
            remaining = item.quantity
            for candidate in candidates:
                if remaining == 0:
                    break
                available = (
                    candidate["quantity_on_hand"] - candidate["quantity_reserved"]
                )
                quantity = min(remaining, available)
                source_update = connection.execute(
                    update(balances)
                    .where(
                        balances.c.id == candidate["balance_id"],
                        balances.c.quantity_on_hand
                        - balances.c.quantity_reserved
                        >= quantity,
                    )
                    .values(
                        quantity_on_hand=balances.c.quantity_on_hand - quantity,
                        updated_at=func.now(),
                    )
                )
                if source_update.rowcount != 1:
                    raise HTTPException(
                        status_code=status.HTTP_409_CONFLICT,
                        detail="Available stock changed; retry the transfer",
                    )

                destination_values = {
                    "id": uuid4(),
                    "pharmacy_id": pharmacy_id,
                    "batch_id": candidate["batch_id"],
                    "location_id": payload.destination_location_id,
                    "storage_position_id": item.destination_storage_position_id,
                    "quantity_on_hand": quantity,
                    "quantity_reserved": 0,
                }
                connection.execute(
                    postgresql_insert(balances)
                    .values(**destination_values)
                    .on_conflict_do_update(
                        index_elements=[
                            balances.c.pharmacy_id,
                            balances.c.batch_id,
                            balances.c.location_id,
                            balances.c.storage_position_id,
                        ],
                        set_={
                            "quantity_on_hand": balances.c.quantity_on_hand + quantity,
                            "updated_at": func.now(),
                        },
                    )
                )
                connection.execute(
                    insert(transfer_items).values(
                        pharmacy_id=pharmacy_id,
                        transfer_id=transfer_id,
                        line_number=allocation_line,
                        batch_id=candidate["batch_id"],
                        source_location_id=payload.source_location_id,
                        destination_location_id=payload.destination_location_id,
                        source_storage_position_id=candidate["storage_position_id"],
                        destination_storage_position_id=item.destination_storage_position_id,
                        quantity=quantity,
                    )
                )
                reference = f"transfer:{transfer_id}:{allocation_line}"
                for movement_line, location_id, delta in (
                    (
                        allocation_line * 2,
                        payload.source_location_id,
                        -quantity,
                    ),
                    (
                        allocation_line * 2 + 1,
                        payload.destination_location_id,
                        quantity,
                    ),
                ):
                    connection.execute(
                        insert(movements).values(
                            id=uuid4(),
                            pharmacy_id=pharmacy_id,
                            batch_id=candidate["batch_id"],
                            location_id=location_id,
                            movement_type="transfer",
                            quantity_delta=delta,
                            idempotency_key=payload.idempotency_key,
                            line_number=movement_line,
                            actor_profile_id=subject,
                            reference=reference,
                        )
                    )
                allocation_line += 1
                remaining -= quantity
            if remaining:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Insufficient non-expired available stock for transfer",
                )

        header = connection.execute(
            select(transfers).where(transfers.c.id == transfer_id)
        ).mappings().one()
        response = _transfer_response(connection, header, replayed=False)
    return response


@router.get("/{transfer_id}", response_model=StockTransferResponse)
def get_stock_transfer(
    pharmacy_id: UUID,
    transfer_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> StockTransferResponse:
    """اعرض تحويل الصيدلية المصرح بها دون كشف تكاليف الشراء."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, TRANSFER_ROLES)
        header = connection.execute(
            select(transfers).where(
                transfers.c.id == transfer_id,
                transfers.c.pharmacy_id == pharmacy_id,
            )
        ).mappings().first()
        if header is None:
            raise HTTPException(status_code=404, detail="Stock transfer not found")
        return _transfer_response(connection, header, replayed=False)
