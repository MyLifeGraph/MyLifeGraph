import asyncio
from datetime import UTC, date, datetime

import httpx
import pytest

from app.api.deps.auth import Principal, get_token_verifier
from app.api.deps.services import get_daily_capture_service
from app.main import create_app
from app.repositories.daily_capture_repository import DailyCaptureConflictError
from app.services.daily_capture_service import DailyCaptureService
from tests.api_test_dependencies import override_dependency


USER_ID = "capture-owner"
NOW = datetime(2026, 7, 29, 18, tzinfo=UTC)
REQUEST_ID = "11111111-1111-4111-8111-111111111111"


class Verifier:
    async def verify(self, token: str):
        if token != "valid-capture-token":
            return None
        return Principal(user_id=USER_ID, authenticated_at=NOW)


class Repository:
    def __init__(self) -> None:
        self.calls: list[dict[str, object]] = []
        self.error: Exception | None = None

    async def apply_branch(self, **kwargs):
        self.calls.append(kwargs)
        if self.error is not None:
            raise self.error
        capture = kwargs["capture"]
        return {
            "contract_version": "daily-capture-write-v1",
            "entry_date": kwargs["entry_date"].isoformat(),
            "branch": kwargs["branch"],
            "capture_id": capture["capture_id"],
            "captured_at": capture["captured_at"],
            "updated_at": kwargs["now"].isoformat(),
            "replayed": False,
        }


def _evening_capture() -> dict[str, object]:
    return {
        "branch_version": "daily-capture-v4",
        "capture_kind": "evening",
        "entry_date": "2026-07-29",
        "capture_id": "evening:2026-07-29",
        "captured_at": "2026-07-29T17:55:00Z",
        "mood": 7,
        "energy": 6,
        "stress_intensity": 3,
        "stress_intensity_label": "low",
        "planned_sleep_time": "23:00",
        "sleep_target_minutes": 480,
    }


def _morning_capture() -> dict[str, object]:
    return {
        "branch_version": "daily-capture-v4",
        "capture_kind": "morning",
        "entry_date": "2026-07-29",
        "capture_id": "morning:2026-07-29",
        "captured_at": "2026-07-29T08:05:00Z",
        "sleep_hours": 8.0,
        "sleep_quality": 6,
        "current_energy": 7,
        "day_shape": "normal",
        "estimated_sleep_started_at": "2026-07-28T23:00:00Z",
        "woke_at": "2026-07-29T07:00:00Z",
        "estimated_sleep_minutes": 480,
        "sleep_target_minutes": 480,
    }


def _v5_morning_capture() -> dict[str, object]:
    capture = {**_morning_capture(), "branch_version": "daily-capture-v5"}
    del capture["day_shape"]
    return capture


async def _request(
    repository: Repository,
    *,
    body: dict[str, object],
    branch: str = "evening",
) -> httpx.Response:
    app = create_app()
    service = DailyCaptureService(
        repository=repository,
        now=lambda: NOW,
    )
    override_dependency(app, get_token_verifier, Verifier())
    override_dependency(app, get_daily_capture_service, service)
    async with httpx.AsyncClient(
        transport=httpx.ASGITransport(app=app),
        base_url="http://test",
    ) as client:
        return await client.put(
            f"/v1/daily-capture/2026-07-29/{branch}",
            headers={"Authorization": "Bearer valid-capture-token"},
            json=body,
        )


@pytest.mark.parametrize("branch", ["morning", "evening"])
@pytest.mark.parametrize("value", [None, 0, 1, 2])
def test_optional_skillset_values_reach_authenticated_owner_unchanged(branch, value):
    repository = Repository()
    capture = (
        _v5_morning_capture()
        if branch == "morning"
        else {
            **_evening_capture(),
            "branch_version": "daily-capture-v5",
        }
    )
    fields = (
        {"motivation": value}
        if branch == "morning"
        else {"sport": value, "social": value}
    )
    capture["skillset"] = {"version": "skillset-capture-v1", **fields}
    response = asyncio.run(
        _request(
            repository,
            branch=branch,
            body={
                "contract_version": "daily-capture-write-v1",
                "request_id": REQUEST_ID,
                "expected_capture": None,
                "capture": capture,
            },
        )
    )
    assert response.status_code == 200
    assert repository.calls[0]["user_id"] == USER_ID
    assert repository.calls[0]["capture"]["skillset"] == capture["skillset"]


def test_daily_capture_put_passes_complete_branch_and_expected_identity() -> None:
    repository = Repository()
    body = {
        "contract_version": "daily-capture-write-v1",
        "request_id": REQUEST_ID,
        "expected_capture": {
            "capture_id": "evening:2026-07-29",
            "captured_at": "2026-07-29T17:30:00Z",
        },
        "capture": _evening_capture(),
    }

    response = asyncio.run(_request(repository, body=body))

    assert response.status_code == 200
    assert response.json() == {
        "contract_version": "daily-capture-write-v1",
        "entry_date": "2026-07-29",
        "branch": "evening",
        "capture_id": "evening:2026-07-29",
        "captured_at": "2026-07-29T17:55:00Z",
        "updated_at": "2026-07-29T18:00:00Z",
        "replayed": False,
    }
    assert len(repository.calls) == 1
    call = repository.calls[0]
    assert call["user_id"] == USER_ID
    assert call["entry_date"] == date(2026, 7, 29)
    assert call["expected_capture"] == {
        "capture_id": "evening:2026-07-29",
        "captured_at": "2026-07-29T17:30:00+00:00",
    }
    assert len(str(call["request_fingerprint"])) == 64


def test_daily_capture_put_rejects_incomplete_branch_before_persistence() -> None:
    repository = Repository()
    capture = _evening_capture()
    del capture["planned_sleep_time"]

    response = asyncio.run(
        _request(
            repository,
            body={
                "contract_version": "daily-capture-write-v1",
                "request_id": REQUEST_ID,
                "expected_capture": None,
                "capture": capture,
            },
        ),
    )

    assert response.status_code == 422
    assert repository.calls == []


@pytest.mark.parametrize(
    "capture",
    [_morning_capture(), _v5_morning_capture()],
    ids=("v4-rollout", "v5-current"),
)
def test_daily_capture_put_accepts_complete_v4_and_v5_morning_branches(
    capture: dict[str, object],
) -> None:
    repository = Repository()

    response = asyncio.run(
        _request(
            repository,
            branch="morning",
            body={
                "contract_version": "daily-capture-write-v1",
                "request_id": REQUEST_ID,
                "expected_capture": None,
                "capture": capture,
            },
        ),
    )

    assert response.status_code == 200
    assert repository.calls[0]["capture"] == capture


def test_daily_capture_v5_rejects_retired_day_shape_as_unexpected() -> None:
    repository = Repository()
    capture = {**_v5_morning_capture(), "day_shape": "normal"}

    response = asyncio.run(
        _request(
            repository,
            branch="morning",
            body={
                "contract_version": "daily-capture-write-v1",
                "request_id": REQUEST_ID,
                "expected_capture": None,
                "capture": capture,
            },
        ),
    )

    assert response.status_code == 422
    assert repository.calls == []


@pytest.mark.parametrize(
    "overrides",
    [
        {"mood": 0},
        {"focus_band": []},
        {"focus_band": {}, "branch_version": "daily-capture-v5"},
        {"stress_source": ["study"], "stress_controllability": "low"},
        {"stress_controllability": {}},
        {
            "branch_version": "daily-capture-v5",
            "stress_intensity": 8,
            "stress_intensity_label": "high",
            "stress_source": {},
        },
        {"energy": 10**400},
        {"captured_at": "0001-01-01T00:00:00+01:00"},
        {"stress_intensity_label": "Low"},
        {"stress_intensity": 8, "stress_intensity_label": "high"},
    ],
)
def test_daily_capture_put_rejects_evening_values_the_read_contract_rejects(
    overrides: dict[str, object],
) -> None:
    repository = Repository()
    capture = {**_evening_capture(), **overrides}

    response = asyncio.run(
        _request(
            repository,
            body={
                "contract_version": "daily-capture-write-v1",
                "request_id": REQUEST_ID,
                "expected_capture": None,
                "capture": capture,
            },
        ),
    )

    assert response.status_code == 422
    assert repository.calls == []


@pytest.mark.parametrize(
    "overrides",
    [
        {"day_shape": "invalid"},
        {"day_shape": []},
        {"sleep_hours": 10**400},
        {"woke_at": "9999-12-31T23:59:59-02:00"},
        {
            "estimated_sleep_started_at": "2026-07-28T22:59:30Z",
            "estimated_sleep_minutes": 480,
            "sleep_hours": 8.0,
        },
    ],
)
def test_daily_capture_put_rejects_morning_values_the_read_contract_rejects(
    overrides: dict[str, object],
) -> None:
    repository = Repository()
    capture = {**_morning_capture(), **overrides}

    response = asyncio.run(
        _request(
            repository,
            branch="morning",
            body={
                "contract_version": "daily-capture-write-v1",
                "request_id": REQUEST_ID,
                "expected_capture": None,
                "capture": capture,
            },
        ),
    )

    assert response.status_code == 422
    assert repository.calls == []


def test_daily_capture_put_maps_same_branch_cas_conflict_to_409() -> None:
    repository = Repository()
    repository.error = DailyCaptureConflictError("Capture changed.")

    response = asyncio.run(
        _request(
            repository,
            body={
                "contract_version": "daily-capture-write-v1",
                "request_id": REQUEST_ID,
                "expected_capture": None,
                "capture": _evening_capture(),
            },
        ),
    )

    assert response.status_code == 409
    assert response.json()["detail"] == "Capture changed."
