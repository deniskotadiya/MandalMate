import time
import unittest

from auth_utils import create_jwt, hash_password, verify_jwt, verify_password


class TestAuthUtils(unittest.TestCase):
    def test_password_hash_and_verify(self):
        hashed = hash_password("Secret123!")
        self.assertNotEqual(hashed, "Secret123!")
        self.assertTrue(hashed.startswith("pbkdf2$"))
        self.assertTrue(verify_password("Secret123!", hashed))
        self.assertFalse(verify_password("WrongPass", hashed))
        self.assertFalse(verify_password("", hashed))

    def test_legacy_plaintext_password_compatibility(self):
        self.assertTrue(verify_password("RaviTest123", "RaviTest123"))
        self.assertFalse(verify_password("WrongPass", "RaviTest123"))

    def test_jwt_roundtrip_and_tamper(self):
        token = create_jwt("user-42", "my-secret")
        self.assertEqual(verify_jwt(token, "my-secret"), "user-42")
        self.assertIsNone(verify_jwt(token + "x", "my-secret"))
        self.assertIsNone(verify_jwt(token, "wrong-secret"))
        self.assertIsNone(verify_jwt("not-a-jwt", "my-secret"))

    def test_jwt_expiration(self):
        expired = create_jwt("user-42", "my-secret", ttl_seconds=-5)
        self.assertIsNone(verify_jwt(expired, "my-secret"))

    def test_non_ascii_and_bool_exp_do_not_crash(self):
        # Non-ASCII token and password must return None / False instead of raising
        self.assertIsNone(verify_jwt("tökén.pàyload.sîg", "my-secret"))
        self.assertFalse(verify_password("pässwörd", "RaviTest123"))

        # JWT without numeric exp (or boolean exp) must be rejected
        import base64, hashlib, hmac, json
        h = base64.urlsafe_b64encode(b'{"alg":"HS256","typ":"JWT"}').rstrip(b"=").decode()
        p = base64.urlsafe_b64encode(b'{"sub":"u1","exp":true}').rstrip(b"=").decode()
        sig = base64.urlsafe_b64encode(
            hmac.new(b"my-secret", f"{h}.{p}".encode(), hashlib.sha256).digest()
        ).rstrip(b"=").decode()
        self.assertIsNone(verify_jwt(f"{h}.{p}.{sig}", "my-secret"))


if __name__ == "__main__":
    unittest.main()
