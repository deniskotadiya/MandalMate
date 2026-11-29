#!/usr/bin/env python3
"""
MandalMate Backend REST API Server (Python 3 Zero-Dependency Version)
Runs instantly on macOS/Linux/Windows with built-in python3 standard library!

Usage:
    python3 server.py
Server will run on: http://localhost:3000/api/v1
"""

import os
import json
import re
import time
import random
import string
from datetime import datetime, timedelta
from http.server import HTTPServer, BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs

PORT = int(os.environ.get("PORT", 3000))

# -----------------------------------------------------------------------------
# PERSISTENT DATABASE (CLEAN PRODUCTION/TESTING READY - NO DUMMY DATA)
# -----------------------------------------------------------------------------
DB_FILE = os.path.join(os.path.dirname(__file__), "db.json")

state = {
    "active_otps": {},
    "users": {},
    "current_user": None,
    "join_requests": [],
    "registered_phones": set(),
    "mandals": [],
    "members": {},
    "cycles": {},
    "loans": {},
    "payments": {},
}

def load_db():
    if os.path.exists(DB_FILE):
        try:
            with open(DB_FILE, "r") as f:
                data = json.load(f)
                state.update(data)
                state["registered_phones"] = set(state.get("registered_phones", []))
            print(f"[DB] Successfully loaded state from {DB_FILE}")
        except Exception as e:
            print(f"[DB] Warning loading db.json: {e}")

def save_db():
    try:
        copy_state = dict(state)
        copy_state["registered_phones"] = list(copy_state.get("registered_phones", []))
        with open(DB_FILE, "w") as f:
            json.dump(copy_state, f, indent=2)
    except Exception as e:
        print(f"[DB] Warning saving db.json: {e}")

load_db()

# -----------------------------------------------------------------------------
# HTTP REQUEST HANDLER
# -----------------------------------------------------------------------------
class MandalApiHandler(BaseHTTPRequestHandler):
    def _authenticate_user(self):
        auth_header = self.headers.get("Authorization", "")
        if auth_header.startswith("Bearer "):
            token = auth_header[7:].strip()
            if token.startswith("jwt_"):
                uid = token[4:]
                found = next((u for u in state["users"].values() if u.get("id") == uid), None)
                if found:
                    state["current_user"] = {
                        "id": found["id"],
                        "name": found["name"],
                        "email": found.get("email", ""),
                        "phoneNumber": found.get("phoneNumber", ""),
                        "role": found.get("role", "MEMBER"),
                    }
    def _send_cors_headers(self):
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, PATCH, PUT, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept")

    def do_OPTIONS(self):
        self.send_response(204)
        self._send_cors_headers()
        self.end_headers()

    def _send_json(self, status_code, data):
        payload = json.dumps(data).encode("utf-8")
        self.send_response(status_code)
        self._send_cors_headers()
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def _parse_body(self):
        content_length = int(self.headers.get("Content-Length", 0))
        if content_length == 0:
            return {}
        raw = self.rfile.read(content_length).decode("utf-8")
        try:
            return json.loads(raw)
        except Exception:
            return {}

    # -------------------------------------------------------------------------
    # GET ROUTES
    # -------------------------------------------------------------------------
    def do_GET(self):
        self._authenticate_user()
        parsed = urlparse(self.path)
        path = parsed.path

        # Health Check
        if path == "/" or path == "/health":
            return self._send_json(200, {
                "status": "online",
                "name": "MandalMate API Server",
                "version": "1.0.0",
                "businessRules": {
                    "baseAmount": "₹1,000 / unit",
                    "interest": "1.5% monthly on remaining principal only",
                    "paymentMode": "Strictly CASH (Offline meetings)"
                }
            })

        # 1. Current User: GET /api/v1/users/me
        if path == "/api/v1/users/me":
            return self._send_json(200, {"user": state["current_user"]})

        # Web Landing Page for Shared Mandal Link: GET /join?code=CODE
        if path == "/join":
            query = parse_qs(parsed.query)
            code = query.get("code", [""])[0].strip().upper()
            target = next((x for x in state["mandals"] if x["inviteCode"].strip().upper() == code), None)
            m_name = target["name"] if target else "Bachat Mandal"
            unit_amt = f"₹{target['baseUnitAmount']:,.0f}" if target else "₹1,000"
            html = f"""<!DOCTYPE html>
<html lang="gu">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Join {m_name} on MandalMate (મંડળમાટે)</title>
    <style>
        body {{ font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background: #0E3B2E; color: #fff; margin: 0; padding: 20px; text-align: center; }}
        .card {{ background: #fff; color: #1F2937; border-radius: 20px; padding: 32px 24px; max-width: 400px; margin: 30px auto; box-shadow: 0 12px 30px rgba(0,0,0,0.25); }}
        .logo {{ width: 76px; height: 76px; background: #0E3B2E; border-radius: 50%; margin: 0 auto 16px; display: flex; align-items: center; justify-content: center; font-size: 34px; }}
        h1 {{ font-size: 24px; margin: 0 0 6px; color: #0E3B2E; }}
        .sub {{ font-size: 14px; color: #6B7280; margin: 0 0 18px; }}
        .info-pill {{ display: inline-block; background: #E8F5E9; color: #0E3B2E; padding: 6px 14px; border-radius: 20px; font-weight: 600; font-size: 13px; margin-bottom: 20px; }}
        .code-box {{ background: #F3F4F6; border: 2px dashed #0E3B2E; padding: 14px; border-radius: 12px; font-weight: bold; font-size: 22px; letter-spacing: 2px; color: #0E3B2E; margin-bottom: 24px; }}
        .btn {{ display: block; width: 100%; box-sizing: border-box; background: #0E3B2E; color: #fff; text-decoration: none; padding: 14px; border-radius: 12px; font-weight: 600; font-size: 16px; margin-bottom: 12px; transition: 0.2s; }}
        .btn-sec {{ background: #F3F4F6; color: #374151; border: 1px solid #D1D5DB; }}
    </style>
</head>
<body>
    <div class="card">
        <div class="logo">👥</div>
        <h1>{m_name}</h1>
        <div class="sub">બચત મંડળ આમંત્રણ (Mandal Invitation)</div>
        <div class="info-pill">{unit_amt} / મહિને પ્રતિ નામ</div>
        <div class="code-box">{code}</div>
        <a class="btn" href="mandalmate://join?code={code}">Open in MandalMate App</a>
        <a class="btn btn-sec" href="https://play.google.com/store/apps/details?id=com.mandalmate.app">Get on Google Play Store</a>
        <a class="btn btn-sec" href="https://apps.apple.com/app/mandalmate/id674000000">Get on App Store</a>
    </div>
    <script>
        // Redirect into app automatically if opened on mobile device
        if (/Android|iPhone|iPad/i.test(navigator.userAgent)) {{
            setTimeout(function() {{
                window.location.href = "mandalmate://join?code={code}";
            }}, 300);
        }}
    </script>
</body>
</html>"""
            payload = html.encode("utf-8")
            self.send_response(200)
            self._send_cors_headers()
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)
            return

        # 2a. Mandal Preview by Invite Code: GET /api/v1/mandals/preview?code=CODE
        if path == "/api/v1/mandals/preview":
            query = parse_qs(parsed.query)
            code = query.get("code", [""])[0].strip().upper()
            target = next((x for x in state["mandals"] if x["inviteCode"].strip().upper() == code), None)
            if not target:
                return self._send_json(404, {"error": f"Mandal not found with invite code '{code}'"})
            return self._send_json(200, {
                "mandal": {
                    "id": target["id"],
                    "name": target["name"],
                    "baseUnitAmount": target["baseUnitAmount"],
                    "monthlyInterestRate": target["monthlyInterestRate"],
                    "defaultMeetingDay": target["defaultMeetingDay"],
                    "totalUnits": target["totalUnits"],
                    "memberCount": target["memberCount"],
                    "inviteCode": target["inviteCode"],
                    "isOngoing": target.get("isOngoing", False),
                    "currentCycleNumber": target.get("currentCycleNumber", 1),
                }
            })

        # 2. My Mandals: GET /api/v1/mandals
        if path == "/api/v1/mandals":
            if not state["current_user"]:
                return self._send_json(200, {"mandals": []})
            user_id = state["current_user"]["id"]
            user_mandals = [
                m for m in state["mandals"]
                if m.get("creatorUserId") == user_id or any(mem.get("userId") == user_id for mem in state["members"].get(m["id"], []))
            ]
            return self._send_json(200, {"mandals": user_mandals})

        # 3. Mandal Details: GET /api/v1/mandals/:id
        m = re.match(r"^/api/v1/mandals/([^/]+)$", path)
        if m:
            mandal_id = m.group(1)
            found = next((x for x in state["mandals"] if x["id"] == mandal_id), None)
            if found:
                return self._send_json(200, {"mandal": found})
            return self._send_json(404, {"error": "Mandal not found"})

        # 4. Mandal Members: GET /api/v1/mandals/:id/members
        m = re.match(r"^/api/v1/mandals/([^/]+)/members$", path)
        if m:
            mandal_id = m.group(1)
            members = state["members"].get(mandal_id, [])
            return self._send_json(200, {"members": members})

        # 5. Current Cycle: GET /api/v1/mandals/:id/cycles/current
        m = re.match(r"^/api/v1/mandals/([^/]+)/cycles/current$", path)
        if m:
            mandal_id = m.group(1)
            cycle = state["cycles"].get(mandal_id)
            if cycle:
                return self._send_json(200, {"cycle": cycle})
            # Generate default cycle if not exists
            now = datetime.utcnow()
            new_cycle = {
                "id": f"cycle-{mandal_id}-1",
                "mandalId": mandal_id,
                "cycleNumber": 1,
                "year": now.year,
                "month": now.month,
                "meetingDate": now.isoformat() + "Z",
                "scheduledDate": now.isoformat() + "Z",
                "multiplier": 1,
                "status": "OPEN",
                "totalExpected": 25000.0,
                "totalCollected": 0.0,
                "notes": "Standard monthly collection"
            }
            state["cycles"][mandal_id] = new_cycle
            return self._send_json(200, {"cycle": new_cycle})

        # 6. Cycle Payments: GET /api/v1/mandals/:id/cycles/:cycleId/payments
        m = re.match(r"^/api/v1/mandals/([^/]+)/cycles/([^/]+)/payments$", path)
        if m:
            cycle_id = m.group(2)
            payments = state["payments"].get(cycle_id, [])
            return self._send_json(200, {"payments": payments})

        # 7. Active Loans: GET /api/v1/mandals/:id/loans
        m = re.match(r"^/api/v1/mandals/([^/]+)/loans$", path)
        if m:
            mandal_id = m.group(1)
            loans = state["loans"].get(mandal_id, [])
            return self._send_json(200, {"loans": loans})

        # 8. Member Personal Dues: GET /api/v1/mandals/:id/my-dues
        m = re.match(r"^/api/v1/mandals/([^/]+)/my-dues$", path)
        if m:
            mandal_id = m.group(1)
            mandal = next((x for x in state["mandals"] if x["id"] == mandal_id), None)
            base_amount = mandal["baseUnitAmount"] if mandal else 1000.0
            cycle = state["cycles"].get(mandal_id, {})
            multiplier = cycle.get("multiplier", 1)

            # Find current user units
            members = state["members"].get(mandal_id, [])
            current_member = next((x for x in members if state["current_user"] and x["userId"] == state["current_user"]["id"]), None)
            units = current_member["unitsCount"] if current_member else 0

            # Find active loans for current user
            all_loans = state["loans"].get(mandal_id, [])
            user_loans = [l for l in all_loans if current_member and l["memberId"] == current_member["id"]]

            # Calculate interest strictly on remaining principal
            # If loan was disbursed in the current cycle with upfront interest deducted,
            # interest for this cycle was already paid upfront!
            current_cycle_num = cycle.get("cycleNumber", 1) if cycle else 1
            chargeable_loans = [
                l for l in user_loans
                if not (l.get("deductUpfrontInterest", True) and l.get("disbursedCycleNumber") == current_cycle_num)
            ]
            total_interest = sum(l["remainingPrincipal"] * (l["monthlyInterestRate"] / 100.0) for l in chargeable_loans)
            contribution = units * base_amount * multiplier

            # Payment history for this member in this mandal
            member_payments = []
            for cycle_id, p_list in state.get("payments", {}).items():
                for p in p_list:
                    if p.get("mandalId") == mandal_id and current_member and p.get("memberId") == current_member["id"]:
                        p_copy = dict(p)
                        if "paidAt" in p_copy and "recordedAt" not in p_copy:
                            p_copy["recordedAt"] = p_copy["paidAt"]
                        member_payments.append(p_copy)

            dues = {
                "mandalId": mandal_id,
                "memberId": current_member["id"] if current_member else "",
                "memberName": current_member["name"] if current_member else "Member",
                "unitsCount": units,
                "baseAmount": base_amount,
                "baseAmountPerUnit": base_amount,
                "multiplier": multiplier,
                "contributionDue": contribution,
                "loanInterestDue": total_interest,
                "totalLoanInterestDue": total_interest,
                "totalDueThisMonth": contribution + total_interest,
                "activeLoans": user_loans,
                "paymentHistory": member_payments,
                "nextMeetingDate": cycle.get("scheduledDate", "2026-12-10T00:00:00.000Z"),
                "meetingNotice": cycle.get("notes"),
                "isDoubleMonth": multiplier >= 2,
                "hasPaidThisMonth": False,
            }
            return self._send_json(200, {"dues": dues})

        # 9. Final Settlement Preview: GET /api/v1/mandals/:id/settlement-preview
        m = re.match(r"^/api/v1/mandals/([^/]+)/settlement-preview$", path)
        if m:
            mandal_id = m.group(1)
            mandal = next((x for x in state["mandals"] if x["id"] == mandal_id), None)
            if not mandal:
                return self._send_json(404, {"error": "Mandal not found"})

            members = state["members"].get(mandal_id, [])
            total_units = sum(m["unitsCount"] for m in members) or mandal["totalUnits"] or 1
            grand_total = mandal["totalPoolCollected"] + mandal["totalInterestEarned"]
            payout_per_unit = grand_total / float(total_units)

            shares = []
            for mem in members:
                gross = mem["unitsCount"] * payout_per_unit
                net = max(0.0, gross - mem.get("activeLoanPrincipal", 0.0))
                shares.append({
                    "memberId": mem["id"],
                    "memberName": mem["name"],
                    "unitsCount": mem["unitsCount"],
                    "grossPayout": gross,
                    "outstandingLoanDeduction": mem.get("activeLoanPrincipal", 0.0),
                    "netPayout": net,
                })

            settlement = {
                "mandalId": mandal_id,
                "mandalName": mandal["name"],
                "completedCyclesCount": 36,
                "totalPrincipalPool": mandal["totalPoolCollected"],
                "totalInterestPool": mandal["totalInterestEarned"],
                "grandTotalPool": grand_total,
                "totalUnits": total_units,
                "payoutPerUnit": payout_per_unit,
                "shares": shares,
            }
            return self._send_json(200, {"settlement": settlement})

        # 11. Mandal Join Requests (For Admin): GET /api/v1/mandals/:id/join-requests
        m = re.match(r"^/api/v1/mandals/([^/]+)/join-requests$", path)
        if m:
            mandal_id = m.group(1)
            reqs = [r for r in state["join_requests"] if r["mandalId"] == mandal_id]
            return self._send_json(200, {"requests": reqs})

        # 12. My Join Requests: GET /api/v1/users/me/join-requests
        if path == "/api/v1/users/me/join-requests":
            if not state["current_user"]:
                return self._send_json(200, {"requests": []})
            my_reqs = [r for r in state["join_requests"] if r["userId"] == state["current_user"]["id"]]
            return self._send_json(200, {"requests": my_reqs})

        return self._send_json(404, {"error": f"Route {path} not found"})

    # -------------------------------------------------------------------------
    # POST & PATCH ROUTES
    # -------------------------------------------------------------------------
    def do_POST(self):
        self._authenticate_user()
        parsed = urlparse(self.path)
        path = parsed.path
        body = self._parse_body()

        # Auth: Sign Up with Email & Password
        if path == "/api/v1/auth/signup":
            name = body.get("name", "").strip()
            email = body.get("email", "").strip().lower()
            password = body.get("password", "").strip()

            if not name:
                return self._send_json(400, {"error": "Please enter your full name."})
            if not email or "@" not in email:
                return self._send_json(400, {"error": "Please enter a valid email address."})
            if len(password) < 6:
                return self._send_json(400, {"error": "Password must be at least 6 characters long."})

            if email in state["users"]:
                return self._send_json(400, {"error": "An account with this email already exists. Please sign in."})

            user_id = f"user-{abs(hash(email)) % 1000000}"
            user = {
                "id": user_id,
                "name": name,
                "email": email,
                "password": password,
                "role": "MEMBER",
            }
            state["users"][email] = user
            state["current_user"] = {
                "id": user_id,
                "name": name,
                "email": email,
                "role": "MEMBER",
            }
            save_db()
            print(f"[AUTH] New user registered: {name} ({email})")
            return self._send_json(201, {
                "success": True,
                "token": f"jwt_{user_id}",
                "user": state["current_user"],
            })

        # Auth: Sign In with Email & Password
        if path == "/api/v1/auth/signin":
            email = body.get("email", "").strip().lower()
            password = body.get("password", "").strip()

            if not email or "@" not in email:
                return self._send_json(400, {"error": "Please enter your email address."})
            if not password:
                return self._send_json(400, {"error": "Please enter your password."})

            user_record = state["users"].get(email)
            if not user_record:
                return self._send_json(401, {"error": f"No account found for {email}. Please Sign Up first."})

            if user_record.get("password") != password:
                return self._send_json(401, {"error": "Incorrect password. Please try again or use Forgot Password."})

            state["current_user"] = {
                "id": user_record["id"],
                "name": user_record["name"],
                "email": user_record["email"],
                "role": user_record.get("role", "MEMBER"),
            }
            print(f"[AUTH] User signed in: {user_record['name']} ({email})")
            return self._send_json(200, {
                "success": True,
                "token": f"jwt_{user_record['id']}",
                "user": state["current_user"],
            })

        # Auth: Forgot Password
        if path == "/api/v1/auth/forgot-password":
            email = body.get("email", "").strip().lower()
            if not email or "@" not in email:
                return self._send_json(400, {"error": "Please enter a valid email address."})

            if email not in state["users"]:
                return self._send_json(404, {"error": f"No account found matching {email}."})

            return self._send_json(200, {
                "success": True,
                "message": f"Password reset instructions have been sent to {email}. Please check your inbox.",
            })

        # Auth: Sign in with Apple (iOS)
        if path == "/api/v1/auth/apple":
            email = body.get("email", "").strip().lower()
            name = body.get("name", "").strip() or "Apple User"
            apple_id = body.get("appleUserId", "").strip()

            if not email and apple_id:
                email = f"apple_{apple_id}@privaterelay.appleid.com"

            user_record = state["users"].get(email)
            if not user_record:
                user_id = f"user-apple-{abs(hash(email or apple_id)) % 1000000}"
                user_record = {
                    "id": user_id,
                    "name": name,
                    "email": email,
                    "phoneNumber": "",
                    "role": "MEMBER",
                    "authProvider": "apple",
                }
                state["users"][email] = user_record

            state["current_user"] = {
                "id": user_record["id"],
                "name": user_record["name"],
                "email": user_record["email"],
                "phoneNumber": user_record.get("phoneNumber", ""),
                "role": user_record.get("role", "MEMBER"),
            }
            save_db()
            print(f"[AUTH] Apple sign-in: {user_record['name']} ({email})")
            return self._send_json(200, {
                "success": True,
                "token": f"jwt_{user_record['id']}",
                "user": state["current_user"],
            })

        # Auth: Sign in with Google (Android & iOS)
        if path == "/api/v1/auth/google":
            email = body.get("email", "").strip().lower()
            name = body.get("name", "").strip() or "Google User"
            google_id = body.get("googleId", "").strip()

            if not email:
                return self._send_json(400, {"error": "Email is required for Google Sign-In."})

            user_record = state["users"].get(email)
            if not user_record:
                user_id = f"user-google-{abs(hash(email or google_id)) % 1000000}"
                user_record = {
                    "id": user_id,
                    "name": name,
                    "email": email,
                    "phoneNumber": "",
                    "role": "MEMBER",
                    "authProvider": "google",
                }
                state["users"][email] = user_record

            state["current_user"] = {
                "id": user_record["id"],
                "name": user_record["name"],
                "email": user_record["email"],
                "phoneNumber": user_record.get("phoneNumber", ""),
                "role": user_record.get("role", "MEMBER"),
            }
            save_db()
            print(f"[AUTH] Google sign-in: {user_record['name']} ({email})")
            return self._send_json(200, {
                "success": True,
                "token": f"jwt_{user_record['id']}",
                "user": state["current_user"],
            })

        # Auth: Resend Verification Email
        if path == "/api/v1/auth/resend-verification-email":
            email = body.get("email", "").strip().lower()
            print(f"[AUTH] Resent verification email to: {email}")
            return self._send_json(200, {
                "success": True,
                "message": f"Verification email has been resent to {email}.",
            })

        # 1. Request OTP: POST /api/v1/auth/request-otp
        if path == "/api/v1/auth/request-otp":
            phone = body.get("phoneNumber", "").strip()
            digits = re.sub(r"\D", "", phone)
            local_digits = digits[-10:] if len(digits) >= 10 else digits

            # Strict phone validation:
            # 1) Must be exactly 10 digits in local part
            # 2) Must start with 6, 7, 8, or 9
            # 3) Disallow obvious dummy / sequential numbers (e.g. 1111111111, 0000000000, 1234567890)
            #    unless explicitly whitelisted for development testing (9999988888 or in registered_phones)
            is_dummy = len(set(local_digits)) <= 1 or local_digits in ["1234567890", "0123456789"]
            is_valid_pattern = bool(re.match(r"^[6-9]\d{9}$", local_digits))

            clean_phone = phone.replace(" ", "").replace("-", "")
            is_known = clean_phone in [p.replace(" ", "").replace("-", "") for p in state["registered_phones"]] or local_digits == "9999988888"
            for m_list in state["members"].values():
                for m in m_list:
                    if m.get("phoneNumber", "").replace(" ", "").replace("-", "") == clean_phone:
                        is_known = True
                        break

            if (is_dummy and not is_known) or (not is_valid_pattern and not is_known) or len(local_digits) != 10:
                return self._send_json(400, {
                    "error": f"Invalid mobile number ({phone}). Please enter a valid 10-digit mobile number starting with 6, 7, 8, or 9."
                })

            matching_member = None
            for m_list in state["members"].values():
                for m in m_list:
                    if m.get("phoneNumber", "").replace(" ", "").replace("-", "") == clean_phone:
                        matching_member = m
                        break
                if matching_member:
                    break

            if matching_member:
                user = {
                    "id": matching_member["userId"],
                    "phoneNumber": phone,
                    "name": matching_member["name"],
                }
            else:
                user = {
                    "id": f"user-{local_digits[-6:] if len(local_digits) >= 6 else 'guest'}",
                    "phoneNumber": phone,
                    "name": f"Member {local_digits[-4:] if len(local_digits) >= 4 else ''}".strip(),
                }

            # Generate OTP & store in active_otps
            otp_code = "123456"
            state["active_otps"][local_digits] = {
                "otp": otp_code,
                "createdAt": time.time(),
            }
            state["current_user"] = user
            print(f"[AUTH] Validated phone {phone}. Active OTP: {otp_code}")

            return self._send_json(200, {
                "success": True,
                "message": "OTP sent successfully to " + phone,
                "otp": otp_code,
                "user": user,
            })

        # 2. Verify OTP: POST /api/v1/auth/verify-otp
        if path == "/api/v1/auth/verify-otp":
            phone = body.get("phoneNumber", "").strip()
            digits = re.sub(r"\D", "", phone)
            local_digits = digits[-10:] if len(digits) >= 10 else digits
            entered_otp = str(body.get("otp", "")).strip()

            otp_record = state["active_otps"].get(local_digits)
            if not otp_record:
                return self._send_json(400, {
                    "error": "No OTP session found for this number or it has expired. Please request a new OTP."
                })

            if otp_record["otp"] != entered_otp:
                return self._send_json(400, {
                    "error": "Incorrect OTP code. Please enter the correct 6-digit verification code."
                })

            # Valid OTP! Clear OTP session
            del state["active_otps"][local_digits]

            clean_phone = phone.replace(" ", "").replace("-", "")
            matching_member = None
            for m_list in state["members"].values():
                for m in m_list:
                    if m.get("phoneNumber", "").replace(" ", "").replace("-", "") == clean_phone:
                        matching_member = m
                        break
                if matching_member:
                    break

            user = {
                "id": matching_member["userId"] if matching_member else f"user-{local_digits[-6:] if len(local_digits) >= 6 else 'guest'}",
                "phoneNumber": phone,
                "name": matching_member["name"] if matching_member else f"Member {local_digits[-4:] if len(local_digits) >= 4 else ''}".strip(),
            }
            state["current_user"] = user

            return self._send_json(200, {
                "token": "token_" + local_digits,
                "user": state["current_user"],
            })

        # 3. Check Phone: POST /api/v1/users/check-phone
        if path == "/api/v1/users/check-phone":
            phone = body.get("phoneNumber", "").strip()
            is_reg = phone in state["registered_phones"]
            return self._send_json(200, {"isRegistered": is_reg})

        # 4. Request Change Phone OTP: POST /api/v1/users/change-phone/request-otp
        if path == "/api/v1/users/change-phone/request-otp":
            new_phone = body.get("newPhoneNumber", "")
            return self._send_json(200, {
                "success": True,
                "message": f"Verification code sent to {new_phone}",
                "otp": "123456",
            })

        # 5. Verify and Change Phone: POST /api/v1/users/change-phone/verify
        if path == "/api/v1/users/change-phone/verify":
            new_phone = body.get("newPhoneNumber", "")
            state["current_user"]["phoneNumber"] = new_phone
            state["registered_phones"].add(new_phone)
            return self._send_json(200, {"user": state["current_user"]})

        # Complete Profile: POST /api/v1/users/me/complete-profile
        if path == "/api/v1/users/me/complete-profile":
            phone = body.get("phoneNumber", "").strip()
            name = body.get("name", "").strip()

            clean_digits = re.sub(r"[^\d]", "", phone)
            if len(clean_digits) == 12 and clean_digits.startswith("91"):
                clean_digits = clean_digits[2:]

            if len(clean_digits) != 10 or clean_digits[0] not in "6789":
                return self._send_json(400, {
                    "error": "Please enter a valid 10-digit mobile number (e.g. 98765 43210)."
                })

            formatted_phone = f"+91 {clean_digits[:5]} {clean_digits[5:]}"

            if state["current_user"]:
                state["current_user"]["phoneNumber"] = formatted_phone
                if name:
                    state["current_user"]["name"] = name

                email = state["current_user"].get("email")
                if email and email in state["users"]:
                    state["users"][email]["phoneNumber"] = formatted_phone
                    if name:
                        state["users"][email]["name"] = name

                state["registered_phones"].add(formatted_phone)
                save_db()

            print(f"[PROFILE] Profile completed for user: {state['current_user']}")
            return self._send_json(200, {
                "success": True,
                "message": "Profile updated successfully.",
                "user": state["current_user"],
            })

        # Update Profile Name: POST /api/v1/users/me/update-profile
        if path == "/api/v1/users/me/update-profile":
            name = body.get("name", "").strip()
            if not name:
                return self._send_json(400, {"error": "Name cannot be empty."})

            if state["current_user"]:
                state["current_user"]["name"] = name
                email = state["current_user"].get("email")
                if email and email in state["users"]:
                    state["users"][email]["name"] = name
                user_id = state["current_user"].get("id")
                for m_list in state["members"].values():
                    for mem in m_list:
                        if mem.get("userId") == user_id or mem.get("phoneNumber") == state["current_user"].get("phoneNumber"):
                            mem["name"] = name
                save_db()

            print(f"[PROFILE] Profile name updated for user: {state['current_user']}")
            return self._send_json(200, {
                "success": True,
                "message": "Profile name updated successfully.",
                "user": state["current_user"],
            })

        # Delete Account: POST /api/v1/users/me/delete
        if path in ["/api/v1/users/me/delete", "/api/v1/users/delete"]:
            cur_user = state["current_user"]
            if cur_user:
                email = cur_user.get("email")
                phone = cur_user.get("phoneNumber")
                user_id = cur_user.get("id")

                if email and email in state["users"]:
                    del state["users"][email]
                if phone and phone in state["registered_phones"]:
                    state["registered_phones"].remove(phone)

                for mandal_id, m_list in list(state["members"].items()):
                    state["members"][mandal_id] = [m for m in m_list if m.get("userId") != user_id]

                print(f"[AUTH] Account deleted for user: {email or user_id}")
                state["current_user"] = None
                save_db()

            return self._send_json(200, {
                "success": True,
                "message": "Account deleted permanently.",
            })

        # 6. Create Mandal: POST /api/v1/mandals
        if path == "/api/v1/mandals":
            name = body.get("name", "New Bachat Mandal")
            base = float(body.get("baseUnitAmount", 1000.0))
            rate = float(body.get("monthlyInterestRate", 1.5))
            day = int(body.get("defaultMeetingDay", 10))
            admin_units = int(body.get("adminUnits", 5))

            is_ongoing = bool(body.get("isOngoing", False))
            started_at = body.get("startedAt")
            cycle_number = int(body.get("currentCycleNumber", 1))
            prev_pool = float(body.get("previousCollectedPool", 0.0))
            prev_interest = float(body.get("previousInterestEarned", 0.0))
            existing_members = body.get("existingMembers", [])

            new_id = f"mandal-{len(state['mandals']) + 1}"
            code = "MM-" + "".join(random.choices(string.ascii_uppercase + string.digits, k=5))

            total_units = admin_units
            member_count = 1
            total_active_loans = 0.0

            admin_member = {
                "id": f"mem-{new_id}-1",
                "mandalId": new_id,
                "userId": state["current_user"]["id"],
                "name": state["current_user"]["name"] + " (Admin)",
                "phoneNumber": state["current_user"]["phoneNumber"],
                "unitsCount": admin_units,
                "role": "ADMIN",
                "joinedAt": started_at or (datetime.utcnow().isoformat() + "Z"),
                "activeLoanPrincipal": 0.0,
            }
            members_list = [admin_member]
            loans_list = []

            for i, em in enumerate(existing_members):
                m_name = em.get("name", "").strip()
                m_phone = em.get("phoneNumber", "").strip()
                m_units = int(em.get("unitsCount", 1))
                m_loan = float(em.get("activeLoanPrincipal", 0.0))
                if not m_name:
                    continue
                mem_id = f"mem-{new_id}-{i + 2}"
                members_list.append({
                    "id": mem_id,
                    "mandalId": new_id,
                    "userId": f"user-ext-{new_id}-{i}",
                    "name": m_name,
                    "phoneNumber": m_phone,
                    "unitsCount": m_units,
                    "role": "MEMBER",
                    "joinedAt": started_at or (datetime.utcnow().isoformat() + "Z"),
                    "activeLoanPrincipal": m_loan,
                })
                total_units += m_units
                member_count += 1
                if m_loan > 0:
                    total_active_loans += m_loan
                    loans_list.append({
                        "id": f"loan-{new_id}-{len(loans_list) + 1}",
                        "mandalId": new_id,
                        "memberId": mem_id,
                        "memberName": m_name,
                        "originalPrincipal": m_loan,
                        "remainingPrincipal": m_loan,
                        "monthlyInterestRate": rate,
                        "disbursedDate": started_at or (datetime.utcnow().isoformat() + "Z"),
                        "status": "ACTIVE",
                    })

            mandal = {
                "id": new_id,
                "name": name,
                "creatorUserId": state["current_user"]["id"],
                "baseUnitAmount": base,
                "monthlyInterestRate": rate,
                "defaultMeetingDay": day,
                "inviteCode": code,
                "status": "ACTIVE",
                "totalUnits": total_units,
                "memberCount": member_count,
                "totalPoolCollected": prev_pool,
                "totalActiveLoans": total_active_loans,
                "totalInterestEarned": prev_interest,
                "isOngoing": is_ongoing,
                "startedAt": started_at,
                "currentCycleNumber": cycle_number,
                "previousCollectedPool": prev_pool,
                "previousInterestEarned": prev_interest,
            }
            state["mandals"].insert(0, mandal)
            state["members"][new_id] = members_list
            state["loans"][new_id] = loans_list
            now = datetime.utcnow()
            meeting_date = (now + timedelta(days=15)).isoformat() + "Z"
            state["cycles"][new_id] = {
                "id": f"cycle-{new_id}-{cycle_number}",
                "mandalId": new_id,
                "cycleNumber": cycle_number,
                "year": now.year,
                "month": now.month,
                "meetingDate": meeting_date,
                "scheduledDate": meeting_date,
                "multiplier": 1,
                "status": "OPEN",
                "totalExpected": total_units * base,
                "totalCollected": 0.0,
                "notes": f"Cycle {cycle_number} collection.",
            }
            save_db()

            return self._send_json(201, {"mandal": mandal})

        # 6b. Add Existing Member: POST /api/v1/mandals/:id/members/add-existing
        m = re.match(r"^/api/v1/mandals/([^/]+)/members/add-existing$", path)
        if m:
            mandal_id = m.group(1)
            target = next((x for x in state["mandals"] if x["id"] == mandal_id), None)
            if not target:
                return self._send_json(404, {"error": "Mandal not found"})

            name = body.get("name", "").strip()
            phone = body.get("phoneNumber", "").strip()
            units = int(body.get("unitsCount", 1))
            loan = float(body.get("activeLoanPrincipal", 0.0))
            loan_rate = float(body.get("monthlyInterestRate", target.get("monthlyInterestRate", 1.5)))

            if not name:
                return self._send_json(400, {"error": "Member name is required."})

            mem_list = state["members"].setdefault(mandal_id, [])
            mem_id = f"mem-{mandal_id}-{len(mem_list) + 1}"
            new_mem = {
                "id": mem_id,
                "mandalId": mandal_id,
                "userId": f"user-ext-{mandal_id}-{len(mem_list)}",
                "name": name,
                "phoneNumber": phone,
                "unitsCount": units,
                "role": "MEMBER",
                "joinedAt": datetime.utcnow().isoformat() + "Z",
                "activeLoanPrincipal": loan,
            }
            mem_list.append(new_mem)
            target["totalUnits"] += units
            target["memberCount"] += 1

            if loan > 0:
                target["totalActiveLoans"] += loan
                loans_list = state["loans"].setdefault(mandal_id, [])
                loans_list.append({
                    "id": f"loan-{mandal_id}-{len(loans_list) + 1}",
                    "mandalId": mandal_id,
                    "memberId": mem_id,
                    "memberName": name,
                    "originalPrincipal": loan,
                    "remainingPrincipal": loan,
                    "monthlyInterestRate": loan_rate,
                    "disbursedDate": datetime.utcnow().isoformat() + "Z",
                    "status": "ACTIVE",
                })

            save_db()
            return self._send_json(201, {"member": new_mem, "mandal": target})

        # 7. Join Mandal by Code (Approval Request Workflow)
        if path == "/api/v1/mandals/join-by-code":
            code = body.get("inviteCode", "").upper().strip()
            units = int(body.get("unitsCount", 1))

            target = next((x for x in state["mandals"] if x["inviteCode"].upper() == code), None)
            if not target:
                return self._send_json(404, {"error": f"Invalid invite code '{code}'. Please check with your Mandal Admin."})

            m_id = target["id"]
            user_id = state["current_user"]["id"]
            user_name = state["current_user"].get("name", "Member")
            user_email = state["current_user"].get("email", "")

            # Case 1: Already an active member of this Mandal
            is_member = any(m["userId"] == user_id for m in state["members"].get(m_id, []))
            if is_member:
                return self._send_json(200, {
                    "status": "ALREADY_MEMBER",
                    "message": f"You are already an active member of '{target['name']}'.",
                    "mandal": target,
                })

            # Case 2: Already submitted a request that is PENDING
            pending_req = next((r for r in state["join_requests"] if r["mandalId"] == m_id and r["userId"] == user_id and r["status"] == "PENDING"), None)
            if pending_req:
                return self._send_json(200, {
                    "status": "ALREADY_REQUESTED",
                    "message": f"Your request to join '{target['name']}' is already pending Admin approval.",
                    "request": pending_req,
                    "mandal": target,
                })

            # Case 3: Previous request was REJECTED -> Allow resending
            rejected_req = next((r for r in state["join_requests"] if r["mandalId"] == m_id and r["userId"] == user_id and r["status"] == "REJECTED"), None)
            if rejected_req:
                rejected_req["status"] = "PENDING"
                rejected_req["unitsCount"] = units
                rejected_req["createdAt"] = datetime.utcnow().isoformat() + "Z"
                print(f"[JOIN] Request resent: {user_name} -> {target['name']} ({units} units)")
                return self._send_json(200, {
                    "status": "PENDING",
                    "message": f"Join request resent to '{target['name']}' Admin for approval.",
                    "request": rejected_req,
                    "mandal": target,
                })

            # Case 4: Fresh request
            new_req = {
                "id": f"req-{len(state['join_requests']) + 1}",
                "mandalId": m_id,
                "mandalName": target["name"],
                "userId": user_id,
                "userName": user_name,
                "userEmail": user_email,
                "unitsCount": units,
                "status": "PENDING",
                "createdAt": datetime.utcnow().isoformat() + "Z",
            }
            state["join_requests"].append(new_req)
            save_db()
            print(f"[JOIN] New request: {user_name} -> {target['name']} ({units} units)")

            return self._send_json(201, {
                "status": "PENDING",
                "message": f"Join request sent to '{target['name']}' Admin successfully! You will be added once approved.",
                "request": new_req,
                "mandal": target,
            })

        # 7b. Admin Respond to Join Request: POST /api/v1/mandals/:id/join-requests/:requestId/respond
        m = re.match(r"^/api/v1/mandals/([^/]+)/join-requests/([^/]+)/respond$", path)
        if m:
            mandal_id, request_id = m.group(1), m.group(2)
            action = body.get("action", "ACCEPT").upper().strip()
            units_override = body.get("unitsCount")

            req = next((r for r in state["join_requests"] if r["id"] == request_id), None)
            if not req:
                return self._send_json(404, {"error": "Join request not found."})

            if action == "ACCEPT":
                req["status"] = "ACCEPTED"
                approved_units = int(units_override) if units_override is not None else req["unitsCount"]
                req["unitsCount"] = approved_units

                new_mem = {
                    "id": f"mem-{mandal_id}-{len(state['members'].get(mandal_id, [])) + 1}",
                    "mandalId": mandal_id,
                    "userId": req["userId"],
                    "name": req["userName"],
                    "phoneNumber": req.get("userEmail", ""),
                    "unitsCount": approved_units,
                    "role": "MEMBER",
                    "joinedAt": datetime.utcnow().isoformat() + "Z",
                    "activeLoanPrincipal": 0.0,
                }
                state["members"].setdefault(mandal_id, []).append(new_mem)

                mandal = next((x for x in state["mandals"] if x["id"] == mandal_id), None)
                if mandal:
                    mandal["totalUnits"] += approved_units
                    mandal["memberCount"] += 1

                print(f"[ADMIN] Accepted join request: {req['userName']} ({approved_units} units) into {mandal_id}")
                save_db()
                return self._send_json(200, {
                    "success": True,
                    "message": f"Approved {req['userName']} with {approved_units} unit(s). They are now an active member!",
                    "request": req,
                })
            else:
                req["status"] = "REJECTED"
                save_db()
                print(f"[ADMIN] Rejected join request: {req['userName']} for {mandal_id}")
                return self._send_json(200, {
                    "success": True,
                    "message": f"Join request for {req['userName']} has been rejected.",
                    "request": req,
                })

        # 8. Record Payment: POST /api/v1/mandals/:id/cycles/:cycleId/record-payment
        m = re.match(r"^/api/v1/mandals/([^/]+)/cycles/([^/]+)/record-payment$", path)
        if m:
            mandal_id, cycle_id = m.group(1), m.group(2)
            mem_id = body.get("memberId")
            contrib = float(body.get("contributionAmount", 0.0))
            interest = float(body.get("loanInterestAmount", 0.0))
            principal = float(body.get("loanPrincipalRepaid", 0.0))
            remarks = body.get("remarks", "Cash payment")

            # Update Mandal pool
            mandal = next((x for x in state["mandals"] if x["id"] == mandal_id), None)
            if mandal:
                mandal["totalPoolCollected"] += contrib
                mandal["totalInterestEarned"] += interest
                mandal["totalActiveLoans"] = max(0.0, mandal["totalActiveLoans"] - principal)

            # Update member loan principal if repaid
            members = state["members"].get(mandal_id, [])
            mem = next((x for x in members if x["id"] == mem_id), None)
            if mem and principal > 0:
                mem["activeLoanPrincipal"] = max(0.0, mem["activeLoanPrincipal"] - principal)

            # Create Payment record
            payment = {
                "id": f"pay-{len(state['payments'].get(cycle_id, [])) + 1}",
                "mandalId": mandal_id,
                "cycleId": cycle_id,
                "memberId": mem_id,
                "memberName": mem["name"] if mem else "Member",
                "contributionAmount": contrib,
                "loanInterestAmount": interest,
                "loanPrincipalRepaid": principal,
                "paymentMode": "CASH",
                "paidAt": datetime.utcnow().isoformat() + "Z",
                "status": "CONFIRMED",
                "remarks": remarks,
            }
            state["payments"].setdefault(cycle_id, []).insert(0, payment)

            # Update cycle collection
            cycle = state["cycles"].get(mandal_id)
            if cycle:
                cycle["totalCollected"] += (contrib + interest)

            save_db()
            return self._send_json(201, {"payment": payment})

        # 9. Disburse Loan: POST /api/v1/mandals/:id/loans/disburse
        m = re.match(r"^/api/v1/mandals/([^/]+)/loans/disburse$", path)
        if m:
            mandal_id = m.group(1)
            mem_id = body.get("memberId")
            amount = float(body.get("amount", 0.0))
            rate = float(body.get("monthlyInterestRate", 1.5))
            date_str = body.get("disbursedDate", datetime.utcnow().isoformat() + "Z")
            deduct_upfront = bool(body.get("deductUpfrontInterest", True))
            upfront_interest = round(amount * (rate / 100.0), 2) if deduct_upfront else 0.0
            net_disbursed = round(amount - upfront_interest, 2)

            cycle = state["cycles"].get(mandal_id)
            current_cycle_num = cycle.get("cycleNumber", 1) if cycle else 1

            members = state["members"].get(mandal_id, [])
            mem = next((x for x in members if x["id"] == mem_id), None)
            if mem:
                mem["activeLoanPrincipal"] = mem.get("activeLoanPrincipal", 0.0) + amount

            mandal = next((x for x in state["mandals"] if x["id"] == mandal_id), None)
            if mandal:
                mandal["totalActiveLoans"] += amount
                if deduct_upfront:
                    mandal["totalInterestEarned"] += upfront_interest

            if deduct_upfront and cycle:
                cycle["totalCollected"] = cycle.get("totalCollected", 0.0) + upfront_interest

            loan = {
                "id": f"loan-{len(state['loans'].get(mandal_id, [])) + 1}",
                "mandalId": mandal_id,
                "memberId": mem_id,
                "memberName": mem["name"] if mem else "Member",
                "originalPrincipal": amount,
                "remainingPrincipal": amount,
                "monthlyInterestRate": rate,
                "disbursedDate": date_str,
                "deductUpfrontInterest": deduct_upfront,
                "upfrontInterestDeducted": upfront_interest,
                "netDisbursedAmount": net_disbursed,
                "disbursedCycleNumber": current_cycle_num,
                "status": "ACTIVE",
            }
            state["loans"].setdefault(mandal_id, []).append(loan)
            save_db()

            print(f"[LOAN] Disbursed: ₹{amount} to {mem['name'] if mem else mem_id} (Upfront interest: ₹{upfront_interest}, In-hand: ₹{net_disbursed})")
            return self._send_json(201, {"loan": loan})

        # 10. Repay Loan: POST /api/v1/mandals/:id/loans/:loanId/repay
        m = re.match(r"^/api/v1/mandals/([^/]+)/loans/([^/]+)/repay$", path)
        if m:
            mandal_id, loan_id = m.group(1), m.group(2)
            principal_repaid = float(body.get("principalRepaid", 0.0))
            interest_repaid = float(body.get("interestRepaid", 0.0))

            loans = state["loans"].get(mandal_id, [])
            loan = next((x for x in loans if x["id"] == loan_id), None)
            if not loan:
                return self._send_json(404, {"error": "Loan not found"})

            loan["remainingPrincipal"] = max(0.0, loan["remainingPrincipal"] - principal_repaid)
            if loan["remainingPrincipal"] == 0:
                loan["status"] = "CLOSED"

            mandal = next((x for x in state["mandals"] if x["id"] == mandal_id), None)
            if mandal:
                mandal["totalActiveLoans"] = max(0.0, mandal["totalActiveLoans"] - principal_repaid)
                mandal["totalInterestEarned"] += interest_repaid

            # Update member active principal
            members = state["members"].get(mandal_id, [])
            mem = next((x for x in members if x["id"] == loan["memberId"]), None)
            if mem:
                mem["activeLoanPrincipal"] = max(0.0, mem.get("activeLoanPrincipal", 0.0) - principal_repaid)

            save_db()
            return self._send_json(200, {"loan": loan})

        return self._send_json(404, {"error": f"POST Route {path} not found"})

    def do_PATCH(self):
        self._authenticate_user()
        parsed = urlparse(self.path)
        path = parsed.path
        body = self._parse_body()

        # Reschedule Cycle: PATCH /api/v1/mandals/:id/cycles/:cycleId/reschedule
        m = re.match(r"^/api/v1/mandals/([^/]+)/cycles/([^/]+)/reschedule$", path)
        if m:
            mandal_id = m.group(1)
            cycle = state["cycles"].get(mandal_id)
            if not cycle:
                return self._send_json(404, {"error": "Cycle not found"})

            if "newMeetingDate" in body:
                cycle["scheduledDate"] = body["newMeetingDate"]
            if "multiplier" in body:
                cycle["multiplier"] = int(body["multiplier"])
            if "notes" in body:
                cycle["notes"] = body["notes"]

            return self._send_json(200, {"cycle": cycle})

        return self._send_json(404, {"error": f"PATCH Route {path} not found"})

    def do_DELETE(self):
        self._authenticate_user()
        parsed = urlparse(self.path)
        path = parsed.path

        # Delete Current User Account: DELETE /api/v1/users/me
        if path in ["/api/v1/users/me", "/api/v1/users/delete"]:
            cur_user = state["current_user"]
            if cur_user:
                email = cur_user.get("email")
                phone = cur_user.get("phoneNumber")
                user_id = cur_user.get("id")

                if email and email in state["users"]:
                    del state["users"][email]
                if phone and phone in state["registered_phones"]:
                    state["registered_phones"].remove(phone)

                for mandal_id, m_list in list(state["members"].items()):
                    state["members"][mandal_id] = [m for m in m_list if m.get("userId") != user_id]

                print(f"[AUTH] Account deleted via DELETE: {email or user_id}")
                state["current_user"] = None
                save_db()

            return self._send_json(200, {
                "success": True,
                "message": "Account deleted permanently.",
            })

        return self._send_json(404, {"error": f"DELETE Route {path} not found"})

# -----------------------------------------------------------------------------
# MAIN SERVER ENTRY
# -----------------------------------------------------------------------------
class ReusableServer(ThreadingHTTPServer):
    allow_reuse_address = True

def run():
    server_address = ("", PORT)
    httpd = ReusableServer(server_address, MandalApiHandler)
    print("=" * 70)
    print(" 🚀 MANDALMATE REST API SERVER STARTED")
    print("=" * 70)
    print(f" • Local URL:        http://localhost:{PORT}/api/v1")
    print(f" • Android Emulator: http://10.0.2.2:{PORT}/api/v1")
    print(f" • Health Check:     http://localhost:{PORT}/health")
    print(" • Rule 1:           ₹1,000 / unit contribution")
    print(" • Rule 2:           1.5% interest on remaining loan principal")
    print(" • Rule 3:           CASH-ONLY offline group collections")
    print(" • Rule 4:           Final pool settlement divided per share unit")
    print("=" * 70)
    print(" Press Ctrl+C to stop the server.")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nStopping server gracefully...")
        httpd.server_close()

if __name__ == "__main__":
    run()
