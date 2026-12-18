"""Test health responses without requiring a production database."""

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
