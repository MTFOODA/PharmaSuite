"""تفويض عمليات الصيدلية داخل اتصال ومعاملة قاعدة البيانات نفسها.

Authorize tenant operations using current active memberships in PostgreSQL.
"""

from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy import Boolean, String, Uuid, column, select, table
from sqlalchemy.engine import Connection

memberships = table(
    "pharmacy_memberships",
    column("pharmacy_id", Uuid()),
    column("profile_id", Uuid()),
    column("role", String()),
    column("is_active", Boolean()),
)


def authorize_pharmacy_roles(
    connection: Connection,
    pharmacy_id: UUID,
    subject: UUID,
    allowed_roles: frozenset[str],
) -> str:
    """اقفل العضوية أثناء المعاملة لمنع سحب الصلاحية وسط العملية."""
    row = connection.execute(
        select(memberships.c.role)
        .where(
            memberships.c.pharmacy_id == pharmacy_id,
            memberships.c.profile_id == subject,
            memberships.c.is_active.is_(True),
        )
        .with_for_update(read=True)
    ).first()
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Not found")
    if row.role not in allowed_roles:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Insufficient permissions",
        )
    return row.role
