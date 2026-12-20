"""Offline tests. Never call sudo, SSH, or Vercel."""
import io
import json
from pathlib import Path
import runpy
import sys
import unittest
from types import SimpleNamespace
from unittest.mock import patch


class AdapterTest(unittest.TestCase):
    def setUp(self):
        source = Path(__file__).with_name("vercel_retention_vps.py")
        self.assertTrue(source.read_bytes().startswith(b"#!/usr/bin/python3 -I\n"))
        with patch.dict(sys.modules, pwd=SimpleNamespace(getpwuid=lambda _: SimpleNamespace(
                pw_name="mylifegraph-matthias"))):
            self.adapter = runpy.run_path(str(source))
        self.calls = []
        self.user = {"username": "adminmylifegraph-2867", "id": "Bop3L2o2kihW6UzHULQqdaIx"}
        self.deployment = {"id": "dpl_Test", "projectId": "prj_TNZ5tOIyM3s2e43xLXRJlyrYfDzS",
                           "ownerId": "team_AwRAFUzs20r9FodIKqY7KwJq"}

    def execute(self, method="DELETE", path="/v13/deployments/dpl_Test", body=b""):
        def fake(cmd, **opts):
            self.assertNotIn("VERCEL_TOKEN", opts["env"])
            self.assertIn("--non-interactive", cmd)
            self.assertEqual(cmd[cmd.index("--scope")+1], "my-life-graph-s-projects")
            self.calls.append(cmd[cmd.index("-X")+1] if "-X" in cmd else "GET")
            data = {"user": self.user} if "/v2/user" in cmd else self.deployment
            return SimpleNamespace(returncode=0, stdout=json.dumps(data).encode())

        with patch("socket.gethostname", return_value="openclaw-01"), \
                patch("os.getuid", create=True, return_value=1234), patch("os.chdir"), \
                patch("subprocess.run", side_effect=fake), patch("tempfile.TemporaryDirectory") as temp, \
                patch.object(sys, "argv", ["retention", method, path]), \
                patch.object(sys, "stdin", SimpleNamespace(buffer=io.BytesIO(body))), \
                patch.object(sys, "stdout", SimpleNamespace(buffer=io.BytesIO())):
            temp.return_value.__enter__.return_value = "/tmp/mock"
            self.adapter["main"]()

    def test_denies_unknown_paths_methods_and_policies(self):
        for method, path in [("GET", "/v9/projects/other"), ("DELETE", "/v2/user"),
                             ("POST", "/v4/aliases"), ("GET", "/v4/aliases?limit=100&teamId=other")]:
            with self.assertRaises(SystemExit):
                self.execute(method, path)
        self.assertEqual(self.calls, [])
        path = "/v9/projects/" + self.deployment["projectId"] + "/deployment-expiration"
        with self.assertRaises(SystemExit):
            self.execute("PATCH", path, b'{"expiration":"0d"}')
        self.assertEqual(self.calls, ["GET"])

    def test_identity_checked_before_writes(self):
        self.user["id"] = "other"
        with self.assertRaisesRegex(SystemExit, "account"):
            self.execute()
        self.assertEqual(self.calls, ["GET"])

    def test_foreign_deployment_rejected(self):
        self.deployment["projectId"] = "other"
        with self.assertRaisesRegex(SystemExit, "owner"):
            self.execute()
        self.assertEqual(self.calls, ["GET", "GET"])

    def test_delete_checks_account_and_deployment(self):
        self.execute()
        self.assertEqual(self.calls, ["GET", "GET", "DELETE"])


if __name__ == "__main__":
    unittest.main()
