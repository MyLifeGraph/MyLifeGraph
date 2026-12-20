#!/usr/bin/python3 -I
"""Root-owned CLI adapter for the existing openclaw-01 operator login."""
import json
import os
from pathlib import Path
import pwd
import re
import socket
import subprocess
import sys
import tempfile

ROOT = Path("/opt/mylifegraph-vercel-cli")
PROFILE = "mylifegraph-matthias"
SCOPE = "my-life-graph-s-projects"
PROJECT = r"(?:prj_TNZ5tOIyM3s2e43xLXRJlyrYfDzS|prj_GEg0siR9ZQH7y4kyvOCSnK0ocQ6H)"
POLICY = dict(expiration="1d", expirationProduction="1w", expirationCanceled="1d", expirationErrored="1d")


def validate(method, path):
    deployment = re.fullmatch(r"/v13/deployments/dpl_[a-zA-Z0-9]+", path)
    if method == "GET" and (
        deployment or path == "/v2/user"
        or re.fullmatch(rf"/v9/projects/{PROJECT}", path)
        or re.fullmatch(rf"/v6/deployments\?projectId={PROJECT}&limit=100(?:&until=\d+)?", path)
        or re.fullmatch(r"/v4/aliases\?limit=100(?:&until=\d+)?", path)
    ):
        return
    if method == "DELETE" and deployment:
        return
    if method == "PATCH" and re.fullmatch(rf"/v9/projects/{PROJECT}/deployment-expiration", path):
        return
    raise SystemExit("Unsupported Vercel retention request")


def main():
    if socket.gethostname().split(".")[0] != "openclaw-01" or len(sys.argv) != 3:
        raise SystemExit("Unexpected host or request")
    method, path = sys.argv[1:]
    validate(method, path)
    user = pwd.getpwuid(os.getuid()).pw_name
    if user == "ops":
        os.execv("/usr/bin/sudo", ["sudo", "-n", "-u", PROFILE, "/usr/bin/env", "-i",
                 "PATH=/usr/bin:/bin", "/usr/bin/python3", "-I", str(ROOT / "retention"), method, path])
    if user != PROFILE:
        raise SystemExit("Unexpected CLI identity")
    os.chdir(ROOT)
    with tempfile.TemporaryDirectory(prefix="mlg-vercel-", dir="/tmp") as work:
        env = dict(PATH="/usr/bin:/bin", HOME=work, TMPDIR=work, XDG_CONFIG_HOME=work,
                   XDG_CACHE_HOME=work, XDG_DATA_HOME=f"/home/{PROFILE}/.local/share",
                   CI="1", NO_UPDATE_NOTIFIER="1", VERCEL_TELEMETRY_DISABLED="1")

        def request(endpoint, *args, body=b""):
            result = subprocess.run(
                ["/usr/bin/node", str(ROOT / "node_modules/vercel/dist/vc.js"), "api",
                 endpoint, "--scope", SCOPE, "--raw", "--non-interactive", *args],
                env=env, input=body, capture_output=True, timeout=25,
            )
            if result.returncode:
                raise SystemExit("Vercel CLI request failed. Check VPS login and scope.")
            return result.stdout

        if path == "/v2/user" or method != "GET":
            account = json.loads(request("/v2/user"))["user"]
            if (account.get("id"), account.get("username")) != (
                "Bop3L2o2kihW6UzHULQqdaIx", "adminmylifegraph-2867"
            ):
                raise SystemExit("Unexpected Vercel account")
            if path == "/v2/user":
                print(json.dumps({"username": account["username"]}))
                return
        if method == "PATCH":
            if json.loads(sys.stdin.buffer.read(1024)) != POLICY:
                raise SystemExit("Unexpected retention policy")
            data = request(path, "-X", method, "--input", "-", body=json.dumps(POLICY).encode())
        elif method == "DELETE":
            detail = json.loads(request(path))
            if (detail.get("id") != path.rsplit("/", 1)[-1]
                    or not re.fullmatch(PROJECT, detail.get("projectId", ""))
                    or "team_AwRAFUzs20r9FodIKqY7KwJq" not in (
                        detail.get("ownerId"), (detail.get("team") or {}).get("id"))):
                raise SystemExit("Unexpected deployment owner")
            data = request(path, "-X", method, "--dangerously-skip-permissions")
        else:
            data = request(path)
        sys.stdout.buffer.write(data)


if __name__ == "__main__":
    main()
