"""Download an immutable Actions archive in bounded ranges. No disk cache."""
import hashlib
import io
import json
import re
import shutil
import subprocess
import sys
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

REPO = "MyLifeGraph/MyLifeGraph"
MAX_SIZE = 256 * 1024 * 1024


def gh_api(path, *args):
    return subprocess.run(
        ["gh", "api", f"repos/{REPO}/{path}", *args], check=True,
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=300,
    ).stdout


def download(run_id, tag, sha, api=gh_api):
    if not (re.fullmatch(r"[1-9]\d*", run_id) and re.fullmatch(r"[a-f0-9]{40}", sha)
            and re.fullmatch(r"v0\.1\.0-pilot\.1-rc\.[1-9]\d*", tag)):
        raise ValueError("Invalid signed release identity")
    name = f"MyLifeGraph-{tag}-signed"
    result = json.loads(api(f"actions/runs/{run_id}/artifacts?name={name}"))
    [artifact] = result["artifacts"]
    size = artifact["size_in_bytes"]
    if (result["total_count"] != 1 or artifact["expired"] is not False
            or artifact["name"] != name or artifact["workflow_run"]["head_sha"] != sha
            or artifact["workflow_run"]["id"] != int(run_id)
            or not isinstance(artifact["id"], int) or not 4 <= size <= MAX_SIZE):
        raise ValueError("Unexpected signed artifact metadata")

    endpoint = f"actions/artifacts/{artifact['id']}/zip"

    def part(i):
        start, end = size * i // 4, size * (i + 1) // 4
        data = api(endpoint, "-H", f"Range: bytes={start}-{end - 1}")
        return data if len(data) in (end - start, size) else None

    try:
        with ThreadPoolExecutor(max_workers=4) as pool:
            parts = list(pool.map(part, range(4)))
        # A proxy can ignore Range. Use one whole response only if verified.
        full = next((chunk for chunk in parts if chunk and len(chunk) == size), None)
        data = full or (b"".join(parts) if all(parts) else api(endpoint))
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
        data = api(endpoint)
    if len(data) != size or artifact["digest"] != "sha256:" + hashlib.sha256(data).hexdigest():
        raise ValueError("Actions archive SHA-256 mismatch")
    return io.BytesIO(data)


def unpack(archive, tag, directory):
    names = [f"MyLifeGraph-{tag}.apk", f"MyLifeGraph-{tag}.cdx.json",
             "SHA256SUMS", "release-metadata.json"]
    with zipfile.ZipFile(archive) as bundle:
        if sorted(bundle.namelist()) != sorted(names) or sum(
                member.file_size for member in bundle.infolist()) > MAX_SIZE:
            raise ValueError("Unexpected release archive contents")
        for name in names:
            with bundle.open(name) as src, (directory / name).open("xb") as dst:
                shutil.copyfileobj(src, dst, 1024 * 1024)


if __name__ == "__main__":
    run, release, commit, dest = sys.argv[1:]
    unpack(download(run, release, commit), release, Path(dest))
