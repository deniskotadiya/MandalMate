# 🚀 MandalMate Backend REST API Server

This folder contains the complete, ready-to-run REST API server for the **MandalMate** Gujarati Bachat Mandal Flutter app.

---

## 💡 What is an API? (For Beginners)

Think of the Flutter App as a **customer sitting at a restaurant table**, and the Database as the **kitchen where the food (data) is stored**. 

The **API (Application Programming Interface)** is the **waiter**:
1. When you create a Mandal or record a cash payment on your phone, the Flutter app sends an order (HTTP Request) to the API.
2. The API checks the business rules (e.g., *1.5% interest rate only on remaining principal*, *₹1,000 per name*, *strictly offline cash*).
3. The API saves the data and brings back a confirmation response (JSON) to the app.

---

## ⚡ Option 1: Instant Python Server (NO Installation Required!)

Every Mac, Linux, and Windows PC has Python 3 installed. This server uses Python's standard library, so **you do not need to install anything!**

### How to Run:
1. Open your Terminal.
2. Navigate to this `backend` folder:
   ```bash
   cd /Users/squareinfosoft/StudioProjects/MandalMate_Starter/mandal-mate/backend
   ```
3. Start the server:
   ```bash
   python3 server.py
   ```
4. You will see:
   ```
   ======================================================================
    🚀 MANDALMATE REST API SERVER STARTED
   ======================================================================
    • Local URL:        http://localhost:3000/api/v1
    • Android Emulator: http://10.0.2.2:3000/api/v1
    • Health Check:     http://localhost:3000/health
    • Rule 1:           ₹1,000 / unit contribution
    • Rule 2:           1.5% interest on remaining loan principal
    • Rule 3:           CASH-ONLY offline group collections
    • Rule 4:           Final pool settlement divided per share unit
   ======================================================================
   ```
5. Open your web browser and visit `http://localhost:3000/health` to confirm it is live!

---

## 📦 Option 2: Node.js & Express Server

If you prefer Node.js or want to deploy to cloud providers (Render, Railway, Heroku):

1. Install dependencies:
   ```bash
   cd backend
   npm install
   ```
2. Start the server:
   ```bash
   npm start
   ```

---

## 📱 How to Connect Flutter App to this API

Your Flutter app is already 100% coded to talk to these exact API endpoints!

### Step 1: Open `lib/data/repositories/repository_provider.dart`
Change line 8 from `false` to `true`:
```dart
// Switch to true when your backend server is up and running!
const bool kUseRemoteApi = true;
```

### Step 2: Set the Base URL in `lib/core/network/api_endpoints.dart`
- **If testing on Android Emulator**:
  ```dart
  static const String baseUrl = 'http://10.0.2.2:3000/api/v1';
  ```
  *(Android Emulator uses `10.0.2.2` to refer to your computer's `localhost`)*
- **If testing on iOS Simulator / macOS / Web**:
  ```dart
  static const String baseUrl = 'http://localhost:3000/api/v1';
  ```
- **If testing on a physical Android phone or iPhone connected to same Wi-Fi**:
  Find your Mac's local IP address (e.g. `192.168.1.15`) in *System Settings -> Wi-Fi -> Details*, then write:
  ```dart
  static const String baseUrl = 'http://192.168.1.15:3000/api/v1';
  ```

---

## 🌐 Free Cloud Deployment (So Friends Can Access from Anywhere)

You can host this backend online completely for free:

### Deploy to Render.com (Recommended - 5 Minutes)
1. Push this project to GitHub.
2. Go to [https://render.com](https://render.com) and sign in with GitHub.
3. Click **New +** -> **Web Service**.
4. Select your repository.
5. In settings:
   - **Root Directory**: `backend`
   - **Environment**: `Node` (or `Python 3`)
   - **Build Command**: `npm install` (or leave empty for Python)
   - **Start Command**: `npm start` (or `python3 server.py`)
6. Click **Create Web Service**.
7. Render will give you a public URL (e.g., `https://mandalmate-api.onrender.com`).
8. Paste that URL into `lib/core/network/api_endpoints.dart`:
   ```dart
   static const String baseUrl = 'https://mandalmate-api.onrender.com/api/v1';
   ```
Now your friends can install the app anywhere in the world and access the live backend!

---

## 📋 API Endpoints Reference

| Method | Endpoint | Purpose |
|---|---|---|
| `POST` | `/api/v1/auth/request-otp` | Request OTP for mobile login |
| `POST` | `/api/v1/auth/verify-otp` | Verify OTP & receive JWT token |
| `GET` | `/api/v1/users/me` | Get current logged-in user profile |
| `POST` | `/api/v1/users/check-phone` | Check if phone number is already registered |
| `POST` | `/api/v1/users/change-phone/verify` | Verify & update phone number |
| `GET` | `/api/v1/mandals` | Get all mandals for user (Admin & Member) |
| `POST` | `/api/v1/mandals` | Create new Mandal with admin units & interest rate |
| `POST` | `/api/v1/mandals/join-by-code` | Join existing Mandal using 6-character code |
| `GET` | `/api/v1/mandals/:id` | Get details, pool totals & stats of a Mandal |
| `GET` | `/api/v1/mandals/:id/members` | Get member list with names/units count |
| `GET` | `/api/v1/mandals/:id/cycles/current`| Get active monthly collection cycle & notes |
| `PATCH`| `/api/v1/mandals/:id/cycles/:cId/reschedule` | Change meeting date or activate 2x double month |
| `POST` | `/api/v1/mandals/:id/cycles/:cId/record-payment` | Admin records cash contribution/loan interest |
| `GET` | `/api/v1/mandals/:id/loans` | Get active loans list |
| `POST` | `/api/v1/mandals/:id/loans/disburse` | Disburse new loan to member |
| `POST` | `/api/v1/mandals/:id/loans/:lId/repay` | Repay loan principal (interest drops immediately) |
| `GET` | `/api/v1/mandals/:id/my-dues` | Member's personal monthly dues & interest calculation |
| `GET` | `/api/v1/mandals/:id/settlement-preview` | 3-5 year final settlement payout per unit |
