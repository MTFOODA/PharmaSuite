"""إدارة اتصال قاعدة البيانات دون كشف بيانات الاعتماد.

Manage database connections without exposing credentials.
"""

import logging
import os
from functools import lru_cache
from typing import Iterator

from fastapi import HTTPException, status
from sqlalchemy import URL, create_engine
from sqlalchemy.engine import Connection, Engine
from sqlalchemy.exc import SQLAlchemyError

logger = logging.getLogger(__name__)


@lru_cache
def get_engine() -> Engine:
    """أنشئ محرك قاعدة البيانات دون تحويل كلمة المرور إلى نص رابط مسجل."""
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
