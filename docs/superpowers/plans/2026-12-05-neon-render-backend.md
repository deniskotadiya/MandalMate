# Neon PostgreSQL + Render Backend Deployment Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Upgrade `backend/` to a multi-user Neon PostgreSQL REST API deployable to Render for free, and update the Flutter network config for a live HTTPS `baseUrl` with cold-start-safe timeouts.

**Architecture:** Extract persistence from `backend/server.py` into `backend/db.py` supporting both `PostgresStore` (Neon via `DATABASE_URL` + `psycopg2-binary`) and `JsonStore` (local fallback/tests). Replace the shared `current_user` global in `server.py` with per-request HMAC-SHA256 JWT tokens and PBKDF2 password hashing, add `render.yaml` for deployment, and update `lib/core/network/api_client.dart` & `api_endpoints.dart` for remote HTTPS URLs.

**Tech Stack:** Python 3.9+, `psycopg2-binary`, stdlib `http.server` / `hmac` / `hashlib`, Render Web Service, Neon PostgreSQL, Flutter (`Dio`).

**Spec:** `docs/superpowers/specs/2026-12-05-neon-render-backend-design.md`

## Global Constraints
- Free tier only (no credit card): Neon PostgreSQL + Render Free Web Service.
- Preserve all 30+ API route paths and JSON response shapes consumed by `lib/data/repositories/remote_mandal_repository.dart`.
- No secrets (`DATABASE_URL`, `JWT_SECRET`, `.env`) committed to git.
- Python 3 standard library + `psycopg2-binary` in `backend/requirements.txt` (Render `web: python3 server.py`).

## Review Focus
- Concurrent multi-user requests: User A and User B calling `/api/v1/mandals` or `/api/v1/users/me` with different Bearer JWTs must never see each other's data.
- Missing/invalid/expired JWT on protected routes (`/api/v1/mandals`, `/api/v1/users/me/update-profile`, etc.) must return `401` (or empty list where Flutter expects it, matching existing behavior) without crashing.
- Render cold start (~50s): Flutter `ApiClient` must not abort at 15s nor fall back to unreachable `192.168.x.x` LAN IPs when `baseUrl` is HTTPS.
- `PATCH /api/v1/mandals/:id/cycles/:cycleId/reschedule` and `POST /api/v1/mandals/:id/members` must persist to the store.
- Neon SSL connection (`sslmode=require`) and automatic schema initialization on an empty database must succeed idempotently on repeated restarts.

---

### Task 1: Auth Security Utilities (`backend/auth_utils.py`)

**Files:**
- Create: `backend/auth_utils.py`
- Test: `backend/tests/test_auth_utils.py`

**Interfaces:**
- Produces: `hash_password(password: str) -> str`, `verify_password(password: str, stored: str) -> bool`, `create_jwt(user_id: str, secret: str, ttl_seconds: int = 2592000) -> str`, `verify_jwt(token: str, secret: str) -> Optional[str]`

- [ ] **Step 1: Write the failing test**

```python
import unittest
from auth_utils import hash_password, verify_password, create_jwt, verify_jwt

class TestAuthUtils(unittest.TestCase):
    def test_password_hash_and_verify(self):
        hashed = hash_password("Secret123!")
        self.assertNotEqual(hashed, "Secret123!")
        self.assertTrue(verify_password("Secret123!", hashed))
        self.assertFalse(verify_password("WrongPass", hashed))

    def test_jwt_roundtrip_and_tamper(self):
        token = create_jwt("user-42", "my-secret")
        self.assertEqual(verify_jwt(token, "my-secret"), "user-42")
        self.assertIsNone(verify_jwt(token + "x", "my-secret"))
        self.assertIsNone(verify_jwt(token, "wrong-secret"))
```

- [ ] **Step 2: Run test to verify it fails**

Run: `PYTHONPATH=backend python3 -m unittest backend/tests/test_auth_utils.py -v`
Expected: FAIL with `ModuleNotFoundError: No module named 'auth_utils'`

- [ ] **Step 3: Implement `backend/auth_utils.py`**

Use stdlib `hashlib.pbkdf2_hmac("sha256", ...)` with 16-byte random salt (`pbkdf2$salt$hash`) and stdlib `hmac` + `base64.urlsafe_b64encode` HS256 JWT (`header.payload.signature` with `sub` and `exp`). Include `verify_jwt` support for legacy `jwt_<uid>` / `token_<digits>` only when explicitly passed or keep strict HS256 JWT verification.

- [ ] **Step 4: Run test to verify it passes**

Run: `PYTHONPATH=backend python3 -m unittest backend/tests/test_auth_utils.py -v`
Expected: PASS (2 tests)

- [ ] **Step 5: Commit**

```bash
git add backend/auth_utils.py backend/tests/test_auth_utils.py
git commit -m "feat(backend): add PBKDF2 password hashing and HS256 JWT helpers"
```

---

### Task 2: Database Layer (`backend/db.py`) for Neon PostgreSQL + Local JSON Fallback

**Files:**
- Create: `backend/db.py`
- Modify: `backend/requirements.txt`
- Test: `backend/tests/test_db.py`

**Interfaces:**
- Produces: `MandalStore` protocol/base + `JsonStore(db_file: str)` + `PostgresStore(database_url: str)` + `create_store(database_url: Optional[str], db_file: str)`
- Methods: `init_schema()`, `get_user_by_email(email)`, `get_user_by_id(user_id)`, `upsert_user(user)`, `delete_user(user_id)`, `is_phone_registered(phone)`, `register_phone(phone)`, `save_otp(digits, otp, created_at)`, `pop_otp(digits)`, `create_mandal(mandal, members, loans, cycle)`, `list_user_mandals(user_id)`, `get_mandal(mandal_id)`, `get_mandal_by_code(code)`, `update_mandal(mandal)`, `list_members(mandal_id)`, `add_member(member)`, `update_member(member)`, `get_current_cycle(mandal_id)`, `save_cycle(cycle)`, `list_payments(cycle_id)`, `list_member_payments(mandal_id, member_id)`, `add_payment(payment)`, `list_loans(mandal_id)`, `get_loan(mandal_id, loan_id)`, `add_loan(loan)`, `update_loan(loan)`, `list_join_requests_by_mandal(mandal_id)`, `list_join_requests_by_user(user_id)`, `get_join_request(request_id)`, `upsert_join_request(req)`

- [ ] **Step 1: Write the failing test**

Write `backend/tests/test_db.py` testing `JsonStore` CRUD for users, mandals, members, cycles, loans, payments, and join requests (using a `tempfile.TemporaryDirectory`), plus a schema SQL sanity test verifying `PostgresStore.SCHEMA_SQL` contains all 9 tables (`users`, `active_otps`, `registered_phones`, `mandals`, `members`, `cycles`, `loans`, `payments`, `join_requests`) and parameterized queries.

- [ ] **Step 2: Run test to verify it fails**

Run: `PYTHONPATH=backend python3 -m unittest backend/tests/test_db.py -v`
Expected: FAIL with `ModuleNotFoundError: No module named 'db'`

- [ ] **Step 3: Implement `backend/db.py` and update `backend/requirements.txt`**

Add `psycopg2-binary>=2.9.9` to `backend/requirements.txt`. Implement `JsonStore` (thread-safe with `threading.Lock`) and `PostgresStore` (using `psycopg2.pool.ThreadedConnectionPool` with `sslmode=require` handling for Neon and JSONB/normalized columns matching all Flutter JSON keys).

- [ ] **Step 4: Run test to verify it passes**

Run: `PYTHONPATH=backend python3 -m unittest backend/tests/test_db.py -v`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add backend/db.py backend/requirements.txt backend/tests/test_db.py
git commit -m "feat(backend): add Neon PostgreSQL and local JSON storage layer"
```

---

### Task 3: Stateless Multi-User API Refactor (`backend/server.py`)

**Files:**
- Modify: `backend/server.py`
- Test: `backend/tests/test_server_api.py`

**Interfaces:**
- Consumes: `backend/auth_utils.py`, `backend/db.py`
- Produces: Multi-user `MandalApiHandler` + `create_app_server(port, store, jwt_secret)`

- [ ] **Step 1: Write the failing test**

Write `backend/tests/test_server_api.py` starting an ephemeral `ThreadingHTTPServer(("127.0.0.1", 0), ...)` against `JsonStore` in a temp dir, testing:
1. Two users (`alice@example.com`, `bob@example.com`) sign up concurrently; `GET /api/v1/users/me` returns each user's own profile when sending their respective `Authorization: Bearer <jwt>` token.
2. Alice creates a mandal (`POST /api/v1/mandals`), Bob cannot see it in `GET /api/v1/mandals` until Bob requests to join (`POST /api/v1/mandals/join-by-code`) and Alice approves (`POST /api/v1/mandals/:id/join-requests/:reqId/respond`).
3. Admin adds member (`POST /api/v1/mandals/:id/members`), disburses loan with `deductUpfrontInterest=True`, records payment, reschedules cycle (`PATCH .../reschedule`), fetches `my-dues` and `settlement-preview`, and verifies persistence across a simulated server restart (new `JsonStore` instance on same file).
4. Missing/invalid Bearer token on `/api/v1/mandals` or `/api/v1/users/me` behaves safely without leaking another user's session.

- [ ] **Step 2: Run test to verify it fails**

Run: `PYTHONPATH=backend python3 -m unittest backend/tests/test_server_api.py -v`
Expected: FAIL because `create_app_server` / multi-user isolation is not yet implemented.

- [ ] **Step 3: Refactor `backend/server.py` to use `db.py` and `auth_utils.py`**

Remove global `state["current_user"]`. Authenticate per request via `Authorization: Bearer <token>` using `verify_jwt(token, JWT_SECRET)` + `store.get_user_by_id(uid)`. Wire all 30+ GET/POST/PATCH/DELETE routes to `store`, add `POST /api/v1/mandals/:id/members`, and save cycle updates on `PATCH .../reschedule`. Read `DATABASE_URL` and `JWT_SECRET` from `os.environ` (loading `.env` if present without third-party `python-dotenv`).

- [ ] **Step 4: Run test to verify it passes**

Run: `PYTHONPATH=backend python3 -m unittest discover -s backend/tests -v`
Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add backend/server.py backend/tests/test_server_api.py
git commit -m "feat(backend): refactor server.py for Neon DB and stateless JWT multi-user auth"
```

---

### Task 4: Deployment Files & `.gitignore` Safety

**Files:**
- Create: `render.yaml`
- Modify: `.gitignore`
- Modify: `backend/README.md`

- [ ] **Step 1: Add `.env` and test cache patterns to `.gitignore`**

Ensure `.env`, `backend/.env`, `backend/__pycache__/`, and `backend/*.pyc` are ignored so credentials are never committed.

- [ ] **Step 2: Create `render.yaml` at repo root**

Configure a free Render Python web service pointing to `rootDir: backend`, `buildCommand: pip install -r requirements.txt`, `startCommand: python3 server.py`, `healthCheckPath: /health`, and env vars `DATABASE_URL` (`sync: false`) and `JWT_SECRET` (`generateValue: true`).

- [ ] **Step 3: Update `backend/README.md`**

Document Neon `DATABASE_URL` setup, Render deployment steps, and `API_BASE_URL` Flutter build/config instructions.

- [ ] **Step 4: Verify git status & syntax**

Run: `python3 -m py_compile backend/server.py backend/db.py backend/auth_utils.py`
Expected: Exits 0 with no errors.

- [ ] **Step 5: Commit**

```bash
git add .gitignore render.yaml backend/README.md
git commit -m "chore(deploy): add Render blueprint, ignore .env, update backend deployment docs"
```

---

### Task 5: Flutter Network Config for Live HTTPS URL & Cold-Start Timeouts

**Files:**
- Modify: `lib/core/network/api_endpoints.dart:1-16`
- Modify: `lib/core/network/api_client.dart:7-95`

- [ ] **Step 1: Update `lib/core/network/api_endpoints.dart`**

Support `--dart-define=API_BASE_URL=...` via `String.fromEnvironment('API_BASE_URL', defaultValue: ...)` and clear documentation for setting the deployed `https://<your-service>.onrender.com/api/v1` URL. Only include local `candidateBaseUrls` fallback when running against local `http://` URLs so production HTTPS builds never hang retrying developer LAN IPs (`192.168.1.4`).

- [ ] **Step 2: Update `lib/core/network/api_client.dart`**

Increase `connectTimeout` and `receiveTimeout` from `15s`/`20s` to `const Duration(seconds: 60)` so Render's free-tier cold-start wake-up (~50s) succeeds smoothly, and gate candidate LAN retry on `!currentBase.startsWith('https://')`.

- [ ] **Step 3: Verify backend tests and inspect Flutter diff**

Run: `PYTHONPATH=backend python3 -m unittest discover -s backend/tests -v`
Expected: All backend tests PASS, and `git diff lib/core/network/` cleanly shows only the URL and timeout updates.

- [ ] **Step 4: Commit**

```bash
git add lib/core/network/api_endpoints.dart lib/core/network/api_client.dart
git commit -m "feat(network): support live HTTPS baseUrl and 60s Render cold-start timeout"
```
