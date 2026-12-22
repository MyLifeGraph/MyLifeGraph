import importlib.util
import json
from pathlib import Path
import unittest
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[3]
SPEC = importlib.util.spec_from_file_location(
    "prepare_coach_sol", ROOT / "deploy/vps/bin/prepare_coach_sol.py"
)
assert SPEC and SPEC.loader
PREPARE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PREPARE)


class SolCatalogTests(unittest.TestCase):
    def test_enabled_host_requires_a_single_matching_selection(self):
        script = (ROOT / "deploy/vps/bin/preflight_host.sh").read_text()
        helpers = script[script.index("fail() {"):script.index("config_value() {")]
        helpers += script[script.index("config_value() {"):].split("\n}", 1)[0] + "\n}\n"
        check = script[script.index("if grep -Eiq '^OPERATOR_CODEX_PILOT_ENABLED"):].split(
            "\nfi", 1
        )[0] + "\nfi"
        with tempfile.TemporaryDirectory() as home:
            work = Path(home)
            selected = "COACH_OPERATOR_MODEL=gpt-6.2-sol\n"
            for enabled, executor, ok in [
                ("true", selected, True), ("true", "", False),
                ("true", selected * 2, False), ("false", "", True),
                ("true", "COACH_OPERATOR_MODEL=gpt-6.1-sol\n", False),
            ]:
                (work / "api.env").write_text(f"OPERATOR_CODEX_PILOT_ENABLED={enabled}\n" + selected)
                (work / "executor.env").write_text(executor)
                result = subprocess.run(
                    ["bash", "-eu", "-c", helpers + check.replace("/etc/mylifegraph/", "./")],
                    cwd=work, capture_output=True,
                )
                self.assertEqual(result.returncode == 0, ok)

    def test_candidate_reproduces_reviewed_policy(self):
        path = ROOT / "services/ai_service/app/providers/codex_policy/gpt-6.2-sol-codex-0.179.0.json"
        models = json.loads(path.read_bytes())["models"]
        models[0].update(shell_type="default", supports_search_tool=True, tool_mode="unsafe")
        self.assertEqual(PREPARE.catalog(models, "gpt-6.2-sol", "medium"), path.read_bytes())

    def test_rejects_missing_duplicate_invalid_or_unsupported(self):
        slug = "gpt-6.2-sol"
        model = {"slug": slug, "supported_reasoning_levels": [{"effort": "low"}]}
        for models, name in [([], slug), ([model, model], slug), ([model], slug),
                             ([dict(model, slug="bad")], "bad")]:
            with self.assertRaises(ValueError):
                PREPARE.catalog(models, name, "medium")
