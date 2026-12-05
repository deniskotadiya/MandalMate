# MandalMate Neon PostgreSQL + Render Deployment Design

## Intent & Goal
Upgrade MandalMate's backend from a single-user local JSON/in-memory prototype to a persistent, multi-user REST API backed by **Neon PostgreSQL** and ready for free **Render** deployment, and prepare the Flutter app (`ApiClient` & `ApiEndpoints`) to use a live `https://` base URL instead of local LAN/localhost addresses.

## Constraints
- **Free tier only (no credit card):** Neon Free PostgreSQL (1 GB, auto-wakes) + Render Free Web Service (750 hrs/mo, sleeps after 15 mins idle, ~50s cold start).
- **Runtime:** Python 3 (`backend/server.py` + `backend/Procfile` `web: python3 server.py`). `server.py` already holds the complete business rules (`deductUpfrontInterest`, `paymentHistory`, `join_requests`, `settlement-preview`), while `server.js` is incomplete and Node.js is not installed locally.
- **Zero-breakage API contract:** All 30+ routes used by `lib/data/repositories/remote_mandal_repository.dart` must preserve exact request/response JSON shapes.
- **No secrets committed:** `DATABASE_URL` and `JWT_SECRET` live only in environment variables / gitignored `.env`.

## Approaches Considered
1. **Render (Python 3) + Neon PostgreSQL (Chosen):** Zero credit card, preserves `backend/server.py` business rules, 1 GB Postgres never expires, clean `render.yaml` / `Procfile` deployment.
2. **Vercel Serverless (Node.js) + Neon PostgreSQL:** Avoids 50s sleep, but requires rewriting `server.js` to catch up to `server.py` and converting Express routes to serverless handlers.
3. **Firebase Cloud Functions + Firestore:** Requires Blaze billing card and rewriting `RemoteMandalRepository`.

## Architecture & Changes
1. **Database Layer (`backend/db.py`):**
   - `PostgresStore` (when `DATABASE_URL` is set) using `psycopg2-binary` (`SimpleConnectionPool`) with auto-created tables on startup (`users`, `active_otps`, `mandals`, `members`, `cycles`, `loans`, `payments`, `join_requests`, `registered_phones`).
   - `JsonStore` fallback (when `DATABASE_URL` is unset) for offline unit testing and local fallback without requiring network access.
2. **Stateless Multi-User Auth & API (`backend/server.py`):**
   - Replace global `state["current_user"]` with stateless per-request HMAC-SHA256 JWT tokens (`Authorization: Bearer <token>`) signed with `JWT_SECRET`.
   - Hash passwords with `hashlib.pbkdf2_hmac` + random per-user salt (while verifying legacy plain passwords if migrating).
   - Add missing `POST /api/v1/mandals/:id/members` route used by `RemoteMandalRepository.addMember`.
   - Fix `reschedule` persistence so `save` is called on `PATCH`.
3. **Deployment Config (`backend/requirements.txt`, `render.yaml`, `.gitignore`):**
   - Add `psycopg2-binary` to `backend/requirements.txt`.
   - Add `.env` to `.gitignore`.
   - Add `render.yaml` Blueprint at repo root for 1-click Render deployment (rootDir `backend`, `pip install -r requirements.txt`, `python3 server.py`).
4. **Flutter Client Readiness (`lib/core/network/api_endpoints.dart`, `lib/core/network/api_client.dart`):**
   - Support `--dart-define=API_BASE_URL=...` (with clean placeholder/configurable `baseUrl` and removal of hardcoded developer LAN IPs from production candidate retries when a remote HTTPS URL is active).
   - Increase `ApiClient` `connectTimeout` from `15s` to `60s` and `receiveTimeout` from `20s` to `60s` so Render free-tier cold starts (~50s) succeed without timing out.
   - Update `backend/README.md` with exact Neon + Render + Flutter instructions.

## Non-Goals / Left to Deployment Step
- Live Render dashboard creation and pasting `DATABASE_URL` into Render (requires user's Neon/Render account or `DATABASE_URL` input).
- Real SMS gateway integration (keeps existing OTP flow / Firebase Auth path).
