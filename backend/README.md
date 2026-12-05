# 🚀 MandalMate Backend REST API Server

This folder contains the REST API server for the **MandalMate** Gujarati Bachat Mandal Flutter app.

It automatically uses **Neon PostgreSQL** when `DATABASE_URL` is set (production/cloud), or falls back to local `db.json` for offline testing.

---

## 🌐 Free Cloud Deployment (Neon Database + Render Server)

You do **not** need to buy a domain name. Render automatically gives you a free `https://` URL (for example: `https://mandalmate-api.onrender.com`).

### Step 1: Create Your Free Neon Database
1. Sign up at [https://neon.tech](https://neon.tech) (no credit card required).
2. Create a project (e.g. `mandalmate`) and copy the **Connection string** (`DATABASE_URL`).

### Step 2: Push Code to GitHub
Push your updated repository to GitHub (`main` branch).

### Step 3: Deploy Backend on Render (Gets You Your Free Base URL)
1. Go to [https://render.com](https://render.com) and sign in with **GitHub**.
2. Click **New +** -> **Web Service** and select your **`MandalMate`** repository.
   *(Or click **New +** -> **Blueprint** to auto-load `render.yaml` from the repository root.)*
3. If configuring manually as a **Web Service**, enter:
   - **Name:** `mandalmate-api`
   - **Root Directory:** `backend`
   - **Runtime:** `Python 3`
   - **Build Command:** `pip install -r requirements.txt`
   - **Start Command:** `python3 server.py`
   - **Instance Type:** `Free`
4. Add **Environment Variables**:
   - `DATABASE_URL` = *(paste your Neon PostgreSQL connection string)*
   - `JWT_SECRET` = *(any long random secret string, or auto-generated via Blueprint)*
5. Click **Create Web Service** and wait ~2 minutes.
6. Copy your new live URL from the top of Render (e.g. `https://mandalmate-api.onrender.com`).
7. Test `https://mandalmate-api.onrender.com/health` in your browser — you should see `"status": "online"` and `"storage": "postgresql"`.

### Step 4: Connect Your Flutter App to the Live URL
Open `lib/core/network/api_endpoints.dart` and update `defaultBaseUrl` (or pass `--dart-define=API_BASE_URL=https://mandalmate-api.onrender.com/api/v1` when building):
```dart
static const String baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://mandalmate-api.onrender.com/api/v1',
);
```

> **Tip about Render Free Tier Sleep:** Render's free web service sleeps after 15 minutes of inactivity and takes ~50 seconds to wake up on the next request. `ApiClient` is already configured with a 60-second timeout for this, and you can optionally create a free HTTP monitor at [https://uptimerobot.com](https://uptimerobot.com) pinging your `/health` URL every 10–14 minutes.

---

## 💻 Local Development & Tests

Run the server locally (uses `backend/db.json`, or set `DATABASE_URL` in `backend/.env` to test against Neon):
```bash
cd backend
python3 server.py
```

Run the backend test suite:
```bash
PYTHONPATH=backend python3 -m unittest discover -s backend/tests -v
```
