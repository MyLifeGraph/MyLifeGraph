import asyncio
import hashlib
import json
import os
import shutil
from pathlib import Path

import pytest

import app.providers.local_codex as local_codex_module
from app.analysis_image import analysis_image_revision
from app.core.config import Settings
from app.core.private_files import PrivateFileCleanupError
from app.providers.base import CoachProviderError
from app.providers.local_codex import (
    LocalCodexCoachProvider,
    ProcessResult,
    _expected_analysis_revision,
    _validate_agent_event_line,
)


GLOBAL_HELP = b" ".join(
    [
        b"--ask-for-approval",
        b"--disable",
        b"--strict-config",
        b"--sandbox",
        b"--cd",
    ],
)
EXEC_HELP = b" ".join(
    [
        b"--ephemeral",
        b"--ignore-user-config",
        b"--ignore-rules",
        b"--skip-git-repo-check",
        b"--output-schema",
        b"--output-last-message",
        b"--json",
    ],
)
FEATURES = b"""shell_tool stable true
unified_exec stable true
fast_mode stable false
apps stable true
web_search stable false
collab stable false
"""


def test_analysis_image_revision_is_path_independent_and_content_bound(
    tmp_path: Path,
) -> None:
    first = tmp_path / "first"
    second = tmp_path / "nested" / "second"
    for root in (first, second):
        root.mkdir(parents=True)
        (root / "Dockerfile").write_text("FROM scratch\n", encoding="utf-8")
        (root / "requirements.txt").write_text(
            "example==1 --hash=sha256:" + "a" * 64 + "\n",
            encoding="utf-8",
        )
        (root / "runner.py").write_text("print('ok')\n", encoding="utf-8")

    assert analysis_image_revision(first) == analysis_image_revision(second)
    (second / "runner.py").write_text("print('changed')\n", encoding="utf-8")
    assert analysis_image_revision(first) != analysis_image_revision(second)


def test_fixed_model_catalog_preserves_upstream_model_metadata() -> None:
    catalog = json.loads(local_codex_module._TOOL_CATALOG_PATH.read_text(encoding="utf-8"))
    assert len(catalog["models"]) == 1
    model = catalog["models"][0]
    assert model["slug"] == "gpt-5.5"
    assert model["apply_patch_tool_type"] is None
    assert model["shell_type"] == "disabled"
    assert model["supports_search_tool"] is False
    assert model["experimental_supported_tools"] == []
    restored = {
        **model,
        "apply_patch_tool_type": "freeform",
        "shell_type": "unified_exec",
        "supports_search_tool": True,
    }
    # Canonical hash of the full original entry from rust-v0.153.4. Restoring
    # only tool fields must reproduce all instruction/tier/context metadata.
    digest = hashlib.sha256(
        json.dumps(restored, sort_keys=True, separators=(",", ":")).encode()
    ).hexdigest()
    assert digest == "7f58c0111030d056fb293b7280e5352340a48ccf9fe7a62ba59589cbc9618367"
    assert local_codex_module._tool_catalog_valid()


def test_operator_cannot_launch_unreviewed_sol() -> None:
    with pytest.raises(ValueError, match="reviewed operator profile"):
        Settings(_env_file=None, COACH_OPERATOR_MODEL="gpt-6.3-sol")


@pytest.mark.parametrize("slug", local_codex_module.SOL_PROFILES)
def test_standard_model_catalog_disables_native_tools_and_is_hash_bound(slug: str) -> None:
    catalog = json.loads(local_codex_module._catalog_path(slug).read_text(encoding="utf-8"))
    assert len(catalog["models"]) == 1
    model = catalog["models"][0]
    assert model["slug"] == slug
    assert local_codex_module.SOL_PROFILES[slug].reasoning in {
        item["effort"] for item in model["supported_reasoning_levels"]
    }
    assert model["shell_type"] == "disabled"
    assert model["apply_patch_tool_type"] is None
    assert model["supports_search_tool"] is False
    assert model["experimental_supported_tools"] == []
    assert model["tool_mode"] is None
    assert model["multi_agent_version"] is None
    assert model["node_repl_disabled"] is True
    assert local_codex_module._tool_catalog_valid(slug)
    assert not local_codex_module._tool_catalog_valid("unknown")


def _settings(**overrides) -> Settings:
    values = {
        "APP_ENV": "development",
        "USE_MOCK_DATA": False,
        "COACH_PROVIDER": "local_codex_oauth",
        "LOCAL_CODEX_ENABLED": True,
        "LOCAL_CODEX_BIN": "codex",
        "LOCAL_CODEX_MODEL": "gpt-5.5",
        "SUPABASE_URL": "http://127.0.0.1:54321",
        "SUPABASE_SECRET_KEY": "sb_secret_backend-secret",
        "SUPABASE_SERVICE_ROLE_KEY": "backend-secret",
        "COACH_ANALYSIS_DOCKER_BIN": "/usr/bin/docker",
        "COACH_ANALYSIS_IMAGE": "mylifegraph-coach-analysis:1",
    }
    values.update(overrides)
    return Settings(**values)


class AgentRunner:
    def __init__(
        self,
        *,
        features: bytes = FEATURES,
        model: str = "gpt-5.5",
        docker_available: bool = True,
        image_available: bool = True,
        image_revision: str | None = None,
    ):
        self.features = features
        self.model = model
        self.docker_available = docker_available
        self.image_available = image_available
        self.image_revision = image_revision or _expected_analysis_revision()
        self.calls: list[tuple[list[str], dict[str, object]]] = []

    async def __call__(self, argv, **kwargs) -> ProcessResult:
        self.calls.append((list(argv), kwargs))
        if argv[1:2] in (["version"], ["--version"]):
            return ProcessResult(
                0 if self.docker_available else 1,
                (b"codex-cli 0.147.0" if argv[1:2] == ["--version"] else b"27.0.0")
                if self.docker_available
                else b"",
                b"",
            )
        if argv[1:3] == ["image", "inspect"]:
            if not self.image_available:
                return ProcessResult(1, b"", b"image missing")
            return ProcessResult(0, (self.image_revision or "").encode(), b"")
        if argv[1:3] == ["container", "rm"]:
            return ProcessResult(0, b"", b"")
        if argv[1:3] == ["container", "ls"]:
            return ProcessResult(0, b"", b"")
        if argv[-1] == "--help" and argv[-2] == "exec":
            return ProcessResult(0, EXEC_HELP, b"")
        if argv[-1] == "--help":
            return ProcessResult(0, GLOBAL_HELP, b"")
        if argv[-2:] == ["features", "list"]:
            return ProcessResult(0, self.features, b"")
        if argv[-2:] == ["login", "status"]:
            return ProcessResult(0, b"Logged in using ChatGPT subscription", b"")

        output = {
            "reply": "The available records do not support that premise.",
            "uncertainty": {
                "level": "medium",
                "reason": "Several periods contain no matching observations.",
            },
            "safety": {"classification": "normal"},
        }
        output_path = Path(argv[argv.index("--output-last-message") + 1])
        output_path.write_text(
            json.dumps(output, separators=(",", ":")),
            encoding="utf-8",
        )
        events = "\n".join(
            [
                json.dumps({"type": "thread.started", "thread_id": "redacted"}),
                json.dumps({"type": "turn.started", "model": self.model}),
                json.dumps(
                    {
                        "type": "item.completed",
                        "item": {
                            "id": "tool-1",
                            "type": "mcp_tool_call",
                            "server": "coach_data",
                            "tool": "query_data",
                            "status": "completed",
                        },
                    },
                ),
                json.dumps(
                    {
                        "type": "item.completed",
                        "item": {
                            "id": "answer-1",
                            "type": "agent_message",
                            "text": json.dumps(output, separators=(",", ":")),
                        },
                    },
                ),
                json.dumps({"type": "turn.completed", "usage": {}}),
            ],
        )
        validator = kwargs["stdout_line_validator"]
        for line in events.encode().splitlines():
            validator(line)
        return ProcessResult(0, events.encode(), b"")


def test_agent_invocation_requires_gpt55_fast_and_only_personal_data_mcp(
    tmp_path: Path,
) -> None:
    runner = AgentRunner()
    provider = LocalCodexCoachProvider(
        _settings(),
        runner=runner,
        executable_resolver=lambda _: "/usr/bin/codex",
        environ={
            "HOME": "/home/test",
            "CODEX_HOME": "/home/test/.codex",
            "PATH": "/usr/bin",
            "SUPABASE_SECRET_KEY": "must-not-leak",
            "SUPABASE_SERVICE_ROLE_KEY": "must-not-leak",
            "SCHEDULED_REFRESH_TOKEN": "must-not-leak",
            "OPENAI_API_KEY": "must-not-leak",
        },
    )
    snapshot = tmp_path / "personal.sqlite"
    snapshot.write_bytes(b"immutable snapshot")
    trace = tmp_path / "trace.jsonl"

    capability = asyncio.run(provider.capability())
    result = asyncio.run(
        provider.respond_agent(
            prompt="Answer this free question.",
            snapshot_path=snapshot,
            trace_path=trace,
        ),
    )

    assert capability.state == "ready"
    assert capability.model_requested == "gpt-5.5"
    assert result.output.reply.startswith("The available records")
    assert result.model_reported == "gpt-5.5"

    argv, options = runner.calls[-1]
    assert argv[argv.index("--model") + 1] == "gpt-5.5"
    configs = [argv[index + 1] for index, value in enumerate(argv) if value == "-c"]
    assert f"model_catalog_json={json.dumps(str(local_codex_module._TOOL_CATALOG_PATH))}" in configs
    assert 'web_search="disabled"' in configs
    assert "tools.update_plan.enabled=false" in configs
    assert "tools.experimental_request_user_input.enabled=false" in configs
    assert 'service_tier="fast"' in configs
    assert "features.fast_mode=true" in configs
    assert "mcp_servers.coach_data.required=true" in configs
    assert (
        "mcp_servers.coach_data.enabled_tools="
        '["inspect_data","query_data","run_python"]'
    ) in configs
    assert 'mcp_servers.coach_data.default_tools_approval_mode="approve"' in configs
    assert any(value.startswith("mcp_servers.coach_data.command=") for value in configs)
    assert any(
        value
        == "mcp_servers.coach_data.env.COACH_SNAPSHOT_PATH=" + json.dumps(str(snapshot))
        for value in configs
    )
    assert any(
        value == "mcp_servers.coach_data.env.COACH_TRACE_PATH=" + json.dumps(str(trace))
        for value in configs
    )
    mcp_home_values = [
        json.loads(value.split("=", 1)[1])
        for value in configs
        if value.startswith("mcp_servers.coach_data.env.HOME=")
    ]
    assert len(mcp_home_values) == 1
    assert mcp_home_values[0] != "/home/test"
    assert Path(mcp_home_values[0]).name == "mcp-home"
    assert not Path(mcp_home_values[0]).exists()
    assert (
        "mcp_servers.coach_data.env.CODEX_HOME=" + json.dumps(mcp_home_values[0])
    ) in configs
    container_state = trace.with_name("coach-analysis-container.name")
    assert (
        "mcp_servers.coach_data.env.COACH_CONTAINER_STATE_PATH="
        + json.dumps(str(container_state))
    ) in configs
    assert not container_state.exists()
    assert not any(
        value.startswith("mcp_servers.") and ".coach_data" not in value
        for value in configs
    )
    disabled = {
        argv[index + 1] for index, value in enumerate(argv) if value == "--disable"
    }
    assert disabled == {
        "apps",
        "collab",
        "shell_tool",
        "unified_exec",
        "web_search",
    }
    assert "fast_mode" not in disabled
    assert argv[argv.index("--sandbox") + 1] == "read-only"
    assert "--ask-for-approval" in argv
    assert argv[argv.index("--ask-for-approval") + 1] == "never"
    assert "--ignore-user-config" in argv
    assert "--ignore-rules" in argv
    assert options["timeout_seconds"] == 180
    assert options["env"] == {
        "HOME": "/home/test",
        "CODEX_HOME": "/home/test/.codex",
        "PATH": "/usr/bin",
    }
    docker_calls = [
        call_options
        for call_argv, call_options in runner.calls
        if call_argv[0] == "/usr/bin/docker"
    ]
    assert docker_calls
    assert all("CODEX_HOME" not in call["env"] for call in docker_calls)
    assert all(call["env"]["HOME"] != "/home/test" for call in docker_calls)


def test_capability_fails_honestly_when_fast_mode_is_unavailable() -> None:
    runner = AgentRunner(
        features=b"shell_tool stable true\nunified_exec stable true\n",
    )
    provider = LocalCodexCoachProvider(
        _settings(),
        runner=runner,
        executable_resolver=lambda _: "/usr/bin/codex",
    )

    capability = asyncio.run(provider.capability())

    assert capability.state == "unavailable"
    assert capability.reason_code == "fast_mode_unavailable"


@pytest.mark.parametrize("kind", ["missing", "modified", "symlink", "oversized", "fifo"])
def test_tool_catalog_failure_prevents_cli_preflight(tmp_path, monkeypatch, kind):
    original = local_codex_module._TOOL_CATALOG_PATH
    path = tmp_path / "catalog.json"
    if kind == "modified":
        path.write_bytes(original.read_bytes() + b" ")
    elif kind == "symlink":
        path.symlink_to(original)
    elif kind == "oversized":
        path.write_bytes(b" " * 131_073)
    elif kind == "fifo":
        os.mkfifo(path)
    monkeypatch.setattr(local_codex_module, "_TOOL_CATALOG_PATH", path)
    runner = AgentRunner()
    provider = LocalCodexCoachProvider(
        _settings(), runner=runner, executable_resolver=lambda _: "/usr/bin/codex"
    )
    capability = asyncio.run(provider.capability())
    assert capability.reason_code == "tool_free_unavailable"
    assert capability.state == "unavailable"
    assert runner.calls == []


def test_cached_readiness_cannot_bypass_changed_tool_catalog(tmp_path, monkeypatch):
    path = tmp_path / "catalog.json"
    path.write_bytes(local_codex_module._TOOL_CATALOG_PATH.read_bytes())
    monkeypatch.setattr(local_codex_module, "_TOOL_CATALOG_PATH", path)
    runner = AgentRunner()
    provider = LocalCodexCoachProvider(
        _settings(), runner=runner, executable_resolver=lambda _: "/usr/bin/codex"
    )
    assert asyncio.run(provider.capability()).state == "ready"
    previous_calls = len(runner.calls)
    path.write_text("{}")
    with pytest.raises(CoachProviderError) as result:
        asyncio.run(provider.respond_agent(
            prompt="synthetic", snapshot_path=tmp_path / "snapshot.sqlite",
            trace_path=tmp_path / "trace.jsonl",
        ))
    assert result.value.code == "tool_free_unavailable"
    assert len(runner.calls) == previous_calls
    with pytest.raises(CoachProviderError):
        provider._response_argv(str(tmp_path))


@pytest.mark.parametrize(
    ("runner", "reason_code"),
    [
        (
            AgentRunner(docker_available=False),
            "analysis_runtime_unavailable",
        ),
        (
            AgentRunner(image_available=False),
            "analysis_image_unavailable",
        ),
        (
            AgentRunner(image_revision="0" * 64),
            "analysis_image_stale",
        ),
    ],
)
def test_capability_fails_honestly_for_missing_or_stale_analysis_image(
    runner: AgentRunner,
    reason_code: str,
) -> None:
    provider = LocalCodexCoachProvider(
        _settings(),
        runner=runner,
        executable_resolver=lambda _: "/usr/bin/codex",
    )

    capability = asyncio.run(provider.capability())

    assert capability.state == "unavailable"
    assert capability.reason_code == reason_code


def test_agent_cancellation_force_removes_and_verifies_turn_container(
    tmp_path: Path,
) -> None:
    container_name = "mylifegraph-coach-analysis-" + ("a" * 32)

    class CancellingRunner(AgentRunner):
        def __init__(self) -> None:
            super().__init__()
            self.agent_started = asyncio.Event()
            self.agent_workdir: str | None = None
            self.container_state_path: Path | None = None

        async def __call__(self, argv, **kwargs) -> ProcessResult:
            if "--output-last-message" in argv:
                self.calls.append((list(argv), kwargs))
                configs = [
                    argv[index + 1] for index, value in enumerate(argv) if value == "-c"
                ]
                state_setting = next(
                    value
                    for value in configs
                    if value.startswith(
                        "mcp_servers.coach_data.env.COACH_CONTAINER_STATE_PATH=",
                    )
                )
                self.container_state_path = Path(
                    json.loads(state_setting.split("=", 1)[1]),
                )
                self.container_state_path.write_text(
                    container_name + "\n",
                    encoding="ascii",
                )
                self.agent_workdir = kwargs["cwd"]
                self.agent_started.set()
                await asyncio.Future()
            return await super().__call__(argv, **kwargs)

    async def run() -> CancellingRunner:
        runner = CancellingRunner()
        provider = LocalCodexCoachProvider(
            _settings(),
            runner=runner,
            executable_resolver=lambda _: "/usr/bin/codex",
            environ={
                "HOME": "/home/test",
                "CODEX_HOME": "/home/test/.codex",
                "PATH": "/usr/bin",
            },
        )
        snapshot = tmp_path / "personal.sqlite"
        snapshot.write_bytes(b"immutable snapshot")
        task = asyncio.create_task(
            provider.respond_agent(
                prompt="question",
                snapshot_path=snapshot,
                trace_path=tmp_path / "trace.jsonl",
            ),
        )
        await asyncio.wait_for(runner.agent_started.wait(), timeout=1)
        task.cancel()
        with pytest.raises(asyncio.CancelledError):
            await task
        return runner

    runner = asyncio.run(run())

    cleanup_argv = [
        argv
        for argv, _options in runner.calls
        if argv[1:3] in (["container", "rm"], ["container", "ls"])
    ]
    assert cleanup_argv == [
        [
            "/usr/bin/docker",
            "container",
            "rm",
            "--force",
            container_name,
        ],
        [
            "/usr/bin/docker",
            "container",
            "ls",
            "--all",
            "--filter",
            f"name=^/{container_name}$",
            "--format",
            "{{.Names}}",
        ],
    ]
    assert runner.container_state_path is not None
    assert not runner.container_state_path.exists()
    assert runner.agent_workdir is not None
    assert not Path(runner.agent_workdir).exists()


def test_agent_fails_honestly_when_private_workdir_cannot_be_removed(
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    runner = AgentRunner()
    provider = LocalCodexCoachProvider(
        _settings(),
        runner=runner,
        executable_resolver=lambda _: "/usr/bin/codex",
    )
    snapshot = tmp_path / "personal.sqlite"
    snapshot.write_bytes(b"immutable snapshot")

    async def fail_cleanup(
        path: Path,
        *,
        expected_name_prefix: str,
    ) -> None:
        assert path.name.startswith(expected_name_prefix)
        raise PrivateFileCleanupError("simulated retained private output")

    monkeypatch.setattr(
        local_codex_module,
        "remove_private_directory_despite_cancellation",
        fail_cleanup,
    )
    agent_workdir: Path | None = None
    try:
        with pytest.raises(CoachProviderError) as caught:
            asyncio.run(
                provider.respond_agent(
                    prompt="question",
                    snapshot_path=snapshot,
                    trace_path=tmp_path / "trace.jsonl",
                ),
            )

        assert caught.value.code == "provider_failure"
        assert "securely remove private turn files" in str(caught.value)
        agent_call = next(
            options for argv, options in runner.calls if "--output-last-message" in argv
        )
        agent_workdir = Path(str(agent_call["cwd"]))
        assert agent_workdir.exists()
    finally:
        if agent_workdir is not None:
            shutil.rmtree(agent_workdir, ignore_errors=True)


@pytest.mark.parametrize("model", ["gpt-5.5", "gpt-6.1-sol", "gpt-6.2-sol"])
def test_operator_executor_mode_needs_no_supabase_secret_and_filters_children(
    tmp_path: Path,
    model: str,
) -> None:
    runner = AgentRunner(model=model)
    settings = Settings(
        _env_file=None,
        APP_ENV="staging",
        USE_MOCK_DATA=False,
        OPERATOR_CODEX_PILOT_ENABLED=True,
        COACH_OPERATOR_MODEL=model,
        LOCAL_CODEX_BIN="codex",
        LOCAL_CODEX_EXPECTED_VERSION="0.147.0",
        COACH_ANALYSIS_DOCKER_BIN="/usr/bin/docker",
        COACH_ANALYSIS_DOCKER_HOST="unix:///run/user/1234/docker.sock",
        COACH_ANALYSIS_IMAGE="mylifegraph-coach-analysis:1",
    )
    provider = LocalCodexCoachProvider(
        settings,
        runner=runner,
        environ={
            "CODEX_HOME": "/executor/codex",
            "HOME": "/executor",
            "PATH": "/usr/bin",
            "XDG_RUNTIME_DIR": "/run/user/1234",
            "SUPABASE_SECRET_KEY": "must-not-reach-a-child",
            "SCHEDULED_REFRESH_TOKEN": "must-not-reach-a-child",
        },
        executable_resolver=lambda _: "/usr/bin/codex",
        operator_executor=True,
    )

    capability = asyncio.run(provider.capability())
    snapshot = tmp_path / "operator.sqlite"
    snapshot.write_bytes(b"operator snapshot")
    asyncio.run(
        provider.respond_agent(
            prompt="Answer the bounded operator question.",
            snapshot_path=snapshot,
            trace_path=tmp_path / "operator-trace.jsonl",
        ),
    )

    assert capability.state == "ready"
    assert capability.model_requested == model
    assert runner.calls
    assert all(
        "SUPABASE_SECRET_KEY" not in options["env"]
        and "SCHEDULED_REFRESH_TOKEN" not in options["env"]
        for _, options in runner.calls
    )
    codex_calls = [
        (argv, options)
        for argv, options in runner.calls
        if argv[0] == "/usr/bin/codex"
    ]
    assert codex_calls
    assert all("DOCKER_HOST" not in options["env"] for _, options in codex_calls)
    assert all("XDG_RUNTIME_DIR" not in options["env"] for _, options in codex_calls)
    agent_argv = next(
        argv for argv, _ in codex_calls if "--output-last-message" in argv
    )
    configs = [
        agent_argv[index + 1]
        for index, value in enumerate(agent_argv)
        if value == "-c"
    ]
    assert agent_argv[agent_argv.index("--model") + 1] == model
    effort = [arg for arg in configs if arg.startswith("model_reasoning_effort=")]
    expected = {"gpt-6.1-sol": "low", "gpt-6.2-sol": "medium"}
    assert effort == ([f'model_reasoning_effort="{expected[model]}"'] if model in expected else [])
    assert ('service_tier="default"' if model != "gpt-5.5" else 'service_tier="fast"') in configs
    assert ("features.fast_mode=false" if model != "gpt-5.5" else "features.fast_mode=true") in configs
    assert (
        "mcp_servers.coach_data.env.DOCKER_HOST="
        + json.dumps("unix:///run/user/1234/docker.sock")
    ) in configs
    docker_calls = [
        options for argv, options in runner.calls if argv[0] == "/usr/bin/docker"
    ]
    assert docker_calls
    assert all(
        options["env"].get("DOCKER_HOST")
        == "unix:///run/user/1234/docker.sock"
        for options in docker_calls
    )


def test_operator_executor_rejects_unpinned_cli_version() -> None:
    runner = AgentRunner()
    provider = LocalCodexCoachProvider(
        Settings(
            _env_file=None,
            APP_ENV="staging",
            USE_MOCK_DATA=False,
            OPERATOR_CODEX_PILOT_ENABLED=True,
            LOCAL_CODEX_BIN="codex",
            LOCAL_CODEX_EXPECTED_VERSION="0.146.0",
            COACH_ANALYSIS_DOCKER_BIN="/usr/bin/docker",
            COACH_ANALYSIS_IMAGE="mylifegraph-coach-analysis:1",
        ),
        runner=runner,
        executable_resolver=lambda _: "/usr/bin/codex",
        operator_executor=True,
    )

    capability = asyncio.run(provider.capability())

    assert capability.state == "unavailable"
    assert capability.reason_code == "unsupported_cli"
    assert runner.calls[0][0] == ["/usr/bin/codex", "--version"]


def test_agent_rejects_model_fallback_or_mismatched_report(tmp_path: Path) -> None:
    wrong_configuration = LocalCodexCoachProvider(
        _settings(LOCAL_CODEX_MODEL="gpt-5.4"),
        runner=AgentRunner(),
        executable_resolver=lambda _: "/usr/bin/codex",
    )
    with pytest.raises(CoachProviderError) as configured:
        asyncio.run(
            wrong_configuration.respond_agent(
                prompt="question",
                snapshot_path=Path("/tmp/snapshot"),
                trace_path=Path("/tmp/trace"),
            ),
        )
    assert configured.value.code == "unavailable_model"

    async def run_mismatch() -> None:
        runner = AgentRunner(model="gpt-5.4")
        provider = LocalCodexCoachProvider(
            _settings(),
            runner=runner,
            executable_resolver=lambda _: "/usr/bin/codex",
        )
        with pytest.raises(CoachProviderError) as reported:
            await provider.respond_agent(
                prompt="question",
                snapshot_path=tmp_path / "snapshot",
                trace_path=tmp_path / "trace",
            )
        assert reported.value.code == "unavailable_model"

    asyncio.run(run_mismatch())


@pytest.mark.parametrize(
    "item",
    [
        {"id": "x", "type": "command_execution", "command": "cat /etc/passwd"},
        {
            "id": "x",
            "type": "mcp_tool_call",
            "server": "another_server",
            "tool": "query_data",
        },
        {
            "id": "x",
            "type": "mcp_tool_call",
            "server": "coach_data",
            "tool": "write_data",
        },
    ],
)
def test_agent_event_gate_rejects_every_non_authorized_operation(item) -> None:
    line = json.dumps({"type": "item.started", "item": item}).encode()

    with pytest.raises(CoachProviderError) as caught:
        _validate_agent_event_line(line)

    assert caught.value.code == "unsafe_provider_event"
