"""إدارة الموردين وتصنيفات المنتجات الخاصة بكل صيدلية."""

from datetime import datetime
from typing import Annotated
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator
from sqlalchemy import (
    Boolean,
    DateTime,
    String,
    Uuid,
    column,
    delete,
    func,
    insert,
    select,
    table,
    update,
)
from sqlalchemy.engine import Connection, RowMapping

from app.authorization import authorize_pharmacy_roles
from app.database import get_connection
from app.security import authenticated_subject

router = APIRouter(prefix="/v1/pharmacies/{pharmacy_id}/suppliers", tags=["suppliers"])
READ_ROLES = frozenset({"owner", "pharmacist", "warehouse_employee"})
MANAGE_ROLES = frozenset({"owner", "pharmacist"})

suppliers = table(
    "suppliers",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("company_name", String()),
    column("contact_name", String()),
    column("phone", String()),
    column("email", String()),
    column("address", String()),
    column("payment_terms", String()),
    column("notes", String()),
    column("is_active", Boolean()),
    column("created_by", Uuid()),
    column("created_at", DateTime(timezone=True)),
    column("updated_at", DateTime(timezone=True)),
)
supplier_categories = table(
    "supplier_categories",
    column("pharmacy_id", Uuid()),
    column("supplier_id", Uuid()),
    column("category_id", Uuid()),
)
categories = table(
    "categories",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("archived_at", DateTime(timezone=True)),
)


class SupplierCreate(BaseModel):
    """بيانات مورد جديد وتصنيفات المنتجات التي يوردها."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    company_name: str = Field(min_length=1, max_length=200)
    contact_name: str | None = Field(default=None, max_length=200)
    phone: str | None = Field(default=None, max_length=40)
    email: str | None = Field(default=None, max_length=254)
    address: str | None = Field(default=None, max_length=500)
    product_category_ids: list[UUID] = Field(default_factory=list, max_length=100)
    payment_terms: str | None = Field(default=None, max_length=500)
    notes: str | None = Field(default=None, max_length=1000)
    is_active: bool = True

    @field_validator(
        "company_name",
        "contact_name",
        "phone",
        "email",
        "address",
        "payment_terms",
        "notes",
    )
    @classmethod
    def validate_text(cls, value: str | None) -> str | None:
        """ارفض محارف NUL وحوّل الحقول الاختيارية الفارغة إلى قيمة فارغة."""
        if value is not None and "\x00" in value:
            raise ValueError("Text fields must not contain NUL")
        if value == "":
            return None
        return value

    @field_validator("company_name")
    @classmethod
    def validate_company_name(cls, value: str) -> str:
        """تأكد من أن اسم الشركة غير فارغ بعد إزالة المسافات."""
        if not value.strip():
            raise ValueError("Company name must not be blank")
        return value

    @field_validator("product_category_ids")
    @classmethod
    def validate_category_ids(cls, values: list[UUID]) -> list[UUID]:
        """ارفض تكرار التصنيف قبل كتابة علاقة المورد."""
        if len(values) != len(set(values)):
            raise ValueError("Product category IDs must be unique")
        return values


class SupplierUpdate(BaseModel):
    """حقول مورد قابلة للتعديل دون حذف سجلات الشراء."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    company_name: str | None = Field(default=None, min_length=1, max_length=200)
    contact_name: str | None = Field(default=None, max_length=200)
    phone: str | None = Field(default=None, max_length=40)
    email: str | None = Field(default=None, max_length=254)
    address: str | None = Field(default=None, max_length=500)
    product_category_ids: list[UUID] | None = Field(default=None, max_length=100)
    payment_terms: str | None = Field(default=None, max_length=500)
    notes: str | None = Field(default=None, max_length=1000)
    is_active: bool | None = None

    @field_validator(
        "company_name",
        "contact_name",
        "phone",
        "email",
        "address",
        "payment_terms",
        "notes",
    )
    @classmethod
    def validate_text(cls, value: str | None) -> str | None:
        """ارفض محارف NUL مع السماح بمسح الحقول الاختيارية."""
        if value is not None and "\x00" in value:
            raise ValueError("Text fields must not contain NUL")
        if value == "":
            return None
        return value

    @field_validator("product_category_ids")
    @classmethod
    def validate_category_ids(cls, values: list[UUID] | None) -> list[UUID] | None:
        """ارفض تكرار التصنيف في قائمة التحديث."""
        if values is not None and len(values) != len(set(values)):
            raise ValueError("Product category IDs must be unique")
        return values

    @model_validator(mode="after")
    def reject_invalid_nulls(self) -> "SupplierUpdate":
        """امنع مسح اسم الشركة أو إرسال قيم null لحالة المورد وتصنيفاته."""
        if "company_name" in self.model_fields_set and self.company_name is None:
            raise ValueError("Company name cannot be null")
        if "is_active" in self.model_fields_set and self.is_active is None:
            raise ValueError("Active status cannot be null")
        if (
            "product_category_ids" in self.model_fields_set
            and self.product_category_ids is None
        ):
            raise ValueError("Product category IDs cannot be null")
        if not self.model_fields_set:
            raise ValueError("At least one supplier field must be provided")
        return self


class SupplierResponse(BaseModel):
    """بيانات المورد المصرح بها داخل مستأجر الصيدلية."""

    id: UUID
    pharmacy_id: UUID
    company_name: str
    contact_name: str | None
    phone: str | None
    email: str | None
    address: str | None
    product_category_ids: list[UUID]
    payment_terms: str | None
    notes: str | None
    is_active: bool
    created_at: datetime
    updated_at: datetime


def _category_ids(
    connection: Connection,
    pharmacy_id: UUID,
    supplier_id: UUID,
) -> list[UUID]:
    """اقرأ معرفات التصنيف للمورد داخل المستأجر نفسه."""
    return list(
        connection.execute(
            select(supplier_categories.c.category_id)
            .where(
                supplier_categories.c.pharmacy_id == pharmacy_id,
                supplier_categories.c.supplier_id == supplier_id,
            )
            .order_by(supplier_categories.c.category_id)
        ).scalars()
    )


def _supplier_response(
    connection: Connection,
    row: RowMapping,
) -> SupplierResponse:
    """حوّل سجل المورد إلى استجابة تشمل التصنيفات المسموح بها."""
    return SupplierResponse(
        id=row["id"],
        pharmacy_id=row["pharmacy_id"],
        company_name=row["company_name"],
        contact_name=row["contact_name"],
        phone=row["phone"],
        email=row["email"],
        address=row["address"],
        product_category_ids=_category_ids(
            connection,
            row["pharmacy_id"],
            row["id"],
        ),
        payment_terms=row["payment_terms"],
        notes=row["notes"],
        is_active=row["is_active"],
        created_at=row["created_at"],
        updated_at=row["updated_at"],
    )


def _require_categories(
    connection: Connection,
    pharmacy_id: UUID,
    category_ids: list[UUID],
) -> None:
    """تحقق من أن كل تصنيف نشط يعود إلى الصيدلية المطلوبة."""
    if not category_ids:
        return
    found = set(
        connection.execute(
            select(categories.c.id).where(
                categories.c.pharmacy_id == pharmacy_id,
                categories.c.id.in_(category_ids),
                categories.c.archived_at.is_(None),
            )
        ).scalars()
    )
    if found != set(category_ids):
        raise HTTPException(status_code=404, detail="Product category not found")


@router.get("", response_model=list[SupplierResponse])
def list_suppliers(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
    query: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    is_active: bool | None = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> list[SupplierResponse]:
    """اعرض الموردين مع بحث وصفحات محدودة بعد تفويض الدور."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, READ_ROLES)
        statement = select(suppliers).where(suppliers.c.pharmacy_id == pharmacy_id)
        if query is not None:
            statement = statement.where(
                func.lower(suppliers.c.company_name).contains(query.lower())
            )
        if is_active is not None:
            statement = statement.where(suppliers.c.is_active.is_(is_active))
        rows = connection.execute(
            statement.order_by(suppliers.c.company_name, suppliers.c.id)
            .limit(limit)
            .offset(offset)
        ).mappings()
        return [_supplier_response(connection, row) for row in rows]


@router.post("", response_model=SupplierResponse, status_code=status.HTTP_201_CREATED)
def create_supplier(
    pharmacy_id: UUID,
    payload: SupplierCreate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> SupplierResponse:
    """أنشئ مورداً وتصنيفاته في معاملة واحدة بصلاحية المالك أو الصيدلي."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, MANAGE_ROLES)
        _require_categories(connection, pharmacy_id, payload.product_category_ids)
        supplier_id = uuid4()
        row = connection.execute(
            insert(suppliers)
            .values(
                id=supplier_id,
                pharmacy_id=pharmacy_id,
                company_name=payload.company_name,
                contact_name=payload.contact_name,
                phone=payload.phone,
                email=payload.email,
                address=payload.address,
                payment_terms=payload.payment_terms,
                notes=payload.notes,
                is_active=payload.is_active,
                created_by=subject,
            )
            .returning(suppliers)
        ).mappings().one()
        if payload.product_category_ids:
            connection.execute(
                insert(supplier_categories),
                [
                    {
                        "pharmacy_id": pharmacy_id,
                        "supplier_id": supplier_id,
                        "category_id": category_id,
                    }
                    for category_id in payload.product_category_ids
                ],
            )
        return _supplier_response(connection, row)


@router.get("/{supplier_id}", response_model=SupplierResponse)
def get_supplier(
    pharmacy_id: UUID,
    supplier_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> SupplierResponse:
    """اعرض مورداً واحداً بعد التحقق من عضوية الصيدلية."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, READ_ROLES)
        row = connection.execute(
            select(suppliers).where(
                suppliers.c.id == supplier_id,
                suppliers.c.pharmacy_id == pharmacy_id,
            )
        ).mappings().first()
        if row is None:
            raise HTTPException(status_code=404, detail="Supplier not found")
        return _supplier_response(connection, row)


@router.patch("/{supplier_id}", response_model=SupplierResponse)
def update_supplier(
    pharmacy_id: UUID,
    supplier_id: UUID,
    payload: SupplierUpdate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> SupplierResponse:
    """حدّث بيانات المورد وتصنيفاته دون حذف السجل أو سجل مشترياته."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, MANAGE_ROLES)
        row = connection.execute(
            select(suppliers)
            .where(
                suppliers.c.id == supplier_id,
                suppliers.c.pharmacy_id == pharmacy_id,
            )
            .with_for_update()
        ).mappings().first()
        if row is None:
            raise HTTPException(status_code=404, detail="Supplier not found")
        changes = payload.model_dump(
            exclude_unset=True,
            exclude={"product_category_ids"},
        )
        category_ids = payload.product_category_ids
        if category_ids is not None:
            _require_categories(connection, pharmacy_id, category_ids)
            connection.execute(
                delete(supplier_categories).where(
                    supplier_categories.c.pharmacy_id == pharmacy_id,
                    supplier_categories.c.supplier_id == supplier_id,
                )
            )
            if category_ids:
                connection.execute(
                    insert(supplier_categories),
                    [
                        {
                            "pharmacy_id": pharmacy_id,
                            "supplier_id": supplier_id,
                            "category_id": category_id,
                        }
                        for category_id in category_ids
                    ],
                )
        if changes:
            connection.execute(
                update(suppliers)
                .where(
                    suppliers.c.id == supplier_id,
                    suppliers.c.pharmacy_id == pharmacy_id,
                )
                .values(**changes, updated_at=func.now())
            )
        updated = connection.execute(
            select(suppliers).where(
                suppliers.c.id == supplier_id,
                suppliers.c.pharmacy_id == pharmacy_id,
            )
        ).mappings().one()
        return _supplier_response(connection, updated)
