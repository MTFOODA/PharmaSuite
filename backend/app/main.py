"""Expose liveness and database-readiness checks for the API foundation."""

import logging
from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, FastAPI, HTTPException, status
from pydantic import BaseModel
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from app.catalog import router as catalog_router
from app.database import get_engine
from app.dev_sessions import router as dev_sessions_router
from app.inventory import router as inventory_router
from app.pharmacies import router as pharmacies_router
from app.profiles import router as profiles_router
from app.purchases import router as purchases_router
from app.security import authenticated_subject
from app.shelves_alerts import router as shelves_alerts_router
from app.suppliers import router as suppliers_router
from app.transfers import router as transfers_router

logger = logging.getLogger(__name__)
app = FastAPI(title="GreenCare API", version="0.1.0")
app.include_router(pharmacies_router)
app.include_router(profiles_router)
app.include_router(catalog_router)
app.include_router(inventory_router)
app.include_router(shelves_alerts_router)
app.include_router(transfers_router)
app.include_router(suppliers_router)
app.include_router(purchases_router)
app.include_router(dev_sessions_router)


class HealthStatus(BaseModel):
    """Describe the result of a successful health check."""

    status: Literal["ok"] = "ok"


class IdentityResponse(BaseModel):
    """Expose only the verified authenticated subject."""

    user_id: UUID


@app.get("/health/live", response_model=HealthStatus)
def liveness() -> HealthStatus:
    """Report that the API process is responsive, independently of PostgreSQL."""
    return HealthStatus()


@app.get("/health/ready", response_model=HealthStatus)
def readiness() -> HealthStatus:
    """Check database connectivity without asserting that migrations exist."""
    try:
        with get_engine().connect() as connection:
            connection.execute(text("SELECT 1"))
    except (KeyError, ValueError, SQLAlchemyError) as error:
        logger.error("Database readiness failed: %s", type(error).__name__)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Database unavailable or misconfigured",
        ) from error
    return HealthStatus()


@app.get("/v1/me", response_model=IdentityResponse)
def current_identity(
    subject: Annotated[UUID, Depends(authenticated_subject)],
) -> IdentityResponse:
    """Return the identity derived from a verified access token."""
    return IdentityResponse(user_id=subject)
