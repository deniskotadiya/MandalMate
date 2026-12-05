"""Storage layer for MandalMate API supporting Neon PostgreSQL and local JSON fallback."""

from contextlib import contextmanager
import json
import os
import threading
from typing import Any, Dict, List, Optional


def _normalize_phone(phone: str) -> str:
    return (phone or "").replace(" ", "").replace("-", "").strip()


class JsonStore:
    """Thread-safe local JSON-backed store for offline development and unit tests."""

    def __init__(self, db_file: str):
        self.db_file = db_file
        self._lock = threading.RLock()
        self.state: Dict[str, Any] = {
            "active_otps": {},
            "users": {},
            "join_requests": [],
            "registered_phones": [],
            "mandals": [],
            "members": {},
            "cycles": {},
            "loans": {},
            "payments": {},
        }
        self._load()

    def init_schema(self) -> None:
        self._load()

    def _load(self) -> None:
        with self._lock:
            if os.path.exists(self.db_file):
                try:
                    with open(self.db_file, "r", encoding="utf-8") as f:
                        data = json.load(f)
                    for key in self.state:
                        if key in data:
                            self.state[key] = data[key]
                except Exception:
                    pass

    def _save(self) -> None:
        with self._lock:
            parent = os.path.dirname(self.db_file)
            if parent:
                os.makedirs(parent, exist_ok=True)
            with open(self.db_file, "w", encoding="utf-8") as f:
                json.dump(self.state, f, indent=2)

    # ---- Users & Auth ----
    def get_user_by_email(self, email: str) -> Optional[Dict[str, Any]]:
        clean = (email or "").strip().lower()
        with self._lock:
            user = self.state["users"].get(clean)
            return dict(user) if user else None

    def get_user_by_id(self, user_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            for user in self.state["users"].values():
                if user.get("id") == user_id:
                    return dict(user)
        return None

    def upsert_user(self, user: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            key = (user.get("email") or user["id"]).strip().lower()
            # Keep single record per user id even if email was absent
            for existing_key, existing in list(self.state["users"].items()):
                if existing.get("id") == user["id"] and existing_key != key:
                    del self.state["users"][existing_key]
            self.state["users"][key] = dict(user)
            self._save()
            return dict(user)

    def delete_user(self, user_id: str) -> None:
        with self._lock:
            phone_to_remove = None
            for key, user in list(self.state["users"].items()):
                if user.get("id") == user_id:
                    phone_to_remove = user.get("phoneNumber")
                    del self.state["users"][key]
            if phone_to_remove and phone_to_remove in self.state["registered_phones"]:
                self.state["registered_phones"] = [
                    p for p in self.state["registered_phones"] if p != phone_to_remove
                ]
            for mandal_id, m_list in list(self.state["members"].items()):
                self.state["members"][mandal_id] = [
                    m for m in m_list if m.get("userId") != user_id
                ]
            self._save()

    def is_phone_registered(self, phone: str) -> bool:
        target = _normalize_phone(phone)
        with self._lock:
            return any(
                _normalize_phone(p) == target for p in self.state["registered_phones"]
            )

    def register_phone(self, phone: str) -> None:
        if not phone:
            return
        with self._lock:
            if phone not in self.state["registered_phones"]:
                self.state["registered_phones"].append(phone)
                self._save()

    def save_otp(self, local_digits: str, otp: str, created_at: float) -> None:
        with self._lock:
            self.state["active_otps"][local_digits] = {
                "otp": otp,
                "createdAt": created_at,
            }
            self._save()

    def pop_otp(self, local_digits: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            rec = self.state["active_otps"].pop(local_digits, None)
            if rec is not None:
                self._save()
            return dict(rec) if rec else None

    # ---- Mandals ----
    def create_mandal(
        self,
        mandal: Dict[str, Any],
        members: List[Dict[str, Any]],
        loans: List[Dict[str, Any]],
        cycle: Dict[str, Any],
    ) -> Dict[str, Any]:
        with self._lock:
            self.state["mandals"].insert(0, dict(mandal))
            self.state["members"][mandal["id"]] = [dict(m) for m in members]
            self.state["loans"][mandal["id"]] = [dict(l) for l in loans]
            self.state["cycles"][mandal["id"]] = dict(cycle)
            self._save()
            return dict(mandal)

    def count_mandals(self) -> int:
        with self._lock:
            return len(self.state["mandals"])

    def list_user_mandals(self, user_id: str) -> List[Dict[str, Any]]:
        with self._lock:
            result = []
            for m in self.state["mandals"]:
                m_members = self.state["members"].get(m["id"], [])
                if m.get("creatorUserId") == user_id or any(
                    mem.get("userId") == user_id for mem in m_members
                ):
                    result.append(dict(m))
            return result

    def get_mandal(self, mandal_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            for m in self.state["mandals"]:
                if m.get("id") == mandal_id:
                    return dict(m)
        return None

    def get_mandal_by_code(self, code: str) -> Optional[Dict[str, Any]]:
        clean = (code or "").strip().upper()
        with self._lock:
            for m in self.state["mandals"]:
                if (m.get("inviteCode") or "").strip().upper() == clean:
                    return dict(m)
        return None

    def update_mandal(self, mandal: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            for idx, m in enumerate(self.state["mandals"]):
                if m.get("id") == mandal["id"]:
                    self.state["mandals"][idx] = dict(mandal)
                    self._save()
                    return dict(mandal)
        return dict(mandal)

    # ---- Members ----
    def list_members(self, mandal_id: str) -> List[Dict[str, Any]]:
        with self._lock:
            return [dict(m) for m in self.state["members"].get(mandal_id, [])]

    def find_member_by_phone(self, clean_phone: str) -> Optional[Dict[str, Any]]:
        target = _normalize_phone(clean_phone)
        with self._lock:
            for m_list in self.state["members"].values():
                for m in m_list:
                    if _normalize_phone(m.get("phoneNumber", "")) == target and target:
                        return dict(m)
        return None

    def add_member(self, member: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            self.state["members"].setdefault(member["mandalId"], []).append(dict(member))
            self._save()
            return dict(member)

    def update_member(self, member: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            m_list = self.state["members"].get(member["mandalId"], [])
            for idx, m in enumerate(m_list):
                if m.get("id") == member["id"]:
                    m_list[idx] = dict(member)
                    self._save()
                    return dict(member)
        return dict(member)

    def update_member_name_for_user(
        self, user_id: str, phone: str, new_name: str
    ) -> None:
        norm_phone = _normalize_phone(phone)
        with self._lock:
            changed = False
            for m_list in self.state["members"].values():
                for mem in m_list:
                    if mem.get("userId") == user_id or (
                        norm_phone and _normalize_phone(mem.get("phoneNumber", "")) == norm_phone
                    ):
                        mem["name"] = new_name
                        changed = True
            if changed:
                self._save()

    # ---- Cycles ----
    def get_current_cycle(self, mandal_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            cycle = self.state["cycles"].get(mandal_id)
            return dict(cycle) if cycle else None

    def save_cycle(self, cycle: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            self.state["cycles"][cycle["mandalId"]] = dict(cycle)
            self._save()
            return dict(cycle)

    # ---- Payments ----
    def list_payments(self, cycle_id: str) -> List[Dict[str, Any]]:
        with self._lock:
            out = []
            for p in self.state["payments"].get(cycle_id, []):
                copy = dict(p)
                if "paidAt" in copy and "recordedAt" not in copy:
                    copy["recordedAt"] = copy["paidAt"]
                out.append(copy)
            return out

    def list_member_payments(
        self, mandal_id: str, member_id: str
    ) -> List[Dict[str, Any]]:
        with self._lock:
            result = []
            for p_list in self.state["payments"].values():
                for p in p_list:
                    if p.get("mandalId") == mandal_id and p.get("memberId") == member_id:
                        copy = dict(p)
                        if "paidAt" in copy and "recordedAt" not in copy:
                            copy["recordedAt"] = copy["paidAt"]
                        result.append(copy)
            return result

    def add_payment(self, payment: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            copy = dict(payment)
            if "paidAt" in copy and "recordedAt" not in copy:
                copy["recordedAt"] = copy["paidAt"]
            self.state["payments"].setdefault(copy["cycleId"], []).insert(0, copy)
            self._save()
            return dict(copy)

    # ---- Loans ----
    def list_loans(self, mandal_id: str) -> List[Dict[str, Any]]:
        with self._lock:
            return [dict(l) for l in self.state["loans"].get(mandal_id, [])]

    def get_loan(self, mandal_id: str, loan_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            for loan in self.state["loans"].get(mandal_id, []):
                if loan.get("id") == loan_id:
                    return dict(loan)
        return None

    def add_loan(self, loan: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            self.state["loans"].setdefault(loan["mandalId"], []).append(dict(loan))
            self._save()
            return dict(loan)

    def update_loan(self, loan: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            loans = self.state["loans"].get(loan["mandalId"], [])
            for idx, item in enumerate(loans):
                if item.get("id") == loan["id"]:
                    loans[idx] = dict(loan)
                    self._save()
                    return dict(loan)
        return dict(loan)

    # ---- Join Requests ----
    def list_join_requests_by_mandal(self, mandal_id: str) -> List[Dict[str, Any]]:
        with self._lock:
            return [
                dict(r)
                for r in self.state["join_requests"]
                if r.get("mandalId") == mandal_id
            ]

    def list_join_requests_by_user(self, user_id: str) -> List[Dict[str, Any]]:
        with self._lock:
            return [
                dict(r)
                for r in self.state["join_requests"]
                if r.get("userId") == user_id
            ]

    def get_join_request(self, request_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            for r in self.state["join_requests"]:
                if r.get("id") == request_id:
                    return dict(r)
        return None

    def find_join_request(
        self, mandal_id: str, user_id: str, status: str
    ) -> Optional[Dict[str, Any]]:
        with self._lock:
            for r in self.state["join_requests"]:
                if (
                    r.get("mandalId") == mandal_id
                    and r.get("userId") == user_id
                    and r.get("status") == status
                ):
                    return dict(r)
        return None

    def count_join_requests(self) -> int:
        with self._lock:
            return len(self.state["join_requests"])

    def upsert_join_request(self, req: Dict[str, Any]) -> Dict[str, Any]:
        with self._lock:
            for idx, existing in enumerate(self.state["join_requests"]):
                if existing.get("id") == req["id"]:
                    self.state["join_requests"][idx] = dict(req)
                    self._save()
                    return dict(req)
            self.state["join_requests"].append(dict(req))
            self._save()
            return dict(req)


class PostgresStore:
    """Neon PostgreSQL-backed store using psycopg2 ThreadedConnectionPool."""

    SCHEMA_SQL = """
    CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT UNIQUE,
        password_hash TEXT NOT NULL DEFAULT '',
        phone_number TEXT NOT NULL DEFAULT '',
        role TEXT NOT NULL DEFAULT 'MEMBER',
        auth_provider TEXT NOT NULL DEFAULT '',
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS active_otps (
        local_digits TEXT PRIMARY KEY,
        otp TEXT NOT NULL,
        created_at DOUBLE PRECISION NOT NULL
    );

    CREATE TABLE IF NOT EXISTS registered_phones (
        phone_number TEXT PRIMARY KEY
    );

    CREATE TABLE IF NOT EXISTS mandals (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        creator_user_id TEXT NOT NULL,
        base_unit_amount DOUBLE PRECISION NOT NULL,
        monthly_interest_rate DOUBLE PRECISION NOT NULL,
        default_meeting_day INTEGER NOT NULL,
        invite_code TEXT UNIQUE NOT NULL,
        status TEXT NOT NULL,
        total_units INTEGER NOT NULL,
        member_count INTEGER NOT NULL,
        total_pool_collected DOUBLE PRECISION NOT NULL DEFAULT 0,
        total_active_loans DOUBLE PRECISION NOT NULL DEFAULT 0,
        total_interest_earned DOUBLE PRECISION NOT NULL DEFAULT 0,
        is_ongoing BOOLEAN NOT NULL DEFAULT FALSE,
        started_at TEXT,
        current_cycle_number INTEGER NOT NULL DEFAULT 1,
        previous_collected_pool DOUBLE PRECISION NOT NULL DEFAULT 0,
        previous_interest_earned DOUBLE PRECISION NOT NULL DEFAULT 0,
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS members (
        id TEXT PRIMARY KEY,
        mandal_id TEXT NOT NULL REFERENCES mandals(id) ON DELETE CASCADE,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        phone_number TEXT NOT NULL DEFAULT '',
        units_count INTEGER NOT NULL,
        role TEXT NOT NULL,
        joined_at TEXT NOT NULL,
        active_loan_principal DOUBLE PRECISION NOT NULL DEFAULT 0
    );

    CREATE TABLE IF NOT EXISTS cycles (
        id TEXT PRIMARY KEY,
        mandal_id TEXT UNIQUE NOT NULL REFERENCES mandals(id) ON DELETE CASCADE,
        cycle_number INTEGER NOT NULL,
        year INTEGER NOT NULL DEFAULT 2026,
        month INTEGER NOT NULL DEFAULT 12,
        meeting_date TEXT NOT NULL,
        scheduled_date TEXT NOT NULL,
        multiplier INTEGER NOT NULL DEFAULT 1,
        status TEXT NOT NULL,
        total_expected DOUBLE PRECISION NOT NULL,
        total_collected DOUBLE PRECISION NOT NULL DEFAULT 0,
        notes TEXT
    );

    CREATE TABLE IF NOT EXISTS loans (
        id TEXT PRIMARY KEY,
        mandal_id TEXT NOT NULL REFERENCES mandals(id) ON DELETE CASCADE,
        member_id TEXT NOT NULL,
        member_name TEXT NOT NULL,
        original_principal DOUBLE PRECISION NOT NULL,
        remaining_principal DOUBLE PRECISION NOT NULL,
        monthly_interest_rate DOUBLE PRECISION NOT NULL,
        disbursed_date TEXT NOT NULL,
        deduct_upfront_interest BOOLEAN NOT NULL DEFAULT TRUE,
        upfront_interest_deducted DOUBLE PRECISION NOT NULL DEFAULT 0,
        net_disbursed_amount DOUBLE PRECISION NOT NULL DEFAULT 0,
        disbursed_cycle_number INTEGER NOT NULL DEFAULT 1,
        status TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS payments (
        id TEXT PRIMARY KEY,
        mandal_id TEXT NOT NULL REFERENCES mandals(id) ON DELETE CASCADE,
        cycle_id TEXT NOT NULL,
        member_id TEXT NOT NULL,
        member_name TEXT NOT NULL,
        contribution_amount DOUBLE PRECISION NOT NULL,
        loan_interest_amount DOUBLE PRECISION NOT NULL,
        loan_principal_repaid DOUBLE PRECISION NOT NULL,
        payment_mode TEXT NOT NULL,
        paid_at TEXT NOT NULL,
        status TEXT NOT NULL,
        remarks TEXT
    );

    CREATE TABLE IF NOT EXISTS join_requests (
        id TEXT PRIMARY KEY,
        mandal_id TEXT NOT NULL REFERENCES mandals(id) ON DELETE CASCADE,
        mandal_name TEXT NOT NULL,
        user_id TEXT NOT NULL,
        user_name TEXT NOT NULL,
        user_email TEXT NOT NULL DEFAULT '',
        units_count INTEGER NOT NULL,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL
    );
    """

    def __init__(self, database_url: str):
        import psycopg2
        import psycopg2.extras
        from psycopg2.pool import ThreadedConnectionPool

        self._psycopg2 = psycopg2
        self._extras = psycopg2.extras
        dsn = database_url.strip()
        if "sslmode=" not in dsn:
            sep = "&" if "?" in dsn else "?"
            dsn = f"{dsn}{sep}sslmode=require"
        self.pool = ThreadedConnectionPool(1, 10, dsn=dsn)

    @contextmanager
    def _cursor(self, commit: bool = False):
        conn_errors = (self._psycopg2.OperationalError, self._psycopg2.InterfaceError)
        conn = None
        for attempt in range(2):
            candidate = self.pool.getconn()
            try:
                if getattr(candidate, "closed", 0):
                    self.pool.putconn(candidate, close=True)
                    continue
                with candidate.cursor() as ping_cur:
                    ping_cur.execute("SELECT 1")
                conn = candidate
                break
            except conn_errors:
                self.pool.putconn(candidate, close=True)
                if attempt == 1:
                    raise
        if conn is None:
            conn = self.pool.getconn()

        failed_conn_error = False
        try:
            with conn.cursor(cursor_factory=self._extras.RealDictCursor) as cur:
                yield cur
            if commit:
                conn.commit()
        except conn_errors:
            failed_conn_error = True
            if not getattr(conn, "closed", 0):
                try:
                    conn.rollback()
                except Exception:
                    pass
            raise
        except Exception:
            if not getattr(conn, "closed", 0):
                try:
                    conn.rollback()
                except Exception:
                    pass
            raise
        finally:
            self.pool.putconn(
                conn, close=bool(getattr(conn, "closed", 0) or failed_conn_error)
            )

    def init_schema(self) -> None:
        with self._cursor(commit=True) as cur:
            cur.execute(self.SCHEMA_SQL)

    @staticmethod
    def _row_to_user(row: Optional[Dict[str, Any]]) -> Optional[Dict[str, Any]]:
        if not row:
            return None
        user = {
            "id": row["id"],
            "name": row["name"],
            "email": row["email"] or "",
            "password": row["password_hash"] or "",
            "phoneNumber": row["phone_number"] or "",
            "role": row["role"] or "MEMBER",
        }
        if row.get("auth_provider"):
            user["authProvider"] = row["auth_provider"]
        return user

    @staticmethod
    def _row_to_mandal(row: Optional[Dict[str, Any]]) -> Optional[Dict[str, Any]]:
        if not row:
            return None
        return {
            "id": row["id"],
            "name": row["name"],
            "creatorUserId": row["creator_user_id"],
            "baseUnitAmount": float(row["base_unit_amount"]),
            "monthlyInterestRate": float(row["monthly_interest_rate"]),
            "defaultMeetingDay": int(row["default_meeting_day"]),
            "inviteCode": row["invite_code"],
            "status": row["status"],
            "totalUnits": int(row["total_units"]),
            "memberCount": int(row["member_count"]),
            "totalPoolCollected": float(row["total_pool_collected"]),
            "totalActiveLoans": float(row["total_active_loans"]),
            "totalInterestEarned": float(row["total_interest_earned"]),
            "isOngoing": bool(row["is_ongoing"]),
            "startedAt": row["started_at"],
            "currentCycleNumber": int(row["current_cycle_number"]),
            "previousCollectedPool": float(row["previous_collected_pool"]),
            "previousInterestEarned": float(row["previous_interest_earned"]),
        }

    @staticmethod
    def _row_to_member(row: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "id": row["id"],
            "mandalId": row["mandal_id"],
            "userId": row["user_id"],
            "name": row["name"],
            "phoneNumber": row["phone_number"] or "",
            "unitsCount": int(row["units_count"]),
            "role": row["role"],
            "joinedAt": row["joined_at"],
            "activeLoanPrincipal": float(row["active_loan_principal"]),
        }

    @staticmethod
    def _row_to_cycle(row: Optional[Dict[str, Any]]) -> Optional[Dict[str, Any]]:
        if not row:
            return None
        return {
            "id": row["id"],
            "mandalId": row["mandal_id"],
            "cycleNumber": int(row["cycle_number"]),
            "year": int(row["year"]),
            "month": int(row["month"]),
            "meetingDate": row["meeting_date"],
            "scheduledDate": row["scheduled_date"],
            "multiplier": int(row["multiplier"]),
            "status": row["status"],
            "totalExpected": float(row["total_expected"]),
            "totalCollected": float(row["total_collected"]),
            "notes": row["notes"],
        }

    @staticmethod
    def _row_to_loan(row: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "id": row["id"],
            "mandalId": row["mandal_id"],
            "memberId": row["member_id"],
            "memberName": row["member_name"],
            "originalPrincipal": float(row["original_principal"]),
            "remainingPrincipal": float(row["remaining_principal"]),
            "monthlyInterestRate": float(row["monthly_interest_rate"]),
            "disbursedDate": row["disbursed_date"],
            "deductUpfrontInterest": bool(row["deduct_upfront_interest"]),
            "upfrontInterestDeducted": float(row["upfront_interest_deducted"]),
            "netDisbursedAmount": float(row["net_disbursed_amount"]),
            "disbursedCycleNumber": int(row["disbursed_cycle_number"]),
            "status": row["status"],
        }

    @staticmethod
    def _row_to_payment(row: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "id": row["id"],
            "mandalId": row["mandal_id"],
            "cycleId": row["cycle_id"],
            "memberId": row["member_id"],
            "memberName": row["member_name"],
            "contributionAmount": float(row["contribution_amount"]),
            "loanInterestAmount": float(row["loan_interest_amount"]),
            "loanPrincipalRepaid": float(row["loan_principal_repaid"]),
            "paymentMode": row["payment_mode"],
            "paidAt": row["paid_at"],
            "recordedAt": row["paid_at"],
            "status": row["status"],
            "remarks": row["remarks"],
        }

    @staticmethod
    def _row_to_join_request(row: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "id": row["id"],
            "mandalId": row["mandal_id"],
            "mandalName": row["mandal_name"],
            "userId": row["user_id"],
            "userName": row["user_name"],
            "userEmail": row["user_email"] or "",
            "unitsCount": int(row["units_count"]),
            "status": row["status"],
            "createdAt": row["created_at"],
        }

    # ---- Users & Auth ----
    def get_user_by_email(self, email: str) -> Optional[Dict[str, Any]]:
        clean = (email or "").strip().lower()
        if not clean:
            return None
        with self._cursor() as cur:
            cur.execute("SELECT * FROM users WHERE LOWER(email) = %s LIMIT 1", (clean,))
            return self._row_to_user(cur.fetchone())

    def get_user_by_id(self, user_id: str) -> Optional[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute("SELECT * FROM users WHERE id = %s LIMIT 1", (user_id,))
            return self._row_to_user(cur.fetchone())

    def upsert_user(self, user: Dict[str, Any]) -> Dict[str, Any]:
        email = (user.get("email") or "").strip().lower() or None
        with self._cursor(commit=True) as cur:
            cur.execute(
                """
                INSERT INTO users (id, name, email, password_hash, phone_number, role, auth_provider)
                VALUES (%s, %s, %s, %s, %s, %s, %s)
                ON CONFLICT (id) DO UPDATE SET
                    name = EXCLUDED.name,
                    email = COALESCE(EXCLUDED.email, users.email),
                    password_hash = CASE WHEN EXCLUDED.password_hash <> '' THEN EXCLUDED.password_hash ELSE users.password_hash END,
                    phone_number = EXCLUDED.phone_number,
                    role = EXCLUDED.role,
                    auth_provider = CASE WHEN EXCLUDED.auth_provider <> '' THEN EXCLUDED.auth_provider ELSE users.auth_provider END
                """,
                (
                    user["id"],
                    user.get("name", ""),
                    email,
                    user.get("password", ""),
                    user.get("phoneNumber", ""),
                    user.get("role", "MEMBER"),
                    user.get("authProvider", ""),
                ),
            )
        return dict(user)

    def delete_user(self, user_id: str) -> None:
        with self._cursor(commit=True) as cur:
            cur.execute("SELECT phone_number FROM users WHERE id = %s", (user_id,))
            row = cur.fetchone()
            if row and row.get("phone_number"):
                cur.execute(
                    "DELETE FROM registered_phones WHERE phone_number = %s",
                    (row["phone_number"],),
                )
            cur.execute("DELETE FROM members WHERE user_id = %s", (user_id,))
            cur.execute("DELETE FROM users WHERE id = %s", (user_id,))

    def is_phone_registered(self, phone: str) -> bool:
        target = _normalize_phone(phone)
        if not target:
            return False
        with self._cursor() as cur:
            cur.execute("SELECT phone_number FROM registered_phones")
            return any(
                _normalize_phone(r["phone_number"]) == target for r in cur.fetchall()
            )

    def register_phone(self, phone: str) -> None:
        if not phone:
            return
        with self._cursor(commit=True) as cur:
            cur.execute(
                "INSERT INTO registered_phones (phone_number) VALUES (%s) ON CONFLICT DO NOTHING",
                (phone,),
            )

    def save_otp(self, local_digits: str, otp: str, created_at: float) -> None:
        with self._cursor(commit=True) as cur:
            cur.execute(
                """
                INSERT INTO active_otps (local_digits, otp, created_at)
                VALUES (%s, %s, %s)
                ON CONFLICT (local_digits) DO UPDATE SET
                    otp = EXCLUDED.otp,
                    created_at = EXCLUDED.created_at
                """,
                (local_digits, otp, created_at),
            )

    def pop_otp(self, local_digits: str) -> Optional[Dict[str, Any]]:
        with self._cursor(commit=True) as cur:
            cur.execute(
                "DELETE FROM active_otps WHERE local_digits = %s RETURNING otp, created_at",
                (local_digits,),
            )
            row = cur.fetchone()
            if not row:
                return None
            return {"otp": row["otp"], "createdAt": row["created_at"]}

    # ---- Mandals ----
    def create_mandal(
        self,
        mandal: Dict[str, Any],
        members: List[Dict[str, Any]],
        loans: List[Dict[str, Any]],
        cycle: Dict[str, Any],
    ) -> Dict[str, Any]:
        with self._cursor(commit=True) as cur:
            cur.execute(
                """
                INSERT INTO mandals (
                    id, name, creator_user_id, base_unit_amount, monthly_interest_rate,
                    default_meeting_day, invite_code, status, total_units, member_count,
                    total_pool_collected, total_active_loans, total_interest_earned,
                    is_ongoing, started_at, current_cycle_number,
                    previous_collected_pool, previous_interest_earned
                ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)
                """,
                (
                    mandal["id"],
                    mandal["name"],
                    mandal["creatorUserId"],
                    mandal["baseUnitAmount"],
                    mandal["monthlyInterestRate"],
                    mandal["defaultMeetingDay"],
                    mandal["inviteCode"],
                    mandal["status"],
                    mandal["totalUnits"],
                    mandal["memberCount"],
                    mandal["totalPoolCollected"],
                    mandal["totalActiveLoans"],
                    mandal["totalInterestEarned"],
                    mandal.get("isOngoing", False),
                    mandal.get("startedAt"),
                    mandal.get("currentCycleNumber", 1),
                    mandal.get("previousCollectedPool", 0.0),
                    mandal.get("previousInterestEarned", 0.0),
                ),
            )
            for mem in members:
                cur.execute(
                    """
                    INSERT INTO members (
                        id, mandal_id, user_id, name, phone_number,
                        units_count, role, joined_at, active_loan_principal
                    ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)
                    """,
                    (
                        mem["id"],
                        mem["mandalId"],
                        mem["userId"],
                        mem["name"],
                        mem.get("phoneNumber", ""),
                        mem["unitsCount"],
                        mem["role"],
                        mem["joinedAt"],
                        mem.get("activeLoanPrincipal", 0.0),
                    ),
                )
            for loan in loans:
                self._insert_loan_cur(cur, loan)
            self._upsert_cycle_cur(cur, cycle)
        return dict(mandal)

    def count_mandals(self) -> int:
        with self._cursor() as cur:
            cur.execute("SELECT COUNT(*) AS cnt FROM mandals")
            return int(cur.fetchone()["cnt"])

    def list_user_mandals(self, user_id: str) -> List[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                """
                SELECT DISTINCT m.*
                FROM mandals m
                LEFT JOIN members mem ON mem.mandal_id = m.id
                WHERE m.creator_user_id = %s OR mem.user_id = %s
                ORDER BY m.created_at DESC
                """,
                (user_id, user_id),
            )
            return [self._row_to_mandal(r) for r in cur.fetchall()]

    def get_mandal(self, mandal_id: str) -> Optional[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute("SELECT * FROM mandals WHERE id = %s LIMIT 1", (mandal_id,))
            return self._row_to_mandal(cur.fetchone())

    def get_mandal_by_code(self, code: str) -> Optional[Dict[str, Any]]:
        clean = (code or "").strip().upper()
        with self._cursor() as cur:
            cur.execute(
                "SELECT * FROM mandals WHERE UPPER(TRIM(invite_code)) = %s LIMIT 1",
                (clean,),
            )
            return self._row_to_mandal(cur.fetchone())

    def update_mandal(self, mandal: Dict[str, Any]) -> Dict[str, Any]:
        with self._cursor(commit=True) as cur:
            cur.execute(
                """
                UPDATE mandals SET
                    total_units = %s,
                    member_count = %s,
                    total_pool_collected = %s,
                    total_active_loans = %s,
                    total_interest_earned = %s
                WHERE id = %s
                """,
                (
                    mandal["totalUnits"],
                    mandal["memberCount"],
                    mandal["totalPoolCollected"],
                    mandal["totalActiveLoans"],
                    mandal["totalInterestEarned"],
                    mandal["id"],
                ),
            )
        return dict(mandal)

    # ---- Members ----
    def list_members(self, mandal_id: str) -> List[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                "SELECT * FROM members WHERE mandal_id = %s ORDER BY id ASC",
                (mandal_id,),
            )
            return [self._row_to_member(r) for r in cur.fetchall()]

    def find_member_by_phone(self, clean_phone: str) -> Optional[Dict[str, Any]]:
        target = _normalize_phone(clean_phone)
        if not target:
            return None
        with self._cursor() as cur:
            cur.execute("SELECT * FROM members")
            for row in cur.fetchall():
                if _normalize_phone(row.get("phone_number", "")) == target:
                    return self._row_to_member(row)
        return None

    def add_member(self, member: Dict[str, Any]) -> Dict[str, Any]:
        with self._cursor(commit=True) as cur:
            cur.execute(
                """
                INSERT INTO members (
                    id, mandal_id, user_id, name, phone_number,
                    units_count, role, joined_at, active_loan_principal
                ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)
                """,
                (
                    member["id"],
                    member["mandalId"],
                    member["userId"],
                    member["name"],
                    member.get("phoneNumber", ""),
                    member["unitsCount"],
                    member["role"],
                    member["joinedAt"],
                    member.get("activeLoanPrincipal", 0.0),
                ),
            )
        return dict(member)

    def update_member(self, member: Dict[str, Any]) -> Dict[str, Any]:
        with self._cursor(commit=True) as cur:
            cur.execute(
                """
                UPDATE members SET name = %s, units_count = %s, active_loan_principal = %s
                WHERE id = %s
                """,
                (
                    member["name"],
                    member["unitsCount"],
                    member.get("activeLoanPrincipal", 0.0),
                    member["id"],
                ),
            )
        return dict(member)

    def update_member_name_for_user(
        self, user_id: str, phone: str, new_name: str
    ) -> None:
        norm_phone = _normalize_phone(phone)
        with self._cursor(commit=True) as cur:
            cur.execute(
                "UPDATE members SET name = %s WHERE user_id = %s",
                (new_name, user_id),
            )
            if norm_phone:
                cur.execute("SELECT id, phone_number FROM members")
                for row in cur.fetchall():
                    if _normalize_phone(row.get("phone_number", "")) == norm_phone:
                        cur.execute(
                            "UPDATE members SET name = %s WHERE id = %s",
                            (new_name, row["id"]),
                        )

    # ---- Cycles ----
    @staticmethod
    def _upsert_cycle_cur(cur, cycle: Dict[str, Any]) -> None:
        cur.execute(
            """
            INSERT INTO cycles (
                id, mandal_id, cycle_number, year, month, meeting_date,
                scheduled_date, multiplier, status, total_expected, total_collected, notes
            ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)
            ON CONFLICT (mandal_id) DO UPDATE SET
                id = EXCLUDED.id,
                cycle_number = EXCLUDED.cycle_number,
                year = EXCLUDED.year,
                month = EXCLUDED.month,
                meeting_date = EXCLUDED.meeting_date,
                scheduled_date = EXCLUDED.scheduled_date,
                multiplier = EXCLUDED.multiplier,
                status = EXCLUDED.status,
                total_expected = EXCLUDED.total_expected,
                total_collected = EXCLUDED.total_collected,
                notes = EXCLUDED.notes
            """,
            (
                cycle["id"],
                cycle["mandalId"],
                cycle["cycleNumber"],
                cycle.get("year", 2026),
                cycle.get("month", 12),
                cycle["meetingDate"],
                cycle["scheduledDate"],
                cycle.get("multiplier", 1),
                cycle["status"],
                cycle["totalExpected"],
                cycle.get("totalCollected", 0.0),
                cycle.get("notes"),
            ),
        )

    def get_current_cycle(self, mandal_id: str) -> Optional[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute("SELECT * FROM cycles WHERE mandal_id = %s LIMIT 1", (mandal_id,))
            return self._row_to_cycle(cur.fetchone())

    def save_cycle(self, cycle: Dict[str, Any]) -> Dict[str, Any]:
        with self._cursor(commit=True) as cur:
            self._upsert_cycle_cur(cur, cycle)
        return dict(cycle)

    # ---- Payments ----
    def list_payments(self, cycle_id: str) -> List[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                "SELECT * FROM payments WHERE cycle_id = %s ORDER BY paid_at DESC",
                (cycle_id,),
            )
            return [self._row_to_payment(r) for r in cur.fetchall()]

    def list_member_payments(
        self, mandal_id: str, member_id: str
    ) -> List[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                "SELECT * FROM payments WHERE mandal_id = %s AND member_id = %s ORDER BY paid_at DESC",
                (mandal_id, member_id),
            )
            return [self._row_to_payment(r) for r in cur.fetchall()]

    def add_payment(self, payment: Dict[str, Any]) -> Dict[str, Any]:
        with self._cursor(commit=True) as cur:
            cur.execute(
                """
                INSERT INTO payments (
                    id, mandal_id, cycle_id, member_id, member_name,
                    contribution_amount, loan_interest_amount, loan_principal_repaid,
                    payment_mode, paid_at, status, remarks
                ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)
                """,
                (
                    payment["id"],
                    payment["mandalId"],
                    payment["cycleId"],
                    payment["memberId"],
                    payment["memberName"],
                    payment["contributionAmount"],
                    payment["loanInterestAmount"],
                    payment["loanPrincipalRepaid"],
                    payment["paymentMode"],
                    payment["paidAt"],
                    payment["status"],
                    payment.get("remarks"),
                ),
            )
        return dict(payment)

    # ---- Loans ----
    @staticmethod
    def _insert_loan_cur(cur, loan: Dict[str, Any]) -> None:
        cur.execute(
            """
            INSERT INTO loans (
                id, mandal_id, member_id, member_name, original_principal,
                remaining_principal, monthly_interest_rate, disbursed_date,
                deduct_upfront_interest, upfront_interest_deducted,
                net_disbursed_amount, disbursed_cycle_number, status
            ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)
            """,
            (
                loan["id"],
                loan["mandalId"],
                loan["memberId"],
                loan["memberName"],
                loan["originalPrincipal"],
                loan["remainingPrincipal"],
                loan["monthlyInterestRate"],
                loan["disbursedDate"],
                loan.get("deductUpfrontInterest", True),
                loan.get("upfrontInterestDeducted", 0.0),
                loan.get("netDisbursedAmount", loan["originalPrincipal"]),
                loan.get("disbursedCycleNumber", 1),
                loan["status"],
            ),
        )

    def list_loans(self, mandal_id: str) -> List[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                "SELECT * FROM loans WHERE mandal_id = %s ORDER BY disbursed_date ASC",
                (mandal_id,),
            )
            return [self._row_to_loan(r) for r in cur.fetchall()]

    def get_loan(self, mandal_id: str, loan_id: str) -> Optional[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                "SELECT * FROM loans WHERE mandal_id = %s AND id = %s LIMIT 1",
                (mandal_id, loan_id),
            )
            row = cur.fetchone()
            return self._row_to_loan(row) if row else None

    def add_loan(self, loan: Dict[str, Any]) -> Dict[str, Any]:
        with self._cursor(commit=True) as cur:
            self._insert_loan_cur(cur, loan)
        return dict(loan)

    def update_loan(self, loan: Dict[str, Any]) -> Dict[str, Any]:
        with self._cursor(commit=True) as cur:
            cur.execute(
                "UPDATE loans SET remaining_principal = %s, status = %s WHERE id = %s",
                (loan["remainingPrincipal"], loan["status"], loan["id"]),
            )
        return dict(loan)

    # ---- Join Requests ----
    def list_join_requests_by_mandal(self, mandal_id: str) -> List[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                "SELECT * FROM join_requests WHERE mandal_id = %s ORDER BY created_at DESC",
                (mandal_id,),
            )
            return [self._row_to_join_request(r) for r in cur.fetchall()]

    def list_join_requests_by_user(self, user_id: str) -> List[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                "SELECT * FROM join_requests WHERE user_id = %s ORDER BY created_at DESC",
                (user_id,),
            )
            return [self._row_to_join_request(r) for r in cur.fetchall()]

    def get_join_request(self, request_id: str) -> Optional[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                "SELECT * FROM join_requests WHERE id = %s LIMIT 1", (request_id,)
            )
            row = cur.fetchone()
            return self._row_to_join_request(row) if row else None

    def find_join_request(
        self, mandal_id: str, user_id: str, status: str
    ) -> Optional[Dict[str, Any]]:
        with self._cursor() as cur:
            cur.execute(
                """
                SELECT * FROM join_requests
                WHERE mandal_id = %s AND user_id = %s AND status = %s
                LIMIT 1
                """,
                (mandal_id, user_id, status),
            )
            row = cur.fetchone()
            return self._row_to_join_request(row) if row else None

    def count_join_requests(self) -> int:
        with self._cursor() as cur:
            cur.execute("SELECT COUNT(*) AS cnt FROM join_requests")
            return int(cur.fetchone()["cnt"])

    def upsert_join_request(self, req: Dict[str, Any]) -> Dict[str, Any]:
        with self._cursor(commit=True) as cur:
            cur.execute(
                """
                INSERT INTO join_requests (
                    id, mandal_id, mandal_name, user_id, user_name,
                    user_email, units_count, status, created_at
                ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)
                ON CONFLICT (id) DO UPDATE SET
                    units_count = EXCLUDED.units_count,
                    status = EXCLUDED.status,
                    created_at = EXCLUDED.created_at
                """,
                (
                    req["id"],
                    req["mandalId"],
                    req["mandalName"],
                    req["userId"],
                    req["userName"],
                    req.get("userEmail", ""),
                    req["unitsCount"],
                    req["status"],
                    req["createdAt"],
                ),
            )
        return dict(req)


def create_store(database_url: Optional[str], db_file: str):
    """Return PostgresStore when DATABASE_URL is configured, else JsonStore."""
    if database_url and database_url.strip():
        store = PostgresStore(database_url)
        store.init_schema()
        return store
    store = JsonStore(db_file)
    store.init_schema()
    return store
