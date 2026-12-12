"""Shared validation for persisted profile timezone identifiers."""

from zoneinfo import ZoneInfo, ZoneInfoNotFoundError


def profile_zone(value: str) -> ZoneInfo:
    # Some filesystems silently ignore trailing spaces in a path component.
    # Never normalize user input into another identifier or retry fingerprint.
    if (
        not value
        or any(char.isspace() for char in value)
        or value in {"localtime", "posixrules"}
        or value.startswith(("posix/", "right/"))
    ):
        raise ValueError("timezone must be a stable IANA name")
    try:
        zone = ZoneInfo(value)
    except (ZoneInfoNotFoundError, ValueError) as exc:
        raise ValueError("timezone must be a valid IANA name") from exc
    if zone.key != value:
        raise ValueError("timezone must be a valid IANA name")
    return zone
