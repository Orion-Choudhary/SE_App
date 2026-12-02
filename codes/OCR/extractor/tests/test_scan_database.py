import gc
import importlib
import io
import sys
import tempfile
import unittest
from contextlib import closing
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import database
from security import generate_token


class ScanDatabaseTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        directory = Path(temporary.name)

        database_path = patch.object(database, "DB_PATH", directory / "willow.db")
        database_path.start()
        self.addCleanup(database_path.stop)
        self.api = importlib.import_module("api_server")
        database.init_db()

        uploads = directory / "uploads"
        uploads.mkdir()
        for override in (
            patch.object(self.api, "UPLOADS_DIR", uploads),
            patch.object(self.api, "search_by_name", return_value=None),
        ):
            override.start()
            self.addCleanup(override.stop)
        self.client = self.api.app.test_client()

    def _headers(self, email):
        return {"Authorization": f"Bearer {generate_token(1, 'demo', email)}"}

    def _create_account(self):
        with closing(database.get_db_connection()) as conn, conn:
            conn.execute(
                "INSERT INTO users (username, email, password_hash) VALUES (?, ?, ?)",
                ("current", "current@example.invalid", "unused"),
            )

    def test_old_session_after_database_reset_can_scan_as_guest(self):
        headers = self._headers("before-reset@example.invalid")
        self.assertEqual(self.client.get("/api/auth/me", headers=headers).status_code, 401)

        was_enabled = gc.isenabled()
        gc.disable()
        try:
            manual = self.client.post(
                "/api/analyze", headers=headers, json={"ingredients": ["salt"]}
            )
            self.assertEqual(manual.status_code, 200)
            self.assertNotIn("scan_id", manual.json)
        finally:
            if was_enabled:
                gc.enable()
            gc.collect()

        label = Path(__file__).parent / "sample_images" / "test_label.png"
        extractor = SimpleNamespace(
            extract=lambda _: SimpleNamespace(
                raw_text="Ingredients: Wheat Flour, Palm Oil, Salt",
                provider="fixture",
                confidence=0.95,
            )
        )
        with patch.object(self.api, "get_extractor", return_value=extractor):
            photo = self.client.post(
                "/api/scan-and-analyze",
                headers=headers,
                data={"image": (io.BytesIO(label.read_bytes()), "label.png")},
            )
        self.assertEqual(photo.status_code, 200)
        self.assertNotIn("scan_id", photo.json)
        with closing(database.get_db_connection()) as conn:
            self.assertIsNone(conn.execute("SELECT user_id FROM extractions").fetchone()[0])

    def test_reused_id_only_accepts_the_current_account(self):
        self._create_account()
        previous = self._headers("before-reset@example.invalid")
        current = self._headers("current@example.invalid")

        self.assertEqual(self.client.get("/api/history", headers=previous).status_code, 401)
        guest = self.client.post(
            "/api/analyze", headers=previous, json={"ingredients": ["salt"]}
        )
        self.assertEqual(guest.status_code, 200)
        self.assertNotIn("scan_id", guest.json)

        signed_in = self.client.post(
            "/api/analyze", headers=current, json={"ingredients": ["salt"]}
        )
        self.assertEqual(signed_in.status_code, 200)
        history = self.client.get("/api/history", headers=current)
        self.assertEqual(history.status_code, 200)
        self.assertEqual(
            [row["id"] for row in history.json["history"]], [signed_in.json["scan_id"]]
        )


if __name__ == "__main__":
    unittest.main()
