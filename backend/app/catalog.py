"""إدارة الفئات والمنتجات والباركود ضمن الصيدلية المصرح بها.

Tenant-scoped catalog API; external catalog providers are not simulated here.
"""

import re
from decimal import Decimal
from typing import Annotated, Literal
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, ConfigDict, Field, field_validator
from sqlalchemy import (
    Boolean,
    DateTime,
    Integer,
    Numeric,
    String,
    Uuid,
    column,
    func,
    insert,
    or_,
    select,
    table,
    update,
)
from sqlalchemy.engine import Connection, Row
from sqlalchemy.exc import IntegrityError

from app.authorization import authorize_pharmacy_roles
from app.database import get_connection
from app.security import authenticated_subject

router = APIRouter(prefix="/v1/pharmacies/{pharmacy_id}", tags=["catalog"])
CATALOG_ROLES = frozenset({"owner", "pharmacist"})
SLUG_PATTERN = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
categories = table(
    "categories",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("parent_id", Uuid()),
    column("slug", String()),
    column("name_en", String()),
    column("name_ar", String()),
    column("description_en", String()),
    column("description_ar", String()),
    column("display_order", Integer()),
    column("is_visible", Boolean()),
    column("archived_at", DateTime(timezone=True)),
    column("created_at", DateTime(timezone=True)),
)
products = table(
    "pharmacy_products",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("global_product_id", Uuid()),
    column("category_id", Uuid()),
    column("name_en", String()),
    column("name_ar", String()),
    column("description_en", String()),
    column("description_ar", String()),
    column("product_kind", String()),
    column("verification_status", String()),
    column("listing_status", String()),
    column("selling_price", Numeric(12, 2)),
    column("minimum_stock", Integer()),
    column("created_at", DateTime(timezone=True)),
    column("updated_at", DateTime(timezone=True)),
)
global_products = table(
    "global_products",
    column("id", Uuid()),
    column("name_en", String()),
    column("name_ar", String()),
    column("active_ingredient", String()),
    column("manufacturer", String()),
    column("product_kind", String()),
    column("verification_status", String()),
    column("source_label", String()),
)
product_barcodes = table(
    "product_barcodes",
    column("id", Uuid()),
    column("pharmacy_id", Uuid()),
    column("pharmacy_product_id", Uuid()),
    column("barcode", String()),
    column("format", String()),
)


class CategoryCreate(BaseModel):
    """بيانات فئة محلية دون قبول هوية الصيدلية من جسم الطلب."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    slug: str = Field(min_length=1, max_length=140)
    name_en: str = Field(min_length=1, max_length=120)
    name_ar: str | None = Field(default=None, min_length=1, max_length=120)
    description_en: str | None = Field(default=None, max_length=500)
    description_ar: str | None = Field(default=None, max_length=500)
    parent_id: UUID | None = None
    display_order: int = Field(default=0, ge=0)
    is_visible: bool = True

    @field_validator("slug")
    @classmethod
    def validate_slug(cls, value: str) -> str:
        """وحّد المعرّف المرئي في الروابط وارفض المحارف غير الآمنة."""
        if not SLUG_PATTERN.fullmatch(value):
            raise ValueError("Slug must contain lowercase ASCII letters, digits, or hyphens")
        return value

    @field_validator("name_en", "name_ar")
    @classmethod
    def validate_nonblank_title(cls, value: str | None) -> str | None:
        """ارفض العناوين التي تصبح فارغة بعد إزالة المسافات."""
        if value is not None and not value.strip():
            raise ValueError("Category title must not be blank")
        return value


class CategoryResponse(BaseModel):
    """الفئة وبياناتها الثنائية اللغة."""

    id: UUID
    pharmacy_id: UUID
    parent_id: UUID | None
    slug: str
    name_en: str
    name_ar: str | None
    description_en: str | None
    description_ar: str | None
    display_order: int
    is_visible: bool


class ProductCreate(BaseModel):
    """إنشاء منتج صيدلية كمسودة غير منشورة وغير موثقة افتراضياً."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    category_id: UUID | None = None
    name_en: str = Field(min_length=1, max_length=200)
    name_ar: str | None = Field(default=None, min_length=1, max_length=200)
    description_en: str | None = Field(default=None, max_length=1000)
    description_ar: str | None = Field(default=None, max_length=1000)
    product_kind: Literal["medicine", "health_product", "device"]
    selling_price: Decimal = Field(ge=0, max_digits=12, decimal_places=2)
    minimum_stock: int = Field(default=0, ge=0)

    @field_validator("name_en", "name_ar")
    @classmethod
    def validate_nonblank_name(cls, value: str | None) -> str | None:
        """امنع الأسماء الفارغة والمحارف التي لا يقبلها PostgreSQL."""
        if value is not None and (not value.strip() or "\x00" in value):
            raise ValueError("Product name must be nonblank and contain no NUL")
        return value


class ProductUpdate(BaseModel):
    """حقول التعديل المسموحة دون تغيير التوثيق أو نوع المنتج."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    category_id: UUID | None = None
    name_en: str | None = Field(default=None, min_length=1, max_length=200)
    name_ar: str | None = Field(default=None, min_length=1, max_length=200)
    description_en: str | None = Field(default=None, max_length=1000)
    description_ar: str | None = Field(default=None, max_length=1000)
    selling_price: Decimal | None = Field(
        default=None, ge=0, max_digits=12, decimal_places=2
    )
    minimum_stock: int | None = Field(default=None, ge=0)

    @field_validator("name_en", "name_ar")
    @classmethod
    def validate_nonblank_name(cls, value: str | None) -> str | None:
        """ارفض الأسماء الفارغة والمحارف غير المدعومة."""
        if value is not None and (not value.strip() or "\x00" in value):
            raise ValueError("Product name must be nonblank and contain no NUL")
        return value

    @field_validator("name_en")
    @classmethod
    def require_english_name(cls, value: str | None) -> str:
        """لا تسمح بمسح الاسم الإلزامي عند تحديث المنتج."""
        if value is None:
            raise ValueError("English product name is required")
        return value

    @field_validator("selling_price", "minimum_stock")
    @classmethod
    def require_nonnull_values(cls, value: Decimal | int | None) -> Decimal | int:
        """ارفض null للحقول التي تفرضها قاعدة البيانات."""
        if value is None:
            raise ValueError("Field must not be null")
        return value

class ProductResponse(BaseModel):
    """بيانات المنتج المحلي مع السعر الدقيق وحالة النشر."""

    id: UUID
    pharmacy_id: UUID
    global_product_id: UUID | None
    category_id: UUID | None
    name_en: str
    name_ar: str | None
    description_en: str | None
    description_ar: str | None
    product_kind: str
    verification_status: str
    listing_status: str
    selling_price: Decimal
    minimum_stock: int


class BarcodeCreate(BaseModel):
    """ربط باركود معروف النوع بمنتج صيدلية واحد."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    barcode: str = Field(min_length=4, max_length=64)
    format: Literal["ean8", "ean13", "upca", "upce", "code128", "gs1"]


class BarcodeResponse(BaseModel):
    """نتيجة ربط الباركود دون كشف بيانات مستأجر آخر."""

    barcode: str
    format: str
    product: ProductResponse


def _category_row(connection: Connection, category_id: UUID, pharmacy_id: UUID) -> Row | None:
    """ابحث عن فئة ضمن الصيدلية حصراً."""
    return connection.execute(
        select(categories).where(
            categories.c.id == category_id,
            categories.c.pharmacy_id == pharmacy_id,
            categories.c.archived_at.is_(None),
        )
    ).first()


def _product_row(connection: Connection, product_id: UUID, pharmacy_id: UUID) -> Row | None:
    """ابحث عن منتج ضمن الصيدلية حصراً."""
    return connection.execute(
        select(products).where(
            products.c.id == product_id,
            products.c.pharmacy_id == pharmacy_id,
        )
    ).first()


def _handle_conflict() -> HTTPException:
    """حوّل تعارض الفهرس الفريد إلى خطأ API ثابت دون تسريب تفاصيل SQL."""
    return HTTPException(
        status_code=status.HTTP_409_CONFLICT,
        detail="A category slug, barcode, or related catalog value already exists",
    )


def _barcode_is_valid(value: str, barcode_format: str) -> bool:
    """تحقق من البنية ورقم التحقق للرموز الخطية الرقمية المعروفة."""
    if barcode_format == "code128":
        return bool(re.fullmatch(r"[\x20-\x7e]{4,64}", value))
    if barcode_format == "gs1":
        return bool(re.fullmatch(r"[\x20-\x7e\x1d]{4,64}", value))
    if not value.isascii() or not value.isdigit():
        return False
    if barcode_format in {"ean8", "ean13", "upca"}:
        data_lengths = {"ean8": 7, "ean13": 12, "upca": 11}
        if len(value) != data_lengths[barcode_format] + 1:
            return False
        data = [int(digit) for digit in value[:-1]]
        weights = [
            3 if (len(data) - 1 - index) % 2 == 0 else 1
            for index in range(len(data))
        ]
        expected = (10 - sum(digit * weight for digit, weight in zip(data, weights)) % 10) % 10
        return expected == int(value[-1])
    if barcode_format == "upce":
        if len(value) != 8 or value[0] not in "01":
            return False
        ns, d1, d2, d3, d4, d5, d6, check = value
        if d6 in "012":
            expanded = ns + d1 + d2 + d6 + "0000" + d3 + d4 + d5
        elif d6 == "3":
            expanded = ns + d1 + d2 + d3 + "00000" + d4 + d5
        elif d6 == "4":
            expanded = ns + d1 + d2 + d3 + d4 + "00000" + d5
        else:
            expanded = ns + d1 + d2 + d3 + d4 + d5 + "0000" + d6
        data = [int(digit) for digit in expanded]
        expected = (
            10
            - (
                sum(data[index] for index in range(0, 11, 2)) * 3
                + sum(data[index] for index in range(1, 11, 2))
            )
            % 10
        ) % 10
        return expected == int(check)
    return False


@router.get("/categories", response_model=list[CategoryResponse])
def list_categories(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> list[CategoryResponse]:
    """اعرض فئات الصيدلية الفعالة للأعضاء المخولين فقط."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, CATALOG_ROLES)
        rows = connection.execute(
            select(categories)
            .where(
                categories.c.pharmacy_id == pharmacy_id,
                categories.c.archived_at.is_(None),
            )
            .order_by(categories.c.display_order, categories.c.name_en, categories.c.id)
        )
        result = [CategoryResponse.model_validate(row._mapping) for row in rows]
    return result


@router.post("/categories", response_model=CategoryResponse, status_code=201)
def create_category(
    pharmacy_id: UUID,
    payload: CategoryCreate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> CategoryResponse:
    """أنشئ فئة ثنائية اللغة مع عزل الصيدلية وقيد الأبناء."""
    try:
        with connection.begin():
            authorize_pharmacy_roles(connection, pharmacy_id, subject, CATALOG_ROLES)
            if payload.parent_id is not None and _category_row(
                connection, payload.parent_id, pharmacy_id
            ) is None:
                raise HTTPException(status_code=404, detail="Parent category not found")
            category_id = uuid4()
            connection.execute(
                insert(categories).values(
                    id=category_id,
                    pharmacy_id=pharmacy_id,
                    **payload.model_dump(),
                )
            )
            row = _category_row(connection, category_id, pharmacy_id)
            if row is None:
                raise RuntimeError("Category disappeared during creation")
            result = CategoryResponse.model_validate(row._mapping)
    except IntegrityError as error:
        raise _handle_conflict() from error
    return result


@router.get("/products", response_model=list[ProductResponse])
def list_products(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
    query: Annotated[str | None, Query(max_length=120)] = None,
    listing_status: Literal["draft", "published", "unpublished", "archived"] | None = None,
    category_id: UUID | None = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> list[ProductResponse]:
    """ابحث في قائمة منتجات الصيدلية دون إظهار بيانات مستأجر آخر."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, CATALOG_ROLES)
        statement = select(products).where(products.c.pharmacy_id == pharmacy_id)
        if query and query.strip():
            escaped = (
                query.strip()
                .replace("\\", "\\\\")
                .replace("%", "\\%")
                .replace("_", "\\_")
            )
            pattern = f"%{escaped}%"
            statement = statement.where(
                or_(
                    products.c.name_en.ilike(pattern, escape="\\"),
                    products.c.name_ar.ilike(pattern, escape="\\"),
                )
            )
        if listing_status is not None:
            statement = statement.where(products.c.listing_status == listing_status)
        if category_id is not None:
            statement = statement.where(products.c.category_id == category_id)
        rows = connection.execute(
            statement.order_by(products.c.name_en, products.c.id).limit(limit).offset(offset)
        )
        result = [ProductResponse.model_validate(row._mapping) for row in rows]
    return result


@router.post("/products", response_model=ProductResponse, status_code=201)
def create_custom_product(
    pharmacy_id: UUID,
    payload: ProductCreate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> ProductResponse:
    """احفظ المنتج المخصص كمسودة غير موثقة دون أي صلاحية نشر ضمنية."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, CATALOG_ROLES)
        if payload.category_id is not None and _category_row(
            connection, payload.category_id, pharmacy_id
        ) is None:
            raise HTTPException(status_code=404, detail="Category not found")
        product_id = uuid4()
        connection.execute(
            insert(products).values(
                id=product_id,
                pharmacy_id=pharmacy_id,
                global_product_id=None,
                verification_status="unverified",
                listing_status="draft",
                **payload.model_dump(),
            )
        )
        row = _product_row(connection, product_id, pharmacy_id)
        if row is None:
            raise RuntimeError("Product disappeared during creation")
        result = ProductResponse.model_validate(row._mapping)
    return result


@router.patch("/products/{product_id}", response_model=ProductResponse)
def update_product(
    pharmacy_id: UUID,
    product_id: UUID,
    payload: ProductUpdate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> ProductResponse:
    """عدّل حقول المنتج المسموحة مع قفل صفه داخل معاملة التفويض."""
    values = payload.model_dump(exclude_unset=True)
    if not values:
        raise HTTPException(status_code=422, detail="At least one field is required")
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, CATALOG_ROLES)
        row = connection.execute(
            select(products)
            .where(
                products.c.id == product_id,
                products.c.pharmacy_id == pharmacy_id,
            )
            .with_for_update()
        ).first()
        if row is None:
            raise HTTPException(status_code=404, detail="Product not found")
        if "category_id" in values and values["category_id"] is not None:
            if _category_row(connection, values["category_id"], pharmacy_id) is None:
                raise HTTPException(status_code=404, detail="Category not found")
        connection.execute(
            update(products)
            .where(products.c.id == product_id, products.c.pharmacy_id == pharmacy_id)
            .values(**values, updated_at=func.now())
        )
        result = ProductResponse.model_validate(
            _product_row(connection, product_id, pharmacy_id)._mapping
        )
    return result


def _set_listing_status(
    pharmacy_id: UUID,
    product_id: UUID,
    subject: UUID,
    connection: Connection,
    new_status: Literal["published", "unpublished"],
) -> ProductResponse:
    """طبّق انتقال النشر على المنتج بعد قفل صفه والتحقق من حالته."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, CATALOG_ROLES)
        row = connection.execute(
            select(products)
            .where(
                products.c.id == product_id,
                products.c.pharmacy_id == pharmacy_id,
            )
            .with_for_update()
        ).first()
        if row is None:
            raise HTTPException(status_code=404, detail="Product not found")
        if (
            new_status == "published"
            and row.product_kind == "medicine"
            and row.verification_status != "verified"
        ):
            raise HTTPException(
                status_code=409,
                detail="Medicine identity and eligibility must be verified before publishing",
            )
        connection.execute(
            update(products)
            .where(products.c.id == product_id, products.c.pharmacy_id == pharmacy_id)
            .values(listing_status=new_status, updated_at=func.now())
        )
        result = ProductResponse.model_validate(
            _product_row(connection, product_id, pharmacy_id)._mapping
        )
    return result


@router.post("/products/{product_id}/publish", response_model=ProductResponse)
def publish_product(
    pharmacy_id: UUID,
    product_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> ProductResponse:
    """انشر منتجاً بعد تحقق قيد الدواء القانوني في قاعدة البيانات."""
    return _set_listing_status(pharmacy_id, product_id, subject, connection, "published")


@router.post("/products/{product_id}/unpublish", response_model=ProductResponse)
def unpublish_product(
    pharmacy_id: UUID,
    product_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> ProductResponse:
    """أوقف ظهور القائمة دون حذف بياناتها أو مخزونها التاريخي."""
    return _set_listing_status(pharmacy_id, product_id, subject, connection, "unpublished")


@router.post(
    "/products/{product_id}/barcodes",
    response_model=BarcodeResponse,
    status_code=201,
)
def add_product_barcode(
    pharmacy_id: UUID,
    product_id: UUID,
    payload: BarcodeCreate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> BarcodeResponse:
    """تحقق من بنية الرمز ورقم التحقق ثم اربطه داخل الصيدلية."""
    if not _barcode_is_valid(payload.barcode, payload.format):
        raise HTTPException(status_code=422, detail="Barcode is invalid for the selected format")
    try:
        with connection.begin():
            authorize_pharmacy_roles(connection, pharmacy_id, subject, CATALOG_ROLES)
            product = _product_row(connection, product_id, pharmacy_id)
            if product is None:
                raise HTTPException(status_code=404, detail="Product not found")
            connection.execute(
                insert(product_barcodes).values(
                    id=uuid4(),
                    pharmacy_id=pharmacy_id,
                    pharmacy_product_id=product_id,
                    barcode=payload.barcode,
                    format=payload.format,
                )
            )
            result = BarcodeResponse(
                barcode=payload.barcode,
                format=payload.format,
                product=ProductResponse.model_validate(product._mapping),
            )
    except IntegrityError as error:
        raise _handle_conflict() from error
    return result


@router.get("/products/by-barcode/{barcode}", response_model=BarcodeResponse)
def find_product_by_barcode(
    pharmacy_id: UUID,
    barcode: str,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> BarcodeResponse:
    """ابحث عن الباركود داخل الصيدلية فقط وأظهر نتيجة واضحة عند غيابه."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, CATALOG_ROLES)
        row = connection.execute(
            select(product_barcodes.c.barcode, product_barcodes.c.format, products)
            .select_from(
                product_barcodes.join(
                    products, products.c.id == product_barcodes.c.pharmacy_product_id
                )
            )
            .where(
                product_barcodes.c.pharmacy_id == pharmacy_id,
                product_barcodes.c.barcode == barcode,
            )
        ).first()
        if row is None:
            raise HTTPException(status_code=404, detail="Unknown barcode")
        values = row._mapping
        result = BarcodeResponse(
            barcode=values["barcode"],
            format=values["format"],
            product=ProductResponse.model_validate(
                {name: values[name] for name in ProductResponse.model_fields}
            ),
        )
    return result


@router.get("/global-catalog")
def search_global_catalog(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
    query: Annotated[str, Query(min_length=1, max_length=120)],
    limit: Annotated[int, Query(ge=1, le=100)] = 30,
    offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> list[dict[str, object]]:
    """ابحث في السجل المحلي الموثق دون محاكاة مزود خارجي."""
    with connection.begin():
        authorize_pharmacy_roles(connection, pharmacy_id, subject, CATALOG_ROLES)
        escaped = (
            query.strip()
            .replace("\\", "\\\\")
            .replace("%", "\\%")
            .replace("_", "\\_")
        )
        if not escaped:
            raise HTTPException(status_code=422, detail="Search query must not be blank")
        pattern = f"%{escaped}%"
        rows = connection.execute(
            select(global_products)
            .where(
                global_products.c.verification_status == "verified",
                or_(
                    global_products.c.name_en.ilike(pattern, escape="\\"),
                    global_products.c.name_ar.ilike(pattern, escape="\\"),
                    global_products.c.active_ingredient.ilike(pattern, escape="\\"),
                )
            )
            .order_by(global_products.c.name_en, global_products.c.id)
            .limit(limit)
            .offset(offset)
        )
        result = [dict(row._mapping) for row in rows]
    return result
