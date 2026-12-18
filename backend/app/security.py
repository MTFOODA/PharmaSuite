"""Verify Supabase access tokens using the configured project's public keys."""

import logging
import os
import secrets
from functools import lru_cache
from json import JSONDecodeError
from typing import Annotated
from urllib.parse import urlsplit
from uuid import UUID

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jwt import PyJWKClient
from jwt.exceptions import (
    InvalidTokenError,
    InvalidKeyError,
    PyJWKClientConnectionError,
    PyJWKClientError,
    PyJWKError,
    PyJWKSetError,
)

logger = logging.getLogger(__name__)
bearer = HTTPBearer(auto_error=False)
ALGORITHMS = ("ES256", "RS256")
DEV_ALGORITHM = "HS256"
DEV_KID = "greencare-local-dev-v1"
DEV_ISSUER = "greencare-local-dev"
DEV_AUDIENCE = "greencare-dev"
DEV_TOKEN_LIFETIME_SECONDS = 3600


def _unauthorized() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Invalid or missing access token",
        headers={"WWW-Authenticate": "Bearer"},
    )


def _unavailable() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        detail="Authentication service unavailable or misconfigured",
    )


def _development_secret() -> str:
    """اقبل مفتاح التطوير فقط عند تفعيل بيئة محلية صريحة."""
    if (
        os.environ.get("APP_ENV") != "development"
        or os.environ.get("GREENCARE_DEV_SESSIONS_ENABLED") != "true"
    ):
        raise _unauthorized()
    secret = os.environ.get("GREENCARE_DEV_SESSION_SECRET", "")
    if not secret:
        global _generated_development_secret
        if _generated_development_secret is None:
            _generated_development_secret = secrets.token_urlsafe(48)
        secret = _generated_development_secret
    if len(secret) < 32:
        logger.error("Development session secret is missing or too short")
        raise _unavailable()
    return secret


_generated_development_secret: str | None = None


def _development_subject(token: str, header: dict[str, object]) -> UUID:
    """تحقق من رمز محلي قصير الأجل دون تحويله إلى اعتماد إنتاجي."""
    if header.get("kid") != DEV_KID:
        raise _unauthorized()
    secret = _development_secret()
    claims = jwt.decode(
        token,
        secret,
        algorithms=[DEV_ALGORITHM],
        issuer=DEV_ISSUER,
        audience=DEV_AUDIENCE,
        options={"require": ["exp", "iat", "iss", "aud", "sub", "role", "dev"]},
    )
    if claims["role"] != "authenticated" or claims["dev"] is not True:
        raise _unauthorized()
    return UUID(claims["sub"])


@lru_cache(maxsize=1)
def _verification_config() -> tuple[str, str, PyJWKClient]:
    """Create a short-lived JWKS cache for one explicitly configured issuer."""
    url = os.environ.get("SUPABASE_URL", "").rstrip("/")
    parts = urlsplit(url)
    if (
        parts.scheme != "https"
        or not parts.hostname
        or parts.username is not None
        or parts.password is not None
        or parts.path
        or parts.query
        or parts.fragment
        or parts.port == 0
    ):
        raise ValueError("SUPABASE_URL must be an HTTPS project origin")
    audience = os.environ.get("SUPABASE_JWT_AUDIENCE", "authenticated")
    if not audience:
        raise ValueError("SUPABASE_JWT_AUDIENCE must not be empty")
    issuer = f"{url}/auth/v1"
    client = PyJWKClient(
        f"{issuer}/.well-known/jwks.json",
        cache_keys=False,
        lifespan=300,
        timeout=5,
    )
    return issuer, audience, client


def authenticated_subject(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
) -> UUID:
    """Return the verified user UUID; never trust an unverified token claim."""
    if credentials is None or len(credentials.credentials) > 16384:
        raise _unauthorized()
    token = credentials.credentials
    try:
        header = jwt.get_unverified_header(token)
        algorithm = header.get("alg")
        key_id = header.get("kid")
        if algorithm == DEV_ALGORITHM:
            return _development_subject(token, header)
        if (
            algorithm not in ALGORITHMS
            or not isinstance(key_id, str)
            or not 1 <= len(key_id) <= 128
        ):
            raise _unauthorized()
        try:
            issuer, audience, client = _verification_config()
        except ValueError as error:
            logger.error("Supabase authentication configuration is invalid")
            raise _unavailable() from error
        try:
            key = client.get_signing_key_from_jwt(token)
        except (
            PyJWKClientConnectionError,
            PyJWKSetError,
            PyJWKError,
            InvalidKeyError,
            JSONDecodeError,
        ) as error:
            logger.error("Supabase public-key discovery is unavailable")
            raise _unavailable() from error
        if key.algorithm_name != algorithm:
            raise _unauthorized()
        claims = jwt.decode(
            token,
            key.key,
            algorithms=list(ALGORITHMS),
            issuer=issuer,
            audience=audience,
            options={"require": ["exp", "iss", "aud", "sub", "role"]},
        )
        if claims["role"] != "authenticated":
            raise _unauthorized()
        return UUID(claims["sub"])
    except (InvalidTokenError, PyJWKClientError, ValueError, TypeError) as error:
        raise _unauthorized() from error
