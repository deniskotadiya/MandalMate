#!/usr/bin/env python3
"""
MandalMate Backend REST API Server (Python 3)

Uses Neon PostgreSQL when DATABASE_URL is configured, or local db.json otherwise.
Run locally:
    python3 server.py
"""

from datetime import datetime, timedelta, timezone
import hashlib
import html
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
import random
import re
import secrets
import string
import time
from typing import Any, Dict, Optional, Tuple
from urllib.parse import parse_qs, urlparse
import uuid

from auth_utils import create_jwt, hash_password, verify_jwt, verify_password
from db import PostgresStore, create_store


def _load_dotenv() -> None:
    """Load key=value pairs from .env / backend/.env if present (no third-party deps)."""
    base_dir = os.path.dirname(__file__)
    for candidate in (os.path.join(base_dir, ".env"), os.path.join(base_dir, "..", ".env")):
        if not os.path.exists(candidate):
            continue
        try:
            with open(candidate, "r", encoding="utf-8") as f:
                for raw_line in f:
                    line = raw_line.strip()
                    if not line or line.startswith("#") or "=" not in line:
                        continue
                    key, val = line.split("=", 1)
                    key = key.strip()
                    val = val.strip().strip('"').strip("'")
                    if key:
                        os.environ.setdefault(key, val)
        except Exception:
            pass


def _utc_iso(dt: Optional[datetime] = None) -> str:
    now = dt or datetime.now(timezone.utc)
    return now.replace(tzinfo=None).isoformat() + "Z"


def _deterministic_id(prefix: str, seed: str) -> str:
    digest = hashlib.sha256(seed.encode("utf-8")).hexdigest()[:10]
    return f"{prefix}-{digest}"


def _public_user(user: Optional[Dict[str, Any]]) -> Optional[Dict[str, Any]]:
    if not user:
        return None
    return {
        "id": user["id"],
        "name": user.get("name", ""),
        "email": user.get("email", ""),
        "phoneNumber": user.get("phoneNumber", ""),
        "role": user.get("role", "MEMBER"),
    }


def _normalize_phone(phone: str) -> str:
    return (phone or "").replace(" ", "").replace("-", "").strip()


class MandalApiHandler(BaseHTTPRequestHandler):
    def log_message(self, format: str, *args: Any) -> None:
        if os.environ.get("MANDAL_QUIET_LOGS") == "1":
            return
        super().log_message(format, *args)

    @property
    def store(self):
        return self.server.store

    @property
    def jwt_secret(self) -> str:
        return self.server.jwt_secret

    def _current_user(self) -> Optional[Dict[str, Any]]:
        auth_header = self.headers.get("Authorization", "")
        if not auth_header.startswith("Bearer "):
            return None
        token = auth_header[7:].strip()
        uid = verify_jwt(token, self.jwt_secret)
        if not uid:
            return None
        return self.store.get_user_by_id(uid)

    def _require_user(self) -> Optional[Dict[str, Any]]:
        user = self._current_user()
        if not user:
            self._send_json(401, {"error": "Unauthorized"})
            return None
        return user

    def _require_mandal_member(
        self, mandal_id: str
    ) -> Optional[Tuple[Dict[str, Any], Dict[str, Any]]]:
        user = self._require_user()
        if not user:
            return None
        mandal = self.store.get_mandal(mandal_id)
        if not mandal:
            self._send_json(404, {"error": "Mandal not found"})
            return None
        members = self.store.list_members(mandal_id)
        is_member = mandal.get("creatorUserId") == user["id"] or any(
            m.get("userId") == user["id"] for m in members
        )
        if not is_member:
            self._send_json(403, {"error": "Forbidden: not a member of this Mandal."})
            return None
        return user, mandal

    def _require_mandal_admin(
        self, mandal_id: str
    ) -> Optional[Tuple[Dict[str, Any], Dict[str, Any]]]:
        ctx = self._require_mandal_member(mandal_id)
        if not ctx:
            return None
        user, mandal = ctx
        if mandal.get("creatorUserId") == user["id"]:
            return user, mandal
        members = self.store.list_members(mandal_id)
        is_admin = any(
            m.get("userId") == user["id"] and m.get("role") == "ADMIN"
            for m in members
        )
        if not is_admin:
            self._send_json(403, {"error": "Forbidden: Mandal Admin access required."})
            return None
        return user, mandal

    @staticmethod
    def _parse_int(value: Any, default: int, minimum: Optional[int] = None) -> int:
        if value is None:
            parsed = default
        elif isinstance(value, bool):
            raise ValueError("Boolean is not a valid integer")
        else:
            parsed = int(value)
        if minimum is not None and parsed < minimum:
            raise ValueError(f"Value must be >= {minimum}")
        return parsed

    @staticmethod
    def _parse_float(
        value: Any, default: float, minimum: Optional[float] = None
    ) -> float:
        if value is None:
            parsed = default
        elif isinstance(value, bool):
            raise ValueError("Boolean is not a valid number")
        else:
            parsed = float(value)
        if minimum is not None and parsed < minimum:
            raise ValueError(f"Value must be >= {minimum}")
        return parsed

    def _send_cors_headers(self) -> None:
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, PATCH, PUT, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept")

    def do_OPTIONS(self) -> None:
        self.send_response(204)
        self._send_cors_headers()
        self.end_headers()

    def _send_json(self, status_code: int, data: Dict[str, Any]) -> None:
        payload = json.dumps(data).encode("utf-8")
        self.send_response(status_code)
        self._send_cors_headers()
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def _send_html(self, status_code: int, content: str) -> None:
        payload = content.encode("utf-8")
        self.send_response(status_code)
        self._send_cors_headers()
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def _parse_body(self) -> Optional[Dict[str, Any]]:
        try:
            content_length = int(self.headers.get("Content-Length", 0))
        except ValueError:
            self._send_json(400, {"error": "Invalid Content-Length header."})
            return None
        if content_length <= 0:
            return {}
        try:
            raw = self.rfile.read(content_length).decode("utf-8")
            parsed = json.loads(raw)
        except Exception:
            self._send_json(400, {"error": "Invalid JSON request body."})
            return None
        if not isinstance(parsed, dict):
            self._send_json(400, {"error": "JSON body must be an object."})
            return None
        return parsed

    def _issue_auth_response(
        self, status_code: int, user: Dict[str, Any]
    ) -> None:
        token = create_jwt(user["id"], self.jwt_secret)
        self._send_json(
            status_code,
            {
                "success": True,
                "token": token,
                "user": _public_user(user),
            },
        )

    # -------------------------------------------------------------------------
    # GET ROUTES
    # -------------------------------------------------------------------------
    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path

        if path in ("/", "/health"):
            storage_kind = (
                "postgresql" if isinstance(self.store, PostgresStore) else "json"
            )
            return self._send_json(
                200,
                {
                    "status": "online",
                    "name": "MandalMate API Server",
                    "version": "2.0.0",
                    "storage": storage_kind,
                    "businessRules": {
                        "baseAmount": "₹1,000 / unit",
                        "interest": "1.5% monthly on remaining principal only",
                        "paymentMode": "Strictly CASH (Offline meetings)",
                    },
                },
            )

        if path == "/api/v1/users/me":
            return self._send_json(200, {"user": _public_user(self._current_user())})

        if path == "/join":
            query = parse_qs(parsed.query)
            code = query.get("code", [""])[0].strip().upper()
            target = self.store.get_mandal_by_code(code)
            m_name = html.escape(target["name"] if target else "Bachat Mandal")
            safe_code = html.escape(code)
            unit_amt = f"₹{target['baseUnitAmount']:,.0f}" if target else "₹1,000"
            return self._send_html(
                200,
                f"""<!DOCTYPE html>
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
    .btn {{ display: block; width: 100%; box-sizing: border-box; background: #0E3B2E; color: #fff; text-decoration: none; padding: 14px; border-radius: 12px; font-weight: 600; font-size: 16px; margin-bottom: 12px; }}
    .btn-sec {{ background: #F3F4F6; color: #374151; border: 1px solid #D1D5DB; }}
  </style>
</head>
<body>
  <div class="card">
    <div class="logo">👥</div>
    <h1>{m_name}</h1>
    <div class="sub">બચત મંડળ આમંત્રણ (Mandal Invitation)</div>
    <div class="info-pill">{unit_amt} / મહિને પ્રતિ નામ</div>
    <div class="code-box">{safe_code}</div>
    <a class="btn" href="mandalmate://join?code={safe_code}">Open in MandalMate App</a>
    <a class="btn btn-sec" href="https://play.google.com/store/apps/details?id=com.mandalmate.app">Get on Google Play Store</a>
    <a class="btn btn-sec" href="https://apps.apple.com/app/mandalmate/id674000000">Get on App Store</a>
  </div>
  <script>
    if (/Android|iPhone|iPad/i.test(navigator.userAgent)) {{
      setTimeout(function() {{ window.location.href = "mandalmate://join?code={safe_code}"; }}, 300);
    }}
  </script>
</body>
</html>""",
            )

        if path == "/api/v1/mandals/preview":
            query = parse_qs(parsed.query)
            code = query.get("code", [""])[0].strip().upper()
            target = self.store.get_mandal_by_code(code)
            if not target:
                return self._send_json(404, {"error": f"Mandal not found with invite code '{code}'"})
            return self._send_json(
                200,
                {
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
                },
            )

        if path == "/api/v1/mandals":
            user = self._current_user()
            if not user:
                return self._send_json(200, {"mandals": []})
            return self._send_json(200, {"mandals": self.store.list_user_mandals(user["id"])})

        if path == "/api/v1/users/me/join-requests":
            user = self._current_user()
            if not user:
                return self._send_json(200, {"requests": []})
            return self._send_json(
                200, {"requests": self.store.list_join_requests_by_user(user["id"])}
            )

        m = re.match(r"^/api/v1/mandals/([^/]+)$", path)
        if m:
            ctx = self._require_mandal_member(m.group(1))
            if not ctx:
                return
            return self._send_json(200, {"mandal": ctx[1]})

        m = re.match(r"^/api/v1/mandals/([^/]+)/members$", path)
        if m:
            ctx = self._require_mandal_member(m.group(1))
            if not ctx:
                return
            return self._send_json(200, {"members": self.store.list_members(m.group(1))})

        m = re.match(r"^/api/v1/mandals/([^/]+)/cycles/current$", path)
        if m:
            mandal_id = m.group(1)
            ctx = self._require_mandal_member(mandal_id)
            if not ctx:
                return
            cycle = self.store.get_current_cycle(mandal_id)
            if cycle:
                return self._send_json(200, {"cycle": cycle})
            now = datetime.now(timezone.utc)
            new_cycle = {
                "id": f"cycle-{mandal_id}-1",
                "mandalId": mandal_id,
                "cycleNumber": 1,
                "year": now.year,
                "month": now.month,
                "meetingDate": _utc_iso(now),
                "scheduledDate": _utc_iso(now),
                "multiplier": 1,
                "status": "OPEN",
                "totalExpected": 25000.0,
                "totalCollected": 0.0,
                "notes": "Standard monthly collection",
            }
            self.store.save_cycle(new_cycle)
            return self._send_json(200, {"cycle": new_cycle})

        m = re.match(r"^/api/v1/mandals/([^/]+)/cycles/([^/]+)/payments$", path)
        if m:
            ctx = self._require_mandal_member(m.group(1))
            if not ctx:
                return
            return self._send_json(200, {"payments": self.store.list_payments(m.group(2))})

        m = re.match(r"^/api/v1/mandals/([^/]+)/loans$", path)
        if m:
            ctx = self._require_mandal_member(m.group(1))
            if not ctx:
                return
            return self._send_json(200, {"loans": self.store.list_loans(m.group(1))})

        m = re.match(r"^/api/v1/mandals/([^/]+)/my-dues$", path)
        if m:
            ctx = self._require_mandal_member(m.group(1))
            if not ctx:
                return
            return self._handle_my_dues(m.group(1), ctx[0], ctx[1])

        m = re.match(r"^/api/v1/mandals/([^/]+)/settlement-preview$", path)
        if m:
            ctx = self._require_mandal_member(m.group(1))
            if not ctx:
                return
            return self._handle_settlement_preview(m.group(1), ctx[1])

        m = re.match(r"^/api/v1/mandals/([^/]+)/join-requests$", path)
        if m:
            ctx = self._require_mandal_admin(m.group(1))
            if not ctx:
                return
            return self._send_json(
                200, {"requests": self.store.list_join_requests_by_mandal(m.group(1))}
            )

        return self._send_json(404, {"error": f"Route {path} not found"})

    def _handle_my_dues(
        self, mandal_id: str, user: Dict[str, Any], mandal: Dict[str, Any]
    ) -> None:
        base_amount = mandal["baseUnitAmount"] if mandal else 1000.0
        cycle = self.store.get_current_cycle(mandal_id) or {}
        multiplier = cycle.get("multiplier", 1)

        members = self.store.list_members(mandal_id)
        current_member = next((x for x in members if x["userId"] == user["id"]), None)
        units = current_member["unitsCount"] if current_member else 0

        all_loans = self.store.list_loans(mandal_id)
        user_loans = (
            [l for l in all_loans if l["memberId"] == current_member["id"]]
            if current_member
            else []
        )

        current_cycle_num = cycle.get("cycleNumber", 1) if cycle else 1
        chargeable_loans = [
            l
            for l in user_loans
            if l.get("status", "ACTIVE") == "ACTIVE"
            and not (
                l.get("deductUpfrontInterest", True)
                and l.get("disbursedCycleNumber") == current_cycle_num
            )
        ]
        total_interest = sum(
            l["remainingPrincipal"] * (l["monthlyInterestRate"] / 100.0)
            for l in chargeable_loans
        )
        contribution = units * base_amount * multiplier

        member_payments = []
        if current_member:
            member_payments = self.store.list_member_payments(
                mandal_id, current_member["id"]
            )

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
            "activeLoans": [l for l in user_loans if l.get("status", "ACTIVE") == "ACTIVE"],
            "paymentHistory": member_payments,
            "nextMeetingDate": cycle.get("scheduledDate", "2026-12-10T00:00:00.000Z"),
            "meetingNotice": cycle.get("notes"),
            "isDoubleMonth": multiplier >= 2,
            "hasPaidThisMonth": False,
        }
        return self._send_json(200, {"dues": dues})

    def _handle_settlement_preview(
        self, mandal_id: str, mandal: Dict[str, Any]
    ) -> None:
        members = self.store.list_members(mandal_id)
        total_units = sum(mem["unitsCount"] for mem in members) or mandal["totalUnits"] or 1
        total_contrib = float(mandal["totalPoolCollected"])
        total_interest = float(mandal["totalInterestEarned"])
        grand_total = total_contrib + total_interest
        dividend_per_unit = grand_total / float(total_units)

        payouts = []
        for mem in members:
            units = int(mem["unitsCount"])
            gross = units * dividend_per_unit
            unpaid_loan = float(mem.get("activeLoanPrincipal", 0.0))
            net = max(0.0, gross - unpaid_loan)
            capital_contributed = units * float(mandal["baseUnitAmount"])
            payouts.append(
                {
                    "memberId": mem["id"],
                    "memberName": mem["name"],
                    "unitsCount": units,
                    "totalCapitalContributed": capital_contributed,
                    "grossDividendShare": gross,
                    "unpaidLoanPrincipal": unpaid_loan,
                    "netPayout": net,
                }
            )

        settlement = {
            "mandalId": mandal_id,
            "mandalName": mandal["name"],
            "totalContributionsCollected": total_contrib,
            "totalInterestEarned": total_interest,
            "totalExpenses": 0.0,
            "netPoolBalance": grand_total,
            "totalActiveUnits": int(total_units),
            "dividendPerUnit": dividend_per_unit,
            "payouts": payouts,
        }
        return self._send_json(200, {"settlement": settlement})

    # -------------------------------------------------------------------------
    # POST, PATCH, DELETE ROUTES
    # -------------------------------------------------------------------------
    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path
        body = self._parse_body()
        if body is None:
            return

        if path == "/api/v1/auth/signup":
            return self._handle_signup(body)
        if path == "/api/v1/auth/signin":
            return self._handle_signin(body)
        if path == "/api/v1/auth/forgot-password":
            return self._handle_forgot_password(body)
        if path == "/api/v1/auth/apple":
            return self._handle_oauth(body, provider="apple")
        if path == "/api/v1/auth/google":
            return self._handle_oauth(body, provider="google")
        if path == "/api/v1/auth/resend-verification-email":
            email = body.get("email", "").strip().lower()
            return self._send_json(
                200,
                {
                    "success": True,
                    "message": f"Verification email has been resent to {email}.",
                },
            )
        if path == "/api/v1/auth/request-otp":
            return self._handle_request_otp(body)
        if path == "/api/v1/auth/verify-otp":
            return self._handle_verify_otp(body)
        if path == "/api/v1/users/check-phone":
            phone = body.get("phoneNumber", "").strip()
            return self._send_json(
                200, {"isRegistered": self.store.is_phone_registered(phone)}
            )
        if path == "/api/v1/users/change-phone/request-otp":
            user = self._require_user()
            if not user:
                return
            new_phone = (body.get("newPhoneNumber") or "").strip()
            digits = re.sub(r"\D", "", new_phone)
            local_digits = digits[-10:] if len(digits) >= 10 else digits
            if len(local_digits) != 10:
                return self._send_json(400, {"error": "Invalid phone number."})
            dev_otp = os.environ.get("ALLOW_DEV_OTP") == "1" or not isinstance(
                self.store, PostgresStore
            )
            otp_code = (
                "123456" if dev_otp else f"{secrets.randbelow(900000) + 100000}"
            )
            self.store.save_otp(f"chg:{user['id']}:{local_digits}", otp_code, time.time())
            resp = {"success": True, "message": f"Verification code sent to {new_phone}"}
            if dev_otp:
                resp["otp"] = otp_code
            return self._send_json(200, resp)
        if path == "/api/v1/users/change-phone/verify":
            user = self._require_user()
            if not user:
                return
            new_phone = (body.get("newPhoneNumber") or "").strip()
            entered_otp = str(body.get("otp", "")).strip()
            digits = re.sub(r"\D", "", new_phone)
            local_digits = digits[-10:] if len(digits) >= 10 else digits
            otp_key = f"chg:{user['id']}:{local_digits}"
            otp_record = self.store.pop_otp(otp_key)
            if not otp_record or (time.time() - otp_record["createdAt"] > 300):
                return self._send_json(
                    400, {"error": "OTP expired or not found. Please request a new OTP."}
                )
            if otp_record["otp"] != entered_otp:
                self.store.save_otp(otp_key, otp_record["otp"], otp_record["createdAt"])
                return self._send_json(400, {"error": "Incorrect OTP code."})
            user["phoneNumber"] = new_phone
            self.store.upsert_user(user)
            self.store.register_phone(new_phone)
            return self._send_json(200, {"user": _public_user(user)})
        if path == "/api/v1/users/me/complete-profile":
            return self._handle_complete_profile(body)
        if path == "/api/v1/users/me/update-profile":
            return self._handle_update_profile(body)
        if path in ("/api/v1/users/me/delete", "/api/v1/users/delete"):
            user = self._require_user()
            if not user:
                return
            self.store.delete_user(user["id"])
            return self._send_json(
                200, {"success": True, "message": "Account deleted permanently."}
            )
        if path == "/api/v1/mandals":
            return self._handle_create_mandal(body)
        if path == "/api/v1/mandals/join-by-code":
            return self._handle_join_by_code(body)

        m = re.match(r"^/api/v1/mandals/([^/]+)/members$", path)
        if m:
            return self._handle_add_member(m.group(1), body, allow_loan=False)

        m = re.match(r"^/api/v1/mandals/([^/]+)/members/add-existing$", path)
        if m:
            return self._handle_add_member(m.group(1), body, allow_loan=True)

        m = re.match(r"^/api/v1/mandals/([^/]+)/join-requests/([^/]+)/respond$", path)
        if m:
            return self._handle_respond_join_request(m.group(1), m.group(2), body)

        m = re.match(r"^/api/v1/mandals/([^/]+)/cycles/([^/]+)/record-payment$", path)
        if m:
            return self._handle_record_payment(m.group(1), m.group(2), body)

        m = re.match(r"^/api/v1/mandals/([^/]+)/loans/disburse$", path)
        if m:
            return self._handle_disburse_loan(m.group(1), body)

        m = re.match(r"^/api/v1/mandals/([^/]+)/loans/([^/]+)/repay$", path)
        if m:
            return self._handle_repay_loan(m.group(1), m.group(2), body)

        return self._send_json(404, {"error": f"POST Route {path} not found"})

    def do_PATCH(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path
        body = self._parse_body()
        if body is None:
            return

        m = re.match(r"^/api/v1/mandals/([^/]+)/cycles/([^/]+)/reschedule$", path)
        if m:
            mandal_id = m.group(1)
            ctx = self._require_mandal_admin(mandal_id)
            if not ctx:
                return
            cycle = self.store.get_current_cycle(mandal_id)
            if not cycle:
                return self._send_json(404, {"error": "Cycle not found"})
            if "newMeetingDate" in body and body["newMeetingDate"]:
                cycle["meetingDate"] = body["newMeetingDate"]
                cycle["scheduledDate"] = body["newMeetingDate"]
            if "multiplier" in body:
                try:
                    cycle["multiplier"] = self._parse_int(body["multiplier"], 1, minimum=1)
                except ValueError:
                    return self._send_json(400, {"error": "Invalid multiplier value."})
            if "notes" in body:
                cycle["notes"] = body["notes"]
            self.store.save_cycle(cycle)
            return self._send_json(200, {"cycle": cycle})

        return self._send_json(404, {"error": f"PATCH Route {path} not found"})

    def do_DELETE(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path

        if path in ("/api/v1/users/me", "/api/v1/users/delete"):
            user = self._current_user()
            if user:
                self.store.delete_user(user["id"])
            return self._send_json(
                200, {"success": True, "message": "Account deleted permanently."}
            )

        return self._send_json(404, {"error": f"DELETE Route {path} not found"})

    # -------------------------------------------------------------------------
    # HANDLER HELPERS
    # -------------------------------------------------------------------------
    def _handle_signup(self, body: Dict[str, Any]) -> None:
        name = (body.get("name") or "").strip()
        email = (body.get("email") or "").strip().lower()
        password = (body.get("password") or "").strip()

        if not name:
            return self._send_json(400, {"error": "Please enter your full name."})
        if not email or "@" not in email:
            return self._send_json(400, {"error": "Please enter a valid email address."})
        if len(password) < 6:
            return self._send_json(400, {"error": "Password must be at least 6 characters long."})
        if self.store.get_user_by_email(email):
            return self._send_json(
                400, {"error": "An account with this email already exists. Please sign in."}
            )

        user = {
            "id": _deterministic_id("user", email),
            "name": name,
            "email": email,
            "password": hash_password(password),
            "phoneNumber": "",
            "role": "MEMBER",
        }
        self.store.upsert_user(user)
        return self._issue_auth_response(201, user)

    def _handle_signin(self, body: Dict[str, Any]) -> None:
        email = (body.get("email") or "").strip().lower()
        password = (body.get("password") or "").strip()

        if not email or "@" not in email:
            return self._send_json(400, {"error": "Please enter your email address."})
        if not password:
            return self._send_json(400, {"error": "Please enter your password."})

        user_record = self.store.get_user_by_email(email)
        if not user_record:
            return self._send_json(
                401, {"error": f"No account found for {email}. Please Sign Up first."}
            )
        if not verify_password(password, user_record.get("password", "")):
            return self._send_json(
                401, {"error": "Incorrect password. Please try again or use Forgot Password."}
            )
        return self._issue_auth_response(200, user_record)

    def _handle_forgot_password(self, body: Dict[str, Any]) -> None:
        email = (body.get("email") or "").strip().lower()
        if not email or "@" not in email:
            return self._send_json(400, {"error": "Please enter a valid email address."})
        if not self.store.get_user_by_email(email):
            return self._send_json(404, {"error": f"No account found matching {email}."})
        return self._send_json(
            200,
            {
                "success": True,
                "message": f"Password reset instructions have been sent to {email}. Please check your inbox.",
            },
        )

    def _handle_oauth(self, body: Dict[str, Any], provider: str) -> None:
        email = (body.get("email") or "").strip().lower()
        default_name = "Apple User" if provider == "apple" else "Google User"
        name = (body.get("name") or "").strip() or default_name
        provider_id = (
            body.get("appleUserId" if provider == "apple" else "googleId") or ""
        ).strip()

        if provider == "apple" and not email and provider_id:
            email = f"apple_{provider_id}@privaterelay.appleid.com"
        if provider == "google" and not email:
            return self._send_json(400, {"error": "Email is required for Google Sign-In."})

        user_record = self.store.get_user_by_email(email)
        if not user_record:
            user_record = {
                "id": _deterministic_id(f"user-{provider}", email or provider_id),
                "name": name,
                "email": email,
                "phoneNumber": "",
                "role": "MEMBER",
                "authProvider": provider,
            }
            self.store.upsert_user(user_record)
        return self._issue_auth_response(200, user_record)

    def _handle_request_otp(self, body: Dict[str, Any]) -> None:
        phone = (body.get("phoneNumber") or "").strip()
        digits = re.sub(r"\D", "", phone)
        local_digits = digits[-10:] if len(digits) >= 10 else digits
        is_dummy = len(set(local_digits)) <= 1 or local_digits in (
            "1234567890",
            "0123456789",
        )
        is_valid_pattern = bool(re.match(r"^[6-9]\d{9}$", local_digits))

        matching_member = self.store.find_member_by_phone(phone)
        is_known = (
            self.store.is_phone_registered(phone)
            or local_digits == "9999988888"
            or matching_member is not None
        )

        if (
            (is_dummy and not is_known)
            or (not is_valid_pattern and not is_known)
            or len(local_digits) != 10
        ):
            return self._send_json(
                400,
                {
                    "error": f"Invalid mobile number ({phone}). Please enter a valid 10-digit mobile number starting with 6, 7, 8, or 9."
                },
            )

        user_id = (
            matching_member["userId"]
            if matching_member
            else f"user-{local_digits[-6:] if len(local_digits) >= 6 else 'guest'}"
        )
        user = self.store.get_user_by_id(user_id) or {
            "id": user_id,
            "phoneNumber": phone,
            "name": matching_member["name"]
            if matching_member
            else f"Member {local_digits[-4:]}".strip(),
            "email": "",
            "role": "MEMBER",
        }

        dev_otp = os.environ.get("ALLOW_DEV_OTP") == "1" or not isinstance(
            self.store, PostgresStore
        )
        otp_code = "123456" if dev_otp else f"{secrets.randbelow(900000) + 100000}"
        self.store.save_otp(local_digits, otp_code, time.time())
        resp = {
            "success": True,
            "message": "OTP sent successfully to " + phone,
            "user": _public_user(user),
        }
        if dev_otp:
            resp["otp"] = otp_code
        return self._send_json(200, resp)

    def _handle_verify_otp(self, body: Dict[str, Any]) -> None:
        phone = (body.get("phoneNumber") or "").strip()
        digits = re.sub(r"\D", "", phone)
        local_digits = digits[-10:] if len(digits) >= 10 else digits
        entered_otp = str(body.get("otp", "")).strip()

        otp_record = self.store.pop_otp(local_digits)
        if not otp_record or (time.time() - otp_record["createdAt"] > 300):
            return self._send_json(
                400,
                {
                    "error": "No OTP session found for this number or it has expired. Please request a new OTP."
                },
            )
        if otp_record["otp"] != entered_otp:
            self.store.save_otp(local_digits, otp_record["otp"], otp_record["createdAt"])
            return self._send_json(
                400,
                {
                    "error": "Incorrect OTP code. Please enter the correct 6-digit verification code."
                },
            )

        matching_member = self.store.find_member_by_phone(phone)
        user_id = (
            matching_member["userId"]
            if matching_member
            else f"user-{local_digits[-6:] if len(local_digits) >= 6 else 'guest'}"
        )
        existing = self.store.get_user_by_id(user_id)
        user = existing or {
            "id": user_id,
            "phoneNumber": phone,
            "name": matching_member["name"]
            if matching_member
            else f"Member {local_digits[-4:]}".strip(),
            "email": "",
            "role": "MEMBER",
        }
        self.store.upsert_user(user)
        self.store.register_phone(phone)
        token = create_jwt(user["id"], self.jwt_secret)
        return self._send_json(200, {"token": token, "user": _public_user(user)})

    def _handle_complete_profile(self, body: Dict[str, Any]) -> None:
        user = self._require_user()
        if not user:
            return
        phone = (body.get("phoneNumber") or "").strip()
        name = (body.get("name") or "").strip()
        clean_digits = re.sub(r"[^\d]", "", phone)
        if len(clean_digits) == 12 and clean_digits.startswith("91"):
            clean_digits = clean_digits[2:]
        if len(clean_digits) != 10 or clean_digits[0] not in "6789":
            return self._send_json(
                400,
                {"error": "Please enter a valid 10-digit mobile number (e.g. 98765 43210)."},
            )
        formatted_phone = f"+91 {clean_digits[:5]} {clean_digits[5:]}"
        user["phoneNumber"] = formatted_phone
        if name:
            user["name"] = name
        self.store.upsert_user(user)
        self.store.register_phone(formatted_phone)
        return self._send_json(
            200,
            {
                "success": True,
                "message": "Profile updated successfully.",
                "user": _public_user(user),
            },
        )

    def _handle_update_profile(self, body: Dict[str, Any]) -> None:
        user = self._require_user()
        if not user:
            return
        name = (body.get("name") or "").strip()
        if not name:
            return self._send_json(400, {"error": "Name cannot be empty."})
        user["name"] = name
        self.store.upsert_user(user)
        self.store.update_member_name_for_user(
            user["id"], user.get("phoneNumber", ""), name
        )
        return self._send_json(
            200,
            {
                "success": True,
                "message": "Profile name updated successfully.",
                "user": _public_user(user),
            },
        )

    def _handle_create_mandal(self, body: Dict[str, Any]) -> None:
        user = self._require_user()
        if not user:
            return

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
        existing_members = body.get("existingMembers", []) or []

        new_id = f"mandal-{uuid.uuid4().hex[:10]}"
        code = "MM-" + "".join(random.choices(string.ascii_uppercase + string.digits, k=5))
        now_iso = _utc_iso()

        total_units = admin_units
        member_count = 1
        total_active_loans = 0.0

        members_list = [
            {
                "id": f"mem-{new_id}-{uuid.uuid4().hex[:6]}",
                "mandalId": new_id,
                "userId": user["id"],
                "name": f"{user['name']} (Admin)",
                "phoneNumber": user.get("phoneNumber", ""),
                "unitsCount": admin_units,
                "role": "ADMIN",
                "joinedAt": started_at or now_iso,
                "activeLoanPrincipal": 0.0,
            }
        ]
        loans_list = []

        for i, em in enumerate(existing_members):
            m_name = (em.get("name") or "").strip()
            if not m_name:
                continue
            m_phone = (em.get("phoneNumber") or "").strip()
            m_units = int(em.get("unitsCount", 1))
            m_loan = float(em.get("activeLoanPrincipal", 0.0))
            mem_id = f"mem-{new_id}-{uuid.uuid4().hex[:6]}"
            members_list.append(
                {
                    "id": mem_id,
                    "mandalId": new_id,
                    "userId": f"user-ext-{new_id}-{i}",
                    "name": m_name,
                    "phoneNumber": m_phone,
                    "unitsCount": m_units,
                    "role": "MEMBER",
                    "joinedAt": started_at or now_iso,
                    "activeLoanPrincipal": m_loan,
                }
            )
            total_units += m_units
            member_count += 1
            if m_loan > 0:
                total_active_loans += m_loan
                loans_list.append(
                    {
                        "id": f"loan-{new_id}-{uuid.uuid4().hex[:6]}",
                        "mandalId": new_id,
                        "memberId": mem_id,
                        "memberName": m_name,
                        "originalPrincipal": m_loan,
                        "remainingPrincipal": m_loan,
                        "monthlyInterestRate": rate,
                        "disbursedDate": started_at or now_iso,
                        "deductUpfrontInterest": True,
                        "upfrontInterestDeducted": 0.0,
                        "netDisbursedAmount": m_loan,
                        "disbursedCycleNumber": cycle_number,
                        "status": "ACTIVE",
                    }
                )

        mandal = {
            "id": new_id,
            "name": name,
            "creatorUserId": user["id"],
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
        now = datetime.now(timezone.utc)
        meeting_date = _utc_iso(now + timedelta(days=15))
        cycle = {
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
        self.store.create_mandal(mandal, members_list, loans_list, cycle)
        return self._send_json(201, {"mandal": mandal})

    def _handle_add_member(
        self, mandal_id: str, body: Dict[str, Any], allow_loan: bool
    ) -> None:
        ctx = self._require_mandal_admin(mandal_id)
        if not ctx:
            return
        target = ctx[1]

        name = (body.get("name") or "").strip()
        if not name:
            return self._send_json(400, {"error": "Member name is required."})

        phone = (body.get("phoneNumber") or "").strip()
        try:
            units = self._parse_int(body.get("unitsCount"), 1, minimum=1)
            loan = (
                self._parse_float(body.get("activeLoanPrincipal"), 0.0, minimum=0.0)
                if allow_loan
                else 0.0
            )
            loan_rate = self._parse_float(
                body.get("monthlyInterestRate"),
                float(target.get("monthlyInterestRate", 1.5)),
                minimum=0.0,
            )
        except ValueError as err:
            return self._send_json(400, {"error": f"Invalid member input: {err}"})
        role = (body.get("role") or "MEMBER").strip().upper()

        mem_id = f"mem-{mandal_id}-{uuid.uuid4().hex[:6]}"
        now_iso = _utc_iso()
        new_mem = {
            "id": mem_id,
            "mandalId": mandal_id,
            "userId": f"user-ext-{mandal_id}-{uuid.uuid4().hex[:6]}",
            "name": name,
            "phoneNumber": phone,
            "unitsCount": units,
            "role": role,
            "joinedAt": now_iso,
            "activeLoanPrincipal": loan,
        }
        self.store.add_member(new_mem)
        target["totalUnits"] = int(target.get("totalUnits", 0)) + units
        target["memberCount"] = int(target.get("memberCount", 0)) + 1

        if loan > 0:
            target["totalActiveLoans"] = float(target.get("totalActiveLoans", 0.0)) + loan
            self.store.add_loan(
                {
                    "id": f"loan-{mandal_id}-{uuid.uuid4().hex[:6]}",
                    "mandalId": mandal_id,
                    "memberId": mem_id,
                    "memberName": name,
                    "originalPrincipal": loan,
                    "remainingPrincipal": loan,
                    "monthlyInterestRate": loan_rate,
                    "disbursedDate": now_iso,
                    "deductUpfrontInterest": True,
                    "upfrontInterestDeducted": 0.0,
                    "netDisbursedAmount": loan,
                    "disbursedCycleNumber": target.get("currentCycleNumber", 1),
                    "status": "ACTIVE",
                }
            )

        self.store.update_mandal(target)
        return self._send_json(201, {"member": new_mem, "mandal": target})

    def _handle_join_by_code(self, body: Dict[str, Any]) -> None:
        user = self._require_user()
        if not user:
            return
        code = (body.get("inviteCode") or "").upper().strip()
        units = int(body.get("unitsCount", 1))
        target = self.store.get_mandal_by_code(code)
        if not target:
            return self._send_json(
                404,
                {
                    "error": f"Invalid invite code '{code}'. Please check with your Mandal Admin."
                },
            )

        m_id = target["id"]
        user_id = user["id"]
        user_name = user.get("name", "Member")
        user_email = user.get("email", "")

        members = self.store.list_members(m_id)
        if any(m["userId"] == user_id for m in members):
            return self._send_json(
                200,
                {
                    "status": "ALREADY_MEMBER",
                    "message": f"You are already an active member of '{target['name']}'.",
                    "mandal": target,
                },
            )

        pending = self.store.find_join_request(m_id, user_id, "PENDING")
        if pending:
            return self._send_json(
                200,
                {
                    "status": "ALREADY_REQUESTED",
                    "message": f"Your request to join '{target['name']}' is already pending Admin approval.",
                    "request": pending,
                    "mandal": target,
                },
            )

        rejected = self.store.find_join_request(m_id, user_id, "REJECTED")
        if rejected:
            rejected["status"] = "PENDING"
            rejected["unitsCount"] = units
            rejected["createdAt"] = _utc_iso()
            self.store.upsert_join_request(rejected)
            return self._send_json(
                200,
                {
                    "status": "PENDING",
                    "message": f"Join request resent to '{target['name']}' Admin for approval.",
                    "request": rejected,
                    "mandal": target,
                },
            )

        new_req = {
            "id": f"req-{uuid.uuid4().hex[:10]}",
            "mandalId": m_id,
            "mandalName": target["name"],
            "userId": user_id,
            "userName": user_name,
            "userEmail": user_email,
            "unitsCount": units,
            "status": "PENDING",
            "createdAt": _utc_iso(),
        }
        self.store.upsert_join_request(new_req)
        return self._send_json(
            201,
            {
                "status": "PENDING",
                "message": f"Join request sent to '{target['name']}' Admin successfully! You will be added once approved.",
                "request": new_req,
                "mandal": target,
            },
        )

    def _handle_respond_join_request(
        self, mandal_id: str, request_id: str, body: Dict[str, Any]
    ) -> None:
        ctx = self._require_mandal_admin(mandal_id)
        if not ctx:
            return
        mandal = ctx[1]
        action = (body.get("action") or "ACCEPT").upper().strip()
        units_override = body.get("unitsCount")
        req = self.store.get_join_request(request_id)
        if not req or req.get("mandalId") != mandal_id:
            return self._send_json(404, {"error": "Join request not found."})
        if req.get("status") != "PENDING":
            return self._send_json(
                409, {"error": f"Join request already {req.get('status')}."}
            )

        if action == "ACCEPT":
            try:
                approved_units = self._parse_int(
                    units_override, int(req["unitsCount"]), minimum=1
                )
            except ValueError as err:
                return self._send_json(400, {"error": f"Invalid unitsCount: {err}"})
            req["status"] = "ACCEPTED"
            req["unitsCount"] = approved_units
            self.store.upsert_join_request(req)

            new_mem = {
                "id": f"mem-{mandal_id}-{uuid.uuid4().hex[:6]}",
                "mandalId": mandal_id,
                "userId": req["userId"],
                "name": req["userName"],
                "phoneNumber": req.get("userEmail", ""),
                "unitsCount": approved_units,
                "role": "MEMBER",
                "joinedAt": _utc_iso(),
                "activeLoanPrincipal": 0.0,
            }
            self.store.add_member(new_mem)

            mandal["totalUnits"] += approved_units
            mandal["memberCount"] += 1
            self.store.update_mandal(mandal)

            return self._send_json(
                200,
                {
                    "success": True,
                    "message": f"Approved {req['userName']} with {approved_units} unit(s). They are now an active member!",
                    "request": req,
                },
            )

        req["status"] = "REJECTED"
        self.store.upsert_join_request(req)
        return self._send_json(
            200,
            {
                "success": True,
                "message": f"Join request for {req['userName']} has been rejected.",
                "request": req,
            },
        )

    def _handle_record_payment(
        self, mandal_id: str, cycle_id: str, body: Dict[str, Any]
    ) -> None:
        ctx = self._require_mandal_admin(mandal_id)
        if not ctx:
            return
        mandal = ctx[1]
        mem_id = body.get("memberId")
        try:
            contrib = self._parse_float(body.get("contributionAmount"), 0.0, minimum=0.0)
            interest = self._parse_float(body.get("loanInterestAmount"), 0.0, minimum=0.0)
            principal = self._parse_float(body.get("loanPrincipalRepaid"), 0.0, minimum=0.0)
        except ValueError as err:
            return self._send_json(400, {"error": f"Invalid payment amount: {err}"})
        remarks = body.get("remarks", "Cash payment")

        mandal["totalPoolCollected"] += contrib
        mandal["totalInterestEarned"] += interest
        mandal["totalActiveLoans"] = max(0.0, mandal["totalActiveLoans"] - principal)
        self.store.update_mandal(mandal)

        members = self.store.list_members(mandal_id)
        mem = next((x for x in members if x["id"] == mem_id), None)
        if mem and principal > 0:
            mem["activeLoanPrincipal"] = max(0.0, mem["activeLoanPrincipal"] - principal)
            self.store.update_member(mem)
            # Apply principal repayment across member's active loans
            rem_to_apply = principal
            for loan in self.store.list_loans(mandal_id):
                if (
                    loan.get("memberId") == mem_id
                    and loan.get("status") == "ACTIVE"
                    and rem_to_apply > 0
                ):
                    cur_rem = float(loan["remainingPrincipal"])
                    deduct = min(cur_rem, rem_to_apply)
                    loan["remainingPrincipal"] = max(0.0, cur_rem - deduct)
                    if loan["remainingPrincipal"] == 0:
                        loan["status"] = "CLOSED"
                    self.store.update_loan(loan)
                    rem_to_apply -= deduct

        paid_at = _utc_iso()
        payment = {
            "id": f"pay-{uuid.uuid4().hex[:10]}",
            "mandalId": mandal_id,
            "cycleId": cycle_id,
            "memberId": mem_id or "",
            "memberName": mem["name"] if mem else "Member",
            "contributionAmount": contrib,
            "loanInterestAmount": interest,
            "loanPrincipalRepaid": principal,
            "paymentMode": "CASH",
            "paidAt": paid_at,
            "recordedAt": paid_at,
            "status": "CONFIRMED",
            "remarks": remarks,
        }
        saved_payment = self.store.add_payment(payment)

        cycle = self.store.get_current_cycle(mandal_id)
        if cycle:
            cycle["totalCollected"] += contrib + interest
            self.store.save_cycle(cycle)

        return self._send_json(201, {"payment": saved_payment})

    def _handle_disburse_loan(self, mandal_id: str, body: Dict[str, Any]) -> None:
        ctx = self._require_mandal_admin(mandal_id)
        if not ctx:
            return
        mandal = ctx[1]
        mem_id = body.get("memberId")
        try:
            amount = self._parse_float(body.get("amount"), 0.0, minimum=0.01)
            rate = self._parse_float(body.get("monthlyInterestRate"), 1.5, minimum=0.0)
        except ValueError as err:
            return self._send_json(400, {"error": f"Invalid loan parameters: {err}"})
        date_str = body.get("disbursedDate", _utc_iso())
        deduct_upfront = bool(body.get("deductUpfrontInterest", True))
        upfront_interest = round(amount * (rate / 100.0), 2) if deduct_upfront else 0.0
        net_disbursed = round(amount - upfront_interest, 2)

        cycle = self.store.get_current_cycle(mandal_id)
        current_cycle_num = cycle.get("cycleNumber", 1) if cycle else 1

        members = self.store.list_members(mandal_id)
        mem = next((x for x in members if x["id"] == mem_id), None)
        if mem:
            mem["activeLoanPrincipal"] = mem.get("activeLoanPrincipal", 0.0) + amount
            self.store.update_member(mem)

        mandal["totalActiveLoans"] += amount
        if deduct_upfront:
            mandal["totalInterestEarned"] += upfront_interest
        self.store.update_mandal(mandal)

        if deduct_upfront and cycle:
            cycle["totalCollected"] = cycle.get("totalCollected", 0.0) + upfront_interest
            self.store.save_cycle(cycle)

        loan = {
            "id": f"loan-{mandal_id}-{uuid.uuid4().hex[:6]}",
            "mandalId": mandal_id,
            "memberId": mem_id or "",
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
        self.store.add_loan(loan)
        return self._send_json(201, {"loan": loan})

    def _handle_repay_loan(
        self, mandal_id: str, loan_id: str, body: Dict[str, Any]
    ) -> None:
        ctx = self._require_mandal_admin(mandal_id)
        if not ctx:
            return
        mandal = ctx[1]
        try:
            principal_repaid = self._parse_float(body.get("principalRepaid"), 0.0, minimum=0.0)
            interest_repaid = self._parse_float(body.get("interestRepaid"), 0.0, minimum=0.0)
        except ValueError as err:
            return self._send_json(400, {"error": f"Invalid repayment amount: {err}"})

        loan = self.store.get_loan(mandal_id, loan_id)
        if not loan:
            return self._send_json(404, {"error": "Loan not found"})

        loan["remainingPrincipal"] = max(0.0, loan["remainingPrincipal"] - principal_repaid)
        if loan["remainingPrincipal"] == 0:
            loan["status"] = "CLOSED"
        self.store.update_loan(loan)

        mandal["totalActiveLoans"] = max(0.0, mandal["totalActiveLoans"] - principal_repaid)
        mandal["totalInterestEarned"] += interest_repaid
        self.store.update_mandal(mandal)

        members = self.store.list_members(mandal_id)
        mem = next((x for x in members if x["id"] == loan["memberId"]), None)
        if mem:
            mem["activeLoanPrincipal"] = max(
                0.0, mem.get("activeLoanPrincipal", 0.0) - principal_repaid
            )
            self.store.update_member(mem)

        return self._send_json(200, {"loan": loan})


class ReusableServer(ThreadingHTTPServer):
    allow_reuse_address = True

    def __init__(self, server_address: Tuple[str, int], handler_cls, store, jwt_secret: str):
        self.store = store
        self.jwt_secret = jwt_secret
        super().__init__(server_address, handler_cls)


def create_app_server(port: int, store, jwt_secret: str) -> ReusableServer:
    return ReusableServer(("", port), MandalApiHandler, store, jwt_secret)


def run() -> None:
    _load_dotenv()
    port = int(os.environ.get("PORT", 3000))
    database_url = os.environ.get("DATABASE_URL")
    jwt_secret = os.environ.get(
        "JWT_SECRET", "mandalmate-dev-secret-change-in-production"
    )
    db_file = os.path.join(os.path.dirname(__file__), "db.json")
    store = create_store(database_url, db_file)

    httpd = create_app_server(port=port, store=store, jwt_secret=jwt_secret)
    storage_label = (
        "Neon PostgreSQL (DATABASE_URL)"
        if isinstance(store, PostgresStore)
        else f"Local JSON ({db_file})"
    )
    print("=" * 70)
    print(" 🚀 MANDALMATE REST API SERVER STARTED")
    print("=" * 70)
    print(f" • Storage:          {storage_label}")
    print(f" • Local URL:        http://localhost:{port}/api/v1")
    print(f" • Health Check:     http://localhost:{port}/health")
    print("=" * 70)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nStopping server gracefully...")
        httpd.server_close()


if __name__ == "__main__":
    run()
