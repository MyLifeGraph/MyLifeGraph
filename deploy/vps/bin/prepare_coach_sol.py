"""Prepare one reviewable Sol profile from a verified CLI without using a login."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tempfile


def catalog(models: list[dict], slug: str, effort: str) -> bytes:
    if not re.fullmatch(r"gpt-[1-9][0-9]{0,2}\.[0-9]{1,3}-sol", slug):
        raise ValueError("Expected a numbered Sol model.")
    matches = [item for item in models if item["slug"] == slug]
    if len(matches) != 1:
        raise ValueError("Expected exactly one matching bundled model. Check CLI version.")
    model = matches[0].copy()
    if effort not in {level["effort"] for level in model["supported_reasoning_levels"]}:
        raise ValueError("Requested reasoning effort unavailable.")
    model.update(
        shell_type="disabled",
        apply_patch_tool_type=None,
        supports_search_tool=False,
        experimental_supported_tools=[],
        node_repl_disabled=True,
        multi_agent_version=None,
        tool_mode=None,
    )
    return (json.dumps({"models": [model]}, indent=2, ensure_ascii=False) + "\n").encode()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cli", type=Path, required=True)
    parser.add_argument("--model", required=True)
    parser.add_argument("--effort", choices=["low", "medium"], default="medium")
    parser.add_argument("--output-dir", type=Path, required=True)
    args = parser.parse_args()
    cli = args.cli.resolve(strict=True)
    pin = Path(__file__).resolve().parents[1] / "manifests/codex-cli.json"
    manifest = json.loads(pin.read_text(encoding="utf-8"))
    with tempfile.TemporaryDirectory() as home:
        def run(*flags: str) -> bytes:
            return subprocess.check_output(
                [str(cli), *flags], cwd=home, timeout=30,
                env={"PATH": "/usr/bin:/bin", "HOME": home, "CODEX_HOME": home},
            )
        if run("--version").decode().strip() != manifest["expected_version_output"]:
            parser.error("Use the CLI pinned in the reviewed VPS manifest.")
        data = json.loads(run("debug", "models", "--bundled"))
    content = catalog(data["models"], args.model, args.effort)
    name = f"{args.model}-codex-{manifest['version']}.json"
    with (args.output_dir / name).open("xb") as target:
        target.write(content)
    digest = hashlib.sha256(content).hexdigest()
    print(f'"{args.model}": SolProfile("{name}", "{digest}", "{args.effort}"),')


if __name__ == "__main__":
    main()
