"""جلسات تجريبية خيالية محصورة ببيئة التطوير المحلية."""

import logging
import os
import time
from typing import Annotated, Literal
from uuid import UUID, NAMESPACE_URL, uuid5

import jwt
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel
from sqlalchemy import Boolean, String, Uuid, column, insert, select, table, text
from sqlalchemy.engine import Connection

from app.database import get_connection
from app.security import (
    DEV_ALGORITHM,
    DEV_AUDIENCE,
    DEV_ISSUER,
    DEV_KID,
    DEV_TOKEN_LIFETIME_SECONDS,
    _development_secret,
)

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/v1/dev", tags=["development only"])
DEV_PHARMACY_ID = uuid5(NAMESPACE_URL, "greencare.local.development.pharmacy")
DevRole = Literal[
    "customer",
    "owner",
    "pharmacist",
    "cashier",
    "warehouse_employee",
]
SESSION_ROLES: tuple[DevRole, ...] = (
    "customer",
    "owner",
    "pharmacist",
    "cashier",
    "warehouse_employee",
)
profiles = table(
    "profiles",
    column("id", Uuid()),
    column("display_name", String()),
)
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


class DevelopmentSession(BaseModel):
    """رمز مستخدم خيالي وعضويته التجريبية للصيدلية المحلية."""

    role: DevRole
    user_id: UUID
    pharmacy_id: UUID
    access_token: str
    token_type: Literal["Bearer"] = "Bearer"
    expires_in: int


def _enabled() -> bool:
    """لا تفعّل نقطة الجلسات إلا في بيئة التطوير وبإعداد صريح."""
    return (
        os.environ.get("APP_ENV") == "development"
        and os.environ.get("GREENCARE_DEV_SESSIONS_ENABLED") == "true"
    )


def _user_id(role: DevRole) -> UUID:
    """أنشئ UUID ثابتاً لكل مستخدم خيالي دون بيانات شخصية."""
    return uuid5(NAMESPACE_URL, f"greencare.local.development.user.{role}")


def _seed_development_identities(connection: Connection) -> None:
    """أضف هويات تجريبية مرة واحدة وارفض أي تعارض مع سجلات موجودة."""
    pharmacy = connection.execute(
        select(pharmacies).where(pharmacies.c.id == DEV_PHARMACY_ID)
    ).mappings().first()
    if pharmacy is None:
        connection.execute(
            insert(pharmacies).values(
                id=DEV_PHARMACY_ID,
                name_en="GreenCare Demo Pharmacy",
                name_ar="صيدلية جرين كير التجريبية",
            )
        )
    elif (
        pharmacy["name_en"] != "GreenCare Demo Pharmacy"
        or pharmacy["name_ar"] != "صيدلية جرين كير التجريبية"
    ):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Development identity conflicts with existing local data",
        )

    for role in SESSION_ROLES:
        user_id = _user_id(role)
        display_name = f"Fictional {role.replace('_', ' ').title()}"
        profile = connection.execute(
            select(profiles).where(profiles.c.id == user_id)
        ).mappings().first()
        if profile is None:
            connection.execute(
                insert(profiles).values(id=user_id, display_name=display_name)
            )
        elif profile["display_name"] != display_name:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Development identity conflicts with existing local data",
            )
        if role == "customer":
            continue

        membership = connection.execute(
            select(memberships).where(
                memberships.c.pharmacy_id == DEV_PHARMACY_ID,
                memberships.c.profile_id == user_id,
            )
        ).mappings().first()
        if membership is None:
            connection.execute(
                insert(memberships).values(
                    pharmacy_id=DEV_PHARMACY_ID,
                    profile_id=user_id,
                    role=role,
                    is_active=True,
                )
            )
        elif membership["role"] != role or not membership["is_active"]:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Development identity conflicts with existing local membership",
            )


def _token_for(role: DevRole, secret: str, now: int) -> DevelopmentSession:
    """وقّع رمزاً محلياً محدود العمر يحمل هوية المستخدم فقط."""
    user_id = _user_id(role)
    claims = {
        "sub": str(user_id),
        "iss": DEV_ISSUER,
        "aud": DEV_AUDIENCE,
        "iat": now,
        "exp": now + DEV_TOKEN_LIFETIME_SECONDS,
        "role": "authenticated",
        "dev": True,
    }
    token = jwt.encode(
        claims,
        secret,
        algorithm=DEV_ALGORITHM,
        headers={"kid": DEV_KID},
    )
    return DevelopmentSession(
        role=role,
        user_id=user_id,
        pharmacy_id=DEV_PHARMACY_ID,
        access_token=token,
        expires_in=DEV_TOKEN_LIFETIME_SECONDS,
    )


@router.post("/sessions", response_model=list[DevelopmentSession])
def issue_development_sessions(
    connection: Annotated[Connection, Depends(get_connection)],
) -> list[DevelopmentSession]:
    """أنشئ هويات خيالية وأصدر رموزاً لا تعمل خارج بيئة التطوير المحلية."""
    if not _enabled():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Not found")
    secret = _development_secret()
    now = int(time.time())
    with connection.begin():
        connection.execute(
            text("SELECT pg_advisory_xact_lock(hashtextextended(:lock_key, 0))"),
            {"lock_key": "greencare-local-development-session-seed"},
        )
        _seed_development_identities(connection)
        sessions = [_token_for(role, secret, now) for role in SESSION_ROLES]
    return sessions
