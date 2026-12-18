"""Fail closed before tests can use an ambiguous PostgreSQL test target."""

import os

import pytest
from sqlalchemy.engine import make_url
from sqlalchemy.exc import ArgumentError


def pytest_sessionstart() -> None:
    """Reject libpq overrides that could redirect tests to application data."""
    configured_url = os.environ.get("GREENCARE_TEST_DATABASE_URL")
    if not configured_url:
        return
    try:
        url = make_url(configured_url)
    except (ArgumentError, ValueError):
        raise pytest.UsageError("Invalid isolated PostgreSQL test configuration") from None
    if (
        url.drivername != "postgresql+psycopg"
        or not url.host
        or not url.database
        or not url.database.startswith("greencare_test_")
        or set(url.query) - {"sslmode", "sslrootcert", "application_name"}
        or any(not isinstance(value, str) for value in url.query.values())
        or os.environ.get("PGHOSTADDR")
        or os.environ.get("PGSERVICE")
    ):
        raise pytest.UsageError("Invalid isolated PostgreSQL test configuration")
