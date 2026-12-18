"""Verify that the identity endpoint rejects untrusted Supabase-style tokens."""

from datetime import datetime, timedelta, timezone
from json import JSONDecodeError
from uuid import UUID

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec, rsa
from fastapi.testclient import TestClient
from jwt.exceptions import (
    PyJWKClientConnectionError,
    PyJWKClientError,
    PyJWKSetError,
)

from app import security
from app.main import app

PROJECT_URL = "https://example.supabase.co"
SUBJECT = "11111111-1111-4111-8111-111111111111"


@pytest.fixture
def token_factory(monkeypatch):
    private_key = ec.generate_private_key(ec.SECP256R1())
    public_key = jwt.PyJWK.from_json(
        jwt.algorithms.ECAlgorithm.to_jwk(private_key.public_key())
    )
    security._verification_config.cache_clear()
    monkeypatch.setenv("SUPABASE_URL", PROJECT_URL)
    monkeypatch.setenv("SUPABASE_JWT_AUDIENCE", "authenticated")

    class TestKeys:
        def __init__(self, *args, **kwargs):
            pass

        def get_signing_key_from_jwt(self, token):
            if jwt.get_unverified_header(token).get("kid") != "test-key":
                raise PyJWKClientError("Key not found")
            return public_key

    monkeypatch.setattr(security, "PyJWKClient", TestKeys)

    def make_token(overrides=None, signing_key=None, headers=None):
        claims = {
            "iss": f"{PROJECT_URL}/auth/v1",
            "aud": "authenticated",
            "sub": SUBJECT,
            "role": "authenticated",
            "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
        }
        if overrides:
            claims.update(overrides)
        return jwt.encode(
            claims,
            signing_key or private_key,
            algorithm="ES256",
            headers=headers or {"kid": "test-key"},
        )

    yield make_token
    security._verification_config.cache_clear()


def test_verified_identity_is_derived_from_signed_subject(token_factory):
    with TestClient(app) as client:
        response = client.get(
            "/v1/me", headers={"Authorization": f"Bearer {token_factory()}"}
        )
    assert response.status_code == 200
    assert UUID(response.json()["user_id"]) == UUID(SUBJECT)


@pytest.mark.parametrize(
    "overrides",
    [
        {"iss": "https://other.example/auth/v1"},
        {"aud": "other"},
        {"exp": datetime.now(timezone.utc) - timedelta(minutes=1)},
        {"sub": "not-a-uuid"},
        {"role": "service_role"},
        {"role": None},
    ],
)
def test_invalid_claims_are_rejected(token_factory, overrides):
    with TestClient(app) as client:
        response = client.get(
            "/v1/me",
            headers={"Authorization": f"Bearer {token_factory(overrides)}"},
        )
    assert response.status_code == 401


def test_invalid_signature_and_unknown_key_are_rejected(token_factory):
    wrong_key = ec.generate_private_key(ec.SECP256R1())
    tokens = [
        token_factory(signing_key=wrong_key),
        token_factory(headers={"kid": "unknown"}),
        "malformed",
        jwt.encode({"sub": SUBJECT}, key="", algorithm="none"),
        jwt.encode(
            {"sub": SUBJECT},
            key="x" * 32,
            algorithm="HS256",
            headers={"kid": "test-key"},
        ),
    ]
    with TestClient(app) as client:
        for token in tokens:
            response = client.get(
                "/v1/me", headers={"Authorization": f"Bearer {token}"}
            )
            assert response.status_code == 401


def test_missing_token_is_rejected():
    with TestClient(app) as client:
        response = client.get("/v1/me")
    assert response.status_code == 401
    assert response.headers["www-authenticate"] == "Bearer"


def test_rs256_tokens_are_verified(monkeypatch):
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    public_key = jwt.PyJWK.from_json(
        jwt.algorithms.RSAAlgorithm.to_jwk(private_key.public_key())
    )

    class TestKeys:
        def __init__(self, *args, **kwargs):
            pass

        def get_signing_key_from_jwt(self, token):
            return public_key

    monkeypatch.setenv("SUPABASE_URL", PROJECT_URL)
    monkeypatch.setenv("SUPABASE_JWT_AUDIENCE", "authenticated")
    monkeypatch.setattr(security, "PyJWKClient", TestKeys)
    security._verification_config.cache_clear()
    token = jwt.encode(
        {
            "iss": f"{PROJECT_URL}/auth/v1",
            "aud": "authenticated",
            "sub": SUBJECT,
            "role": "authenticated",
            "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
        },
        private_key,
        algorithm="RS256",
        headers={"kid": "test-key"},
    )
    try:
        with TestClient(app) as client:
            response = client.get(
                "/v1/me", headers={"Authorization": f"Bearer {token}"}
            )
        assert response.status_code == 200
    finally:
        security._verification_config.cache_clear()


@pytest.mark.parametrize(
    "url",
    ["", "http://example.supabase.co", "https://user@example.com", "https://x:bad"],
)
def test_invalid_authentication_configuration_is_unavailable(
    token_factory, monkeypatch, url
):
    monkeypatch.setenv("SUPABASE_URL", url)
    security._verification_config.cache_clear()
    with TestClient(app) as client:
        response = client.get(
            "/v1/me", headers={"Authorization": f"Bearer {token_factory()}"}
        )
    assert response.status_code == 503


@pytest.mark.parametrize(
    "provider_error",
    [
        PyJWKClientConnectionError("private connection details"),
        PyJWKSetError("private connection details"),
        JSONDecodeError("private connection details", "invalid", 0),
    ],
)
def test_provider_failure_is_not_reported_as_invalid_token(
    token_factory, monkeypatch, caplog, provider_error
):
    class UnavailableKeys:
        def __init__(self, *args, **kwargs):
            pass

        def get_signing_key_from_jwt(self, token):
            raise provider_error

    monkeypatch.setattr(security, "PyJWKClient", UnavailableKeys)
    security._verification_config.cache_clear()
    with TestClient(app) as client:
        response = client.get(
            "/v1/me", headers={"Authorization": f"Bearer {token_factory()}"}
        )
    assert response.status_code == 503
    assert "private connection details" not in response.text
    assert "private connection details" not in caplog.text
