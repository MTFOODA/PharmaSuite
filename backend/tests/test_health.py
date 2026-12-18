"""Test health responses without requiring a production database."""

import os
from pathlib import Path
import subprocess
import sys

import pytest
from fastapi.testclient import TestClient
from sqlalchemy.engine import make_url
from sqlalchemy.exc import SQLAlchemyError

from app import main


def test_liveness_does_not_require_database_configuration(monkeypatch):
    monkeypatch.delenv("POSTGRES_USER", raising=False)
    with TestClient(main.app) as client:
        response = client.get("/health/live")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_readiness_reports_missing_configuration(monkeypatch):
    main.get_engine.cache_clear()
    monkeypatch.delenv("POSTGRES_USER", raising=False)
    monkeypatch.delenv("GREENCARE_DATABASE_URL", raising=False)
    with TestClient(main.app) as client:
        response = client.get("/health/ready")
    assert response.status_code == 503
    assert response.json() == {"detail": "Database unavailable or misconfigured"}


def test_readiness_does_not_expose_database_errors(monkeypatch, caplog):
    def fail():
        raise SQLAlchemyError("sensitive connection details")

    monkeypatch.setattr(main, "get_engine", fail)
    with TestClient(main.app) as client:
        response = client.get("/health/ready")
    assert response.status_code == 503
    assert "sensitive connection details" not in response.text
    assert "sensitive connection details" not in caplog.text


def test_database_password_with_url_characters_is_preserved(monkeypatch):
    monkeypatch.delenv("GREENCARE_DATABASE_URL", raising=False)
    monkeypatch.setenv("POSTGRES_USER", "example")
    monkeypatch.setenv("POSTGRES_PASSWORD", "test@password:/#")
    monkeypatch.setenv("POSTGRES_DB", "pharmacy_suite_test_db")
    monkeypatch.setenv("POSTGRES_PORT", "5432")
    main.get_engine.cache_clear()
    try:
        engine = main.get_engine()
        rendered_url = engine.url.render_as_string(hide_password=False)
        assert make_url(rendered_url).password == "test@password:/#"
    finally:
        main.get_engine.cache_clear()


def test_hosted_database_url_requires_verified_tls_and_takes_precedence(monkeypatch):
    monkeypatch.setenv(
        "GREENCARE_DATABASE_URL",
        "postgresql://test:encoded%40password@db.example.test:5432/postgres",
    )
    monkeypatch.setenv("POSTGRES_DB", "ignored")
    main.get_engine.cache_clear()
    try:
        engine = main.get_engine()
        assert engine.url.drivername == "postgresql+psycopg"
        assert engine.url.password == "encoded@password"
        assert engine.url.database == "postgres"
        assert engine.url.query["sslmode"] == "verify-full"
        assert engine.pool.size() == 5
    finally:
        main.get_engine.cache_clear()


@pytest.mark.parametrize(
    "url",
    [
        "not-a-url-with-sensitive-value",
        "sqlite:///local.db",
        "postgresql://test:secret@db.example.test:6543/postgres",
        "postgresql://test:secret@db.example.test/postgres?sslmode=require",
        "postgresql://test:secret@db.example.test/postgres?sslmode=disable",
        "postgresql://test:secret@db.example.test/postgres?host=other.example.test",
        "postgresql://test:secret@db.example.test/postgres?sslmode=verify-full&sslmode=disable",
    ],
)
def test_invalid_hosted_database_configuration_fails_closed(monkeypatch, caplog, url):
    monkeypatch.setenv("GREENCARE_DATABASE_URL", url)
    main.get_engine.cache_clear()
    try:
        with TestClient(main.app) as client:
            response = client.get("/health/ready")
        assert response.status_code == 503
        assert response.json() == {"detail": "Database unavailable or misconfigured"}
        assert url not in response.text
        assert url not in caplog.text
    finally:
        main.get_engine.cache_clear()


@pytest.mark.parametrize(
    ("query", "variable"),
    [
        ("dbname=application_data", None),
        ("host=other.example.test", None),
        ("service=production", None),
        ("", "PGHOSTADDR"),
        ("", "PGSERVICE"),
    ],
)
def test_test_runner_rejects_database_target_overrides(query, variable):
    env = os.environ.copy()
    env.pop("PGHOSTADDR", None)
    env.pop("PGSERVICE", None)
    env["GREENCARE_TEST_DATABASE_URL"] = (
        "postgresql+psycopg://user:synthetic-secret@127.0.0.1/greencare_test_safe"
        + ("?" + query if query else "")
    )
    if variable:
        env[variable] = "synthetic-override"
    result = subprocess.run(
        [sys.executable, "-m", "pytest", str(Path(__file__)), "--collect-only", "-q"],
        env=env,
        capture_output=True,
        text=True,
        check=False,
    )
    assert result.returncode != 0
    assert "Invalid isolated PostgreSQL test configuration" in result.stderr
    assert "synthetic-secret" not in result.stderr
