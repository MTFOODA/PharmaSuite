"""التحقق من عضوية الصيدلية الفعالة قبل عرض بياناتها الأساسية.

Authorize read-only pharmacy access using the business database.
"""

from enum import Enum
from typing import Annotated, Callable
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel
from sqlalchemy import Boolean, String, Uuid, column, select, table
from sqlalchemy.engine import Connection

from app.database import get_connection
from app.security import authenticated_subject

router = APIRouter(prefix="/v1/pharmacies", tags=["pharmacies"])

pharmacies = table(
    "pharmacies",
    column("id", Uuid()),
    column("name_en", String()),
    column("name_ar", String()),
)
memberships = table(
    "pharmacy_memberships",
    column("pharmacy_id", Uuid()),
    column("profile_id", Uuid()),
    column("role", String()),
    column("is_active", Boolean()),
)


class StaffRole(str, Enum):
    """الأدوار المحفوظة في عضوية الصيدلية، لا في بيانات العميل."""

    OWNER = "owner"
    PHARMACIST = "pharmacist"
    CASHIER = "cashier"
    WAREHOUSE_EMPLOYEE = "warehouse_employee"
    DELIVERY_EMPLOYEE = "delivery_employee"


class PharmacyMembership(BaseModel):
    """البيانات الأساسية للصيدلية ودور العضو الحالي فقط."""

    pharmacy_id: UUID
    name_en: str
    name_ar: str | None
    role: StaffRole


def _active_memberships(subject: UUID):
    """اقصر الاستعلام على العضويات الفعالة لصاحب الرمز المتحقق منه."""
    return (
        select(
            pharmacies.c.id.label("pharmacy_id"),
            pharmacies.c.name_en,
            pharmacies.c.name_ar,
            memberships.c.role,
        )
        .select_from(
            pharmacies.join(
                memberships, memberships.c.pharmacy_id == pharmacies.c.id
            )
        )
        .where(
            memberships.c.profile_id == subject,
            memberships.c.is_active.is_(True),
        )
    )


@router.get("", response_model=list[PharmacyMembership])
def list_my_pharmacies(
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> list[PharmacyMembership]:
    """اعرض عضويات المستخدم الفعالة فقط دون قبول معرف مستخدم من الطلب."""
    rows = connection.execute(_active_memberships(subject).order_by(pharmacies.c.id))
    return [PharmacyMembership.model_validate(row._mapping) for row in rows]


def active_pharmacy_membership(
    pharmacy_id: UUID,
    subject: Annotated[UUID, Depends(authenticated_subject)],
    connection: Annotated[Connection, Depends(get_connection)],
) -> PharmacyMembership:
    """امنع كشف الصيدليات التي لا يملك المستخدم عضوية فعالة فيها."""
    row = connection.execute(
        _active_memberships(subject).where(pharmacies.c.id == pharmacy_id)
    ).first()
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Not found")
    return PharmacyMembership.model_validate(row._mapping)


def require_pharmacy_roles(
    *allowed_roles: StaffRole,
) -> Callable[..., PharmacyMembership]:
    """اشترط أحد الأدوار المحددة صراحة بعد التحقق من عضوية الصيدلية."""
    if not allowed_roles:
        raise ValueError("At least one pharmacy role is required")
    permitted = frozenset(allowed_roles)

    def authorize(
        membership: Annotated[PharmacyMembership, Depends(active_pharmacy_membership)],
    ) -> PharmacyMembership:
        """ارفض الأدوار غير المصرح بها حتى مع وجود عضوية فعالة."""
        if membership.role not in permitted:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN, detail="Insufficient permissions"
            )
        return membership

    return authorize


@router.get("/{pharmacy_id}", response_model=PharmacyMembership)
def get_my_pharmacy(
    membership: Annotated[PharmacyMembership, Depends(active_pharmacy_membership)],
) -> PharmacyMembership:
    """اعرض الصيدلية المطلوبة فقط إذا كانت عضوية المستخدم فيها فعالة."""
    return membership
