"""Authentication helpers: PBKDF2 password hashing and HS256 JWT tokens."""

import base64
import hashlib
import hmac
import json
import os
import time
from typing import Optional

_PBKDF2_ITERATIONS = 100_000


def hash_password(password: str) -> str:
    """Hash a plaintext password using PBKDF2-HMAC-SHA256 with a random salt."""
    salt = os.urandom(16).hex()
    dk = hashlib.pbkdf2_hmac(
        "sha256", password.encode("utf-8"), bytes.fromhex(salt), _PBKDF2_ITERATIONS
    )
    return f"pbkdf2${salt}${dk.hex()}"


def verify_password(password: str, stored: str) -> bool:
    """Verify a plaintext password against a PBKDF2 hash or legacy plaintext."""
    if not password or not stored:
        return False
    if stored.startswith("pbkdf2$"):
        parts = stored.split("$")
        if len(parts) != 3:
            return False
        _, salt_hex, expected_hex = parts
        try:
            dk = hashlib.pbkdf2_hmac(
                "sha256",
                password.encode("utf-8"),
                bytes.fromhex(salt_hex),
                _PBKDF2_ITERATIONS,
            )
        except ValueError:
            return False
        return hmac.compare_digest(dk.hex().encode("ascii"), expected_hex.encode("ascii"))
    return hmac.compare_digest(password.encode("utf-8"), stored.encode("utf-8"))


def _b64url_encode(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode("ascii")


def _b64url_decode(data: str) -> bytes:
    padding = "=" * (-len(data) % 4)
    return base64.urlsafe_b64decode(data + padding)


def create_jwt(user_id: str, secret: str, ttl_seconds: int = 2_592_000) -> str:
    """Create a compact HS256 JWT carrying subject `sub` and expiration `exp`."""
    header = _b64url_encode(
        json.dumps({"alg": "HS256", "typ": "JWT"}, separators=(",", ":")).encode("utf-8")
    )
    now = int(time.time())
    payload = _b64url_encode(
        json.dumps(
            {"sub": user_id, "iat": now, "exp": now + ttl_seconds},
            separators=(",", ":"),
        ).encode("utf-8")
    )
    signing_input = f"{header}.{payload}".encode("ascii")
    sig = _b64url_encode(
        hmac.new(secret.encode("utf-8"), signing_input, hashlib.sha256).digest()
    )
    return f"{header}.{payload}.{sig}"


def verify_jwt(token: str, secret: str) -> Optional[str]:
    """Verify an HS256 JWT and return `sub` (user_id) if valid and unexpired."""
    if not token or not secret:
        return None
    parts = token.split(".")
    if len(parts) != 3:
        return None
    header_b64, payload_b64, sig_b64 = parts
    try:
        signing_input = f"{header_b64}.{payload_b64}".encode("ascii")
        expected_sig = _b64url_encode(
            hmac.new(secret.encode("utf-8"), signing_input, hashlib.sha256).digest()
        )
        if not hmac.compare_digest(sig_b64.encode("ascii"), expected_sig.encode("ascii")):
            return None
        payload = json.loads(_b64url_decode(payload_b64).decode("utf-8"))
    except Exception:
        return None
    exp = payload.get("exp")
    if isinstance(exp, bool) or not isinstance(exp, (int, float)):
        return None
    if time.time() > exp:
        return None
    sub = payload.get("sub")
    return str(sub) if sub else None
