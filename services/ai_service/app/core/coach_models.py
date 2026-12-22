"""Reviewed operator profiles. Only these IDs can start a model request."""

from dataclasses import dataclass
from typing import Literal


@dataclass(frozen=True)
class SolProfile:
    catalog: str
    sha256: str
    reasoning: Literal["low", "medium"]


LEGACY_FAST = "gpt-5.5"
SOL_PROFILES = {
    "gpt-6.1-sol": SolProfile(
        "gpt-6.1-sol-codex-0.153.4.json",
        "4512bbf25faae9b092e8b68529777072e6cbf3547dc5b0713009770d0e8acfb0",
        "low",
    ),
    "gpt-6.2-sol": SolProfile(
        "gpt-6.2-sol-codex-0.179.0.json",
        "e6f7154220f3f9560100957234c58f0b1c53e2fb083c0dd8d787a59c1e2e0c1f",
        "medium",
    ),
}


def valid_operator_tier(model: str | None, tier: str, fast: bool) -> bool:
    if model == LEGACY_FAST:
        return tier == "fast" and fast
    return model in SOL_PROFILES and tier == "standard" and not fast
