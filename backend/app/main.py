"""Expose liveness and database-readiness checks for the API foundation."""

import logging
import os
from functools import lru_cache
from typing import Literal

from fastapi import FastAPI, HTTPException, status
from pydantic import BaseModel
from sqlalchemy import URL, create_engine, text
from sqlalchemy.engine import Engine
from sqlalchemy.exc import SQLAlchemyError

logger = logging.getLogger(__name__)
app = FastAPI(title="GreenCare API", version="0.1.0")


class HealthStatus(BaseModel):
    """Describe the result of a successful health check."""

    status: Literal["ok"] = "ok"


@lru_cache
def get_engine() -> Engine:
    """Create the database engine without exposing credentials in a URL string."""
    port = int(os.environ.get("POSTGRES_PORT", "5432"))
    if not 1 <= port <= 65535:
        raise ValueError("Invalid PostgreSQL port")
    url = URL.create(
        "postgresql+psycopg",
        username=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        host=os.environ.get("POSTGRES_HOST", "localhost"),
        port=port,
        database=os.environ["POSTGRES_DB"],
    )
    return create_engine(url, pool_pre_ping=True, connect_args={"connect_timeout": 3})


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
