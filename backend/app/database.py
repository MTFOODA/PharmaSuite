"""إدارة اتصال قاعدة البيانات دون كشف بيانات الاعتماد.

Manage database connections without exposing credentials.
"""

import logging
import os
from functools import lru_cache
from typing import Iterator

from fastapi import HTTPException, status
from sqlalchemy import URL, create_engine
from sqlalchemy.engine import Connection, Engine, make_url
from sqlalchemy.exc import ArgumentError, SQLAlchemyError

logger = logging.getLogger(__name__)


def _database_url() -> URL:
    """Select one database and require authenticated TLS for configured URLs."""
    configured_url = os.environ.get("GREENCARE_DATABASE_URL")
    if configured_url:
        try:
            url = make_url(configured_url)
        except (ArgumentError, ValueError):
            raise ValueError("Invalid database connection URL") from None
        if (
            url.drivername not in ("postgres", "postgresql", "postgresql+psycopg")
            or not url.host
            or not url.username
            or not url.database
            or url.port == 6543
            or set(url.query) - {"sslmode", "sslrootcert", "application_name"}
            or url.query.get("sslmode", "verify-full") != "verify-full"
        ):
            raise ValueError("Invalid or unsupported database connection configuration")
        return url.set(drivername="postgresql+psycopg").update_query_dict(
            {"sslmode": "verify-full"}
        )

    port = int(os.environ.get("POSTGRES_PORT", "5432"))
    if not 1 <= port <= 65535:
        raise ValueError("Invalid PostgreSQL port")
    return URL.create(
        "postgresql+psycopg",
        username=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        host=os.environ.get("POSTGRES_HOST", "localhost"),
        port=port,
        database=os.environ["POSTGRES_DB"],
    )


@lru_cache
def get_engine() -> Engine:
    """Create one bounded connection pool without logging database credentials."""
    return create_engine(
        _database_url(),
        pool_pre_ping=True,
        pool_size=5,
        max_overflow=0,
        connect_args={"connect_timeout": 3},
    )


def get_connection() -> Iterator[Connection]:
    """افتح اتصالاً لكل طلب وأبلغ عن تعذر قاعدة البيانات دون كشف تفاصيلها."""
    try:
        with get_engine().connect() as connection:
            yield connection
    except (KeyError, ValueError, SQLAlchemyError) as error:
        logger.error("Database request failed: %s", type(error).__name__)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Database unavailable or misconfigured",
        ) from error
