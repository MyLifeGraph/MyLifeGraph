"""Offline test of the operator's signed artifact transfer."""
import hashlib
import io
import json
from pathlib import Path
import runpy
import tempfile
import unittest
import zipfile

module = runpy.run_path(str(Path(__file__).with_name("release_download.py")))
TAG = "v0.1.0-pilot.1-rc.55"
SHA = "a" * 40


class ReleaseDownloadTest(unittest.TestCase):
    def setUp(self):
        self.data = b"0123456789abcdefghijk"
        self.artifact = dict(id=45, size_in_bytes=len(self.data), expired=False,
                             digest="sha256:" + hashlib.sha256(self.data).hexdigest(),
                             name=f"MyLifeGraph-{TAG}-signed",
                             workflow_run=dict(head_sha=SHA, id=22))

    def api(self, path, *args):
        if path.startswith("actions/runs/22/artifacts?"):
            return json.dumps(dict(total_count=1, artifacts=[self.artifact]))
        self.assertEqual(path, "actions/artifacts/45/zip")
        if not args:
            return self.data
        start, end = map(int, args[1].split("=")[1].split("-"))
        return self.data[start:end + 1]

    def test_ranges_and_fallback(self):
        for api in (self.api, lambda path, *args: self.api(path)):
            self.assertEqual(module["download"]("22", TAG, SHA, api).read(), self.data)

    def test_drift_and_corruption(self):
        for key, value in (("expired", True), ("digest", "wrong"), ("name", "other"),
                           ("workflow_run", dict(head_sha="b" * 40, id=22)),
                           ("workflow_run", dict(head_sha=SHA, id=23))):
            with self.subTest(key=key):
                before = self.artifact[key]
                self.artifact[key] = value
                with self.assertRaises(ValueError):
                    module["download"]("22", TAG, SHA, self.api)
                self.artifact[key] = before

    def test_extract_exact_files_once(self):
        names = [f"MyLifeGraph-{TAG}.apk", f"MyLifeGraph-{TAG}.cdx.json",
                 "release-metadata.json", "SHA256SUMS"]
        for extra in (["../unknown"], []):
            archive = io.BytesIO()
            with zipfile.ZipFile(archive, "w") as bundle:
                for name in names + extra:
                    bundle.writestr(name, self.data)
            with tempfile.TemporaryDirectory() as root:
                if extra:
                    with self.assertRaises(ValueError):
                        module["unpack"](archive, TAG, Path(root))
                    self.assertFalse(list(Path(root).iterdir()))
                else:
                    module["unpack"](archive, TAG, Path(root))
                    for name in names:
                        self.assertEqual((Path(root) / name).read_bytes(), self.data)
                    with self.assertRaises(FileExistsError):
                        module["unpack"](archive, TAG, Path(root))


if __name__ == "__main__":
    unittest.main()
