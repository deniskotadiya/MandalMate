from http.client import HTTPResponse
import json
import os
import socket
import tempfile
import threading
from types import SimpleNamespace
import unittest

from db import JsonStore
import server as mandal_server


class TestMandalApiServer(unittest.TestCase):
    def setUp(self):
        self.tmpdir = tempfile.TemporaryDirectory()
        self.db_path = os.path.join(self.tmpdir.name, "api_db.json")
        self.store = JsonStore(self.db_path)
        self.store.init_schema()
        self.app_ctx = SimpleNamespace(
            store=self.store,
            jwt_secret="test-secret-key",
            server_name="127.0.0.1",
            server_port=3000,
        )

    def tearDown(self):
        self.tmpdir.cleanup()

    def _req(self, method, path, body=None, token=None):
        client_sock, server_sock = socket.socketpair()
        payload = json.dumps(body).encode("utf-8") if body is not None else b""
        lines = [
            f"{method} {path} HTTP/1.1",
            "Host: 127.0.0.1:3000",
            "Connection: close",
        ]
        if token:
            lines.append(f"Authorization: Bearer {token}")
        if body is not None:
            lines.append("Content-Type: application/json")
            lines.append(f"Content-Length: {len(payload)}")
        raw_req = ("\r\n".join(lines) + "\r\n\r\n").encode("utf-8") + payload

        def serve():
            try:
                mandal_server.MandalApiHandler(
                    server_sock, ("127.0.0.1", 0), self.app_ctx
                )
            finally:
                server_sock.close()

        t = threading.Thread(target=serve, daemon=True)
        t.start()
        try:
            client_sock.sendall(raw_req)
            resp = HTTPResponse(client_sock)
            resp.begin()
            raw_resp = resp.read().decode("utf-8")
            parsed = json.loads(raw_resp) if raw_resp else {}
            return resp.status, parsed
        finally:
            client_sock.close()
            t.join(timeout=2)

    def test_multi_user_isolation_and_full_mandal_workflow(self):
        # 1. Health check reports online & storage mode
        status, health = self._req("GET", "/health")
        self.assertEqual(status, 200)
        self.assertEqual(health["status"], "online")
        self.assertEqual(health["storage"], "json")

        # 2. Two users sign up concurrently and maintain isolated JWT sessions
        status, alice_signup = self._req(
            "POST",
            "/api/v1/auth/signup",
            {"name": "Alice", "email": "alice@example.com", "password": "Password1"},
        )
        self.assertEqual(status, 201)
        alice_token = alice_signup["token"]

        status, bob_signup = self._req(
            "POST",
            "/api/v1/auth/signup",
            {"name": "Bob", "email": "bob@example.com", "password": "Password2"},
        )
        self.assertEqual(status, 201)
        bob_token = bob_signup["token"]

        # Alice's token must still return Alice even after Bob signed up!
        status, me_alice = self._req("GET", "/api/v1/users/me", token=alice_token)
        self.assertEqual(status, 200)
        self.assertEqual(me_alice["user"]["email"], "alice@example.com")

        status, me_bob = self._req("GET", "/api/v1/users/me", token=bob_token)
        self.assertEqual(status, 200)
        self.assertEqual(me_bob["user"]["email"], "bob@example.com")

        # Unauthenticated /me returns null user without leaking Alice or Bob
        status, me_anon = self._req("GET", "/api/v1/users/me")
        self.assertEqual(status, 200)
        self.assertIsNone(me_anon["user"])

        # 3. Alice creates a Mandal; Bob does not see it yet
        status, created = self._req(
            "POST",
            "/api/v1/mandals",
            {
                "name": "Shree Ganesh Mandal",
                "baseUnitAmount": 1000,
                "monthlyInterestRate": 1.5,
                "defaultMeetingDay": 10,
                "adminUnits": 2,
            },
            token=alice_token,
        )
        self.assertEqual(status, 201)
        mandal = created["mandal"]
        mandal_id = mandal["id"]
        invite_code = mandal["inviteCode"]

        _, alice_mandals = self._req("GET", "/api/v1/mandals", token=alice_token)
        _, bob_mandals = self._req("GET", "/api/v1/mandals", token=bob_token)
        self.assertEqual(len(alice_mandals["mandals"]), 1)
        self.assertEqual(len(bob_mandals["mandals"]), 0)

        # 4. Bob requests to join by code, Alice approves
        status, join_res = self._req(
            "POST",
            "/api/v1/mandals/join-by-code",
            {"inviteCode": invite_code, "unitsCount": 3},
            token=bob_token,
        )
        self.assertEqual(status, 201)
        req_id = join_res["request"]["id"]

        status, _ = self._req(
            "POST",
            f"/api/v1/mandals/{mandal_id}/join-requests/{req_id}/respond",
            {"action": "ACCEPT", "unitsCount": 3},
            token=alice_token,
        )
        self.assertEqual(status, 200)

        _, bob_mandals_after = self._req("GET", "/api/v1/mandals", token=bob_token)
        self.assertEqual(len(bob_mandals_after["mandals"]), 1)

        # 5. Admin adds a member via POST /mandals/:id/members
        status, added_mem = self._req(
            "POST",
            f"/api/v1/mandals/{mandal_id}/members",
            {
                "name": "Chirag",
                "phoneNumber": "+91 98765 00001",
                "unitsCount": 1,
                "role": "MEMBER",
            },
            token=alice_token,
        )
        self.assertEqual(status, 201)
        self.assertEqual(added_mem["member"]["name"], "Chirag")

        # 6. Cycle reschedule persists and loan disbursement + dues + settlement work
        _, cycle_res = self._req(
            "GET", f"/api/v1/mandals/{mandal_id}/cycles/current", token=alice_token
        )
        cycle_id = cycle_res["cycle"]["id"]

        status, resched = self._req(
            "PATCH",
            f"/api/v1/mandals/{mandal_id}/cycles/{cycle_id}/reschedule",
            {
                "newMeetingDate": "2026-12-20T00:00:00.000Z",
                "multiplier": 2,
                "notes": "Diwali Double",
            },
            token=alice_token,
        )
        self.assertEqual(status, 200)
        self.assertEqual(resched["cycle"]["multiplier"], 2)
        self.assertEqual(resched["cycle"]["meetingDate"], "2026-12-20T00:00:00.000Z")
        self.assertEqual(resched["cycle"]["scheduledDate"], "2026-12-20T00:00:00.000Z")

        _, members_res = self._req(
            "GET", f"/api/v1/mandals/{mandal_id}/members", token=alice_token
        )
        bob_member = next(
            m for m in members_res["members"] if m["userId"] == bob_signup["user"]["id"]
        )

        status, loan_res = self._req(
            "POST",
            f"/api/v1/mandals/{mandal_id}/loans/disburse",
            {
                "memberId": bob_member["id"],
                "amount": 10000,
                "monthlyInterestRate": 1.5,
                "deductUpfrontInterest": True,
            },
            token=alice_token,
        )
        self.assertEqual(status, 201)
        self.assertEqual(loan_res["loan"]["netDisbursedAmount"], 9850.0)

        # Bob's dues: 3 units * 1000 * multiplier 2 = 6000; upfront loan interest = 0
        status, dues_res = self._req(
            "GET", f"/api/v1/mandals/{mandal_id}/my-dues", token=bob_token
        )
        self.assertEqual(status, 200)
        self.assertEqual(dues_res["dues"]["contributionDue"], 6000.0)
        self.assertEqual(dues_res["dues"]["loanInterestDue"], 0.0)

        # Record payment (with recordedAt for Flutter PaymentModel) and check settlement
        status, pay_res = self._req(
            "POST",
            f"/api/v1/mandals/{mandal_id}/cycles/{cycle_id}/record-payment",
            {
                "memberId": bob_member["id"],
                "contributionAmount": 6000.0,
                "loanInterestAmount": 0.0,
                "loanPrincipalRepaid": 2000.0,
            },
            token=alice_token,
        )
        self.assertEqual(status, 201)
        self.assertIn("recordedAt", pay_res["payment"])

        _, cycle_payments = self._req(
            "GET",
            f"/api/v1/mandals/{mandal_id}/cycles/{cycle_id}/payments",
            token=alice_token,
        )
        self.assertIn("recordedAt", cycle_payments["payments"][0])

        _, loans_after_pay = self._req(
            "GET", f"/api/v1/mandals/{mandal_id}/loans", token=alice_token
        )
        self.assertEqual(loans_after_pay["loans"][0]["remainingPrincipal"], 8000.0)

        status, settle_res = self._req(
            "GET", f"/api/v1/mandals/{mandal_id}/settlement-preview", token=bob_token
        )
        self.assertEqual(status, 200)
        settlement = settle_res["settlement"]
        self.assertEqual(settlement["totalContributionsCollected"], 6000.0)
        self.assertEqual(settlement["netPoolBalance"], 6150.0)
        self.assertEqual(settlement["totalActiveUnits"], 6)
        self.assertIn("payouts", settlement)
        self.assertIn("grossDividendShare", settlement["payouts"][0])

        # 7. Simulated server restart (new JsonStore instance on same file)
        self.app_ctx.store = JsonStore(self.db_path)
        status, signin_res = self._req(
            "POST",
            "/api/v1/auth/signin",
            {"email": "alice@example.com", "password": "Password1"},
        )
        self.assertEqual(status, 200)
        self.assertIn("token", signin_res)

        _, cycle_after_restart = self._req(
            "GET", f"/api/v1/mandals/{mandal_id}/cycles/current", token=alice_token
        )
        self.assertEqual(cycle_after_restart["cycle"]["multiplier"], 2)

    def test_auth_errors_otp_repay_and_account_delete(self):
        # Unauthenticated create mandal -> 401
        status, err = self._req("POST", "/api/v1/mandals", {"name": "Blocked"})
        self.assertEqual(status, 401)
        self.assertEqual(err["error"], "Unauthorized")

        # Invalid Bearer token -> 401
        status, _ = self._req(
            "POST", "/api/v1/mandals", {"name": "Blocked"}, token="bad.token.here"
        )
        self.assertEqual(status, 401)

        # OTP login flow
        status, otp_req = self._req(
            "POST", "/api/v1/auth/request-otp", {"phoneNumber": "+91 98765 43210"}
        )
        self.assertEqual(status, 200)
        status, otp_ver = self._req(
            "POST",
            "/api/v1/auth/verify-otp",
            {"phoneNumber": "+91 98765 43210", "otp": otp_req["otp"]},
        )
        self.assertEqual(status, 200)
        otp_token = otp_ver["token"]

        # Update profile name & delete account
        status, upd = self._req(
            "POST",
            "/api/v1/users/me/update-profile",
            {"name": "Ravi Updated"},
            token=otp_token,
        )
        self.assertEqual(status, 200)
        self.assertEqual(upd["user"]["name"], "Ravi Updated")

        status, _ = self._req("DELETE", "/api/v1/users/me", token=otp_token)
        self.assertEqual(status, 200)
        _, me_after_del = self._req("GET", "/api/v1/users/me", token=otp_token)
        self.assertIsNone(me_after_del["user"])

    def test_mandal_authorization_and_input_validation(self):
        _, alice = self._req(
            "POST",
            "/api/v1/auth/signup",
            {"name": "Alice", "email": "a2@example.com", "password": "Password1"},
        )
        _, bob = self._req(
            "POST",
            "/api/v1/auth/signup",
            {"name": "Bob", "email": "b2@example.com", "password": "Password2"},
        )
        _, charlie = self._req(
            "POST",
            "/api/v1/auth/signup",
            {"name": "Charlie", "email": "c2@example.com", "password": "Password3"},
        )
        a_tok, b_tok, c_tok = alice["token"], bob["token"], charlie["token"]

        _, m_res = self._req(
            "POST",
            "/api/v1/mandals",
            {"name": "Auth Mandal", "adminUnits": 1},
            token=a_tok,
        )
        mandal_id = m_res["mandal"]["id"]
        code = m_res["mandal"]["inviteCode"]

        # Unauthenticated or non-member cannot read mandal details/members
        s, _ = self._req("GET", f"/api/v1/mandals/{mandal_id}")
        self.assertEqual(s, 401)
        s, _ = self._req("GET", f"/api/v1/mandals/{mandal_id}/members", token=c_tok)
        self.assertEqual(s, 403)

        # Bob joins and Alice approves once; second accept must fail (409)
        _, j_res = self._req(
            "POST",
            "/api/v1/mandals/join-by-code",
            {"inviteCode": code, "unitsCount": 1},
            token=b_tok,
        )
        req_id = j_res["request"]["id"]

        # Bob (requester) cannot self-approve
        s, _ = self._req(
            "POST",
            f"/api/v1/mandals/{mandal_id}/join-requests/{req_id}/respond",
            {"action": "ACCEPT"},
            token=b_tok,
        )
        self.assertEqual(s, 403)

        s, _ = self._req(
            "POST",
            f"/api/v1/mandals/{mandal_id}/join-requests/{req_id}/respond",
            {"action": "ACCEPT"},
            token=a_tok,
        )
        self.assertEqual(s, 200)

        # Duplicate accept rejected
        s, _ = self._req(
            "POST",
            f"/api/v1/mandals/{mandal_id}/join-requests/{req_id}/respond",
            {"action": "ACCEPT"},
            token=a_tok,
        )
        self.assertEqual(s, 409)

        # Non-admin member Bob cannot add members or disburse loans
        s, _ = self._req(
            "POST",
            f"/api/v1/mandals/{mandal_id}/members",
            {"name": "Hack", "unitsCount": 1},
            token=b_tok,
        )
        self.assertEqual(s, 403)

        # Invalid numeric values return 400 instead of 500
        s, _ = self._req(
            "POST",
            f"/api/v1/mandals/{mandal_id}/members",
            {"name": "BadUnits", "unitsCount": "abc"},
            token=a_tok,
        )
        self.assertEqual(s, 400)


if __name__ == "__main__":
    unittest.main()
