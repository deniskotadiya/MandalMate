import os
import tempfile
import unittest

from db import JsonStore, PostgresStore, create_store


class TestJsonStore(unittest.TestCase):
    def setUp(self):
        self.tmpdir = tempfile.TemporaryDirectory()
        self.db_path = os.path.join(self.tmpdir.name, "db.json")
        self.store = JsonStore(self.db_path)
        self.store.init_schema()

    def tearDown(self):
        self.tmpdir.cleanup()

    def test_user_crud_and_delete(self):
        user = {
            "id": "user-1",
            "name": "Alice",
            "email": "alice@example.com",
            "password": "pbkdf2$salt$hash",
            "phoneNumber": "+91 98765 43210",
            "role": "MEMBER",
        }
        self.store.upsert_user(user)
        self.store.register_phone("+91 98765 43210")

        reloaded = JsonStore(self.db_path)
        self.assertEqual(reloaded.get_user_by_email("alice@example.com")["id"], "user-1")
        self.assertEqual(reloaded.get_user_by_id("user-1")["name"], "Alice")
        self.assertTrue(reloaded.is_phone_registered("+91 98765 43210"))

        reloaded.delete_user("user-1")
        self.assertIsNone(reloaded.get_user_by_id("user-1"))
        self.assertIsNone(reloaded.get_user_by_email("alice@example.com"))
        self.assertFalse(reloaded.is_phone_registered("+91 98765 43210"))

    def test_mandal_members_cycles_loans_payments_and_join_requests(self):
        mandal = {
            "id": "mandal-1",
            "name": "Patel Mandal",
            "creatorUserId": "user-1",
            "baseUnitAmount": 1000.0,
            "monthlyInterestRate": 1.5,
            "defaultMeetingDay": 10,
            "inviteCode": "MM-ABC12",
            "status": "ACTIVE",
            "totalUnits": 5,
            "memberCount": 1,
            "totalPoolCollected": 0.0,
            "totalActiveLoans": 0.0,
            "totalInterestEarned": 0.0,
            "isOngoing": False,
            "startedAt": None,
            "currentCycleNumber": 1,
            "previousCollectedPool": 0.0,
            "previousInterestEarned": 0.0,
        }
        admin_member = {
            "id": "mem-mandal-1-1",
            "mandalId": "mandal-1",
            "userId": "user-1",
            "name": "Alice (Admin)",
            "phoneNumber": "+91 98765 43210",
            "unitsCount": 5,
            "role": "ADMIN",
            "joinedAt": "2026-12-05T00:00:00Z",
            "activeLoanPrincipal": 0.0,
        }
        cycle = {
            "id": "cycle-mandal-1-1",
            "mandalId": "mandal-1",
            "cycleNumber": 1,
            "year": 2026,
            "month": 12,
            "meetingDate": "2026-12-10T00:00:00Z",
            "scheduledDate": "2026-12-10T00:00:00Z",
            "multiplier": 1,
            "status": "OPEN",
            "totalExpected": 5000.0,
            "totalCollected": 0.0,
            "notes": "Cycle 1",
        }
        self.store.create_mandal(mandal, [admin_member], [], cycle)

        self.assertEqual(len(self.store.list_user_mandals("user-1")), 1)
        self.assertEqual(self.store.get_mandal_by_code("mm-abc12")["id"], "mandal-1")

        loan = {
            "id": "loan-1",
            "mandalId": "mandal-1",
            "memberId": "mem-mandal-1-1",
            "memberName": "Alice (Admin)",
            "originalPrincipal": 10000.0,
            "remainingPrincipal": 10000.0,
            "monthlyInterestRate": 1.5,
            "disbursedDate": "2026-12-05T00:00:00Z",
            "deductUpfrontInterest": True,
            "upfrontInterestDeducted": 150.0,
            "netDisbursedAmount": 9850.0,
            "disbursedCycleNumber": 1,
            "status": "ACTIVE",
        }
        self.store.add_loan(loan)
        self.assertEqual(len(self.store.list_loans("mandal-1")), 1)

        payment = {
            "id": "pay-1",
            "mandalId": "mandal-1",
            "cycleId": "cycle-mandal-1-1",
            "memberId": "mem-mandal-1-1",
            "memberName": "Alice (Admin)",
            "contributionAmount": 5000.0,
            "loanInterestAmount": 0.0,
            "loanPrincipalRepaid": 0.0,
            "paymentMode": "CASH",
            "paidAt": "2026-12-05T00:00:00Z",
            "status": "CONFIRMED",
            "remarks": "Cash",
        }
        self.store.add_payment(payment)
        self.assertEqual(len(self.store.list_payments("cycle-mandal-1-1")), 1)
        self.assertEqual(
            len(self.store.list_member_payments("mandal-1", "mem-mandal-1-1")), 1
        )

        req = {
            "id": "req-1",
            "mandalId": "mandal-1",
            "mandalName": "Patel Mandal",
            "userId": "user-2",
            "userName": "Bob",
            "userEmail": "bob@example.com",
            "unitsCount": 2,
            "status": "PENDING",
            "createdAt": "2026-12-05T00:00:00Z",
        }
        self.store.upsert_join_request(req)
        self.assertEqual(len(self.store.list_join_requests_by_mandal("mandal-1")), 1)
        self.assertEqual(len(self.store.list_join_requests_by_user("user-2")), 1)

    def test_postgres_schema_contains_all_required_tables(self):
        sql = PostgresStore.SCHEMA_SQL
        for table in [
            "users",
            "active_otps",
            "registered_phones",
            "mandals",
            "members",
            "cycles",
            "loans",
            "payments",
            "join_requests",
        ]:
            self.assertIn(f"CREATE TABLE IF NOT EXISTS {table}", sql)

    def test_create_store_defaults_to_json_without_database_url(self):
        store = create_store(None, self.db_path)
        self.assertIsInstance(store, JsonStore)

    def test_postgres_cursor_discards_closed_connection_and_retries(self):
        class FakeOpError(Exception):
            pass

        class FakeConn:
            def __init__(self, fail_first=False):
                self.closed = 0
                self.fail_first = fail_first
                self.rolled_back = False

            def cursor(self, cursor_factory=None):
                conn = self

                class Cur:
                    def __enter__(self):
                        return self

                    def __exit__(self, *args):
                        return False

                    def execute(self, sql, params=None):
                        if conn.fail_first:
                            conn.closed = 1
                            raise FakeOpError("SSL connection has been closed unexpectedly")

                return Cur()

            def commit(self):
                pass

            def rollback(self):
                if self.closed:
                    raise RuntimeError("connection already closed")
                self.rolled_back = True

        bad_conn = FakeConn(fail_first=True)
        good_conn = FakeConn(fail_first=False)
        put_calls = []

        class FakePool:
            def __init__(self):
                self.conns = [bad_conn, good_conn]

            def getconn(self):
                return self.conns.pop(0)

            def putconn(self, conn, close=False):
                put_calls.append((conn, close))

        pg = object.__new__(PostgresStore)
        pg._psycopg2 = type("Mod", (), {"OperationalError": FakeOpError, "InterfaceError": FakeOpError})
        pg._extras = type("Extras", (), {"RealDictCursor": object})
        pg.pool = FakePool()

        with pg._cursor() as cur:
            cur.execute("SELECT 1")

        self.assertEqual(put_calls[0], (bad_conn, True))
        self.assertEqual(put_calls[1], (good_conn, False))


if __name__ == "__main__":
    unittest.main()
