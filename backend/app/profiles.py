"""إنشاء الملف الشخصي لصاحب الرمز المتحقق منه دون منح أي صلاحيات.

Provision and read the authenticated user's business profile.
"""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, ConfigDict, Field, field_validator
from sqlalchemy import String, Uuid, column, select, table
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.engine import Connection, Row

from app.database import get_connection
from app.security import authenticated_subject

router = APIRouter(prefix="/v1/me/profile", tags=["profile"])
profiles = table(
    "profiles",
    column("id", Uuid()),
    column("display_name", String(200)),
)


class ProfileCreate(BaseModel):
    """اقبل الاسم الاختياري فقط وارفض حقول الهوية والأدوار."""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    display_name: str | None = Field(default=None, min_length=1, max_length=200)

    @field_validator("display_name")
    @classmethod
    def reject_null_character(cls, value: str | None) -> str | None:
        """ارفض المحرف الذي لا يدعمه نص PostgreSQL قبل فتح المعاملة."""
        if value is not None and "\x00" in value:
            raise ValueError("Display name contains a null character")
        return value


class ProfileResponse(BaseModel):
    """اعرض بيانات الملف الشخصي المرتبط بصاحب الرمز فقط."""

    user_id: UUID
    display_name: str | None


def _find_profile(connection: Connection, subject: UUID) -> Row | None:
    """ابحث عن الملف باستخدام الهوية المتحققة لا مدخلات العميل."""
    return connection.execute(
        select(profiles.c.id.label("user_id"), profiles.c.display_name).where(
            profiles.c.id == subject
        )
    ).first()


@router.get("", response_model=ProfileResponse)
def get_my_profile(
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> ProfileResponse:
    """اعرض الملف الحالي أو أبلغ عن عدم إنشائه."""
    row = _find_profile(connection, subject)
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Not found")
    return ProfileResponse.model_validate(row._mapping)


@router.post("", response_model=ProfileResponse)
def provision_my_profile(
    payload: ProfileCreate,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> ProfileResponse:
    """أنشئ الملف مرة واحدة والتزم بالمعاملة قبل إرجاع النجاح."""
    with connection.begin():
        connection.execute(
            insert(profiles)
            .values(id=subject, display_name=payload.display_name)
            .on_conflict_do_nothing(index_elements=[profiles.c.id])
        )
        row = _find_profile(connection, subject)
        if row is None:
            raise RuntimeError("Profile disappeared during provisioning")
        result = ProfileResponse.model_validate(row._mapping)
    return result
