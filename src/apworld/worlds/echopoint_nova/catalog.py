from __future__ import annotations

import json
from importlib.resources import files
from types import MappingProxyType
from typing import Any


def _load_catalog(filename: str) -> dict[str, Any]:
    resource = files(__package__).joinpath("data", filename)
    payload = json.loads(resource.read_text(encoding="utf-8"))

    if payload.get("schema_version") != 1:
        raise ValueError(
            f"Unsupported Echo Point Nova catalog schema in {filename}: "
            f"{payload.get('schema_version')!r}"
        )

    if payload.get("game") != "Echo Point Nova":
        raise ValueError(f"Wrong game catalog loaded from {filename}")

    return payload


LOCATION_CATALOG = _load_catalog("locations.json")
ITEM_CATALOG = _load_catalog("items.json")
QUEST_ROUTE_CATALOG = _load_catalog("quest_routes.json")
REGION_CATALOG = _load_catalog("regions.json")


def _expanded_locations() -> tuple[dict[str, Any], ...]:
    """Return the complete, explicitly catalogued location set."""

    return tuple(
        dict(record)
        for record in LOCATION_CATALOG["locations"]
        if record.get("enabled") is True
    )


def _expanded_items(
    location_count: int,
) -> tuple[dict[str, Any], ...]:
    """Resolve the test filler count after the location set is known."""

    enabled = [
        dict(record)
        for record in ITEM_CATALOG["items"]
        if record.get("enabled") is True
    ]
    fill_records = [
        record for record in enabled if record.get("pool_count") == "fill"
    ]

    if len(fill_records) > 1:
        raise ValueError("Only one Echo Point Nova fill item may be enabled")

    fixed_count = sum(
        int(record.get("pool_count") or 0)
        for record in enabled
        if record.get("pool_count") != "fill"
    )

    if fill_records:
        fill_count = location_count - fixed_count
        if fill_count < 0:
            raise ValueError("Fixed item pool is larger than the location pool")
        fill_records[0]["pool_count"] = fill_count

    return tuple(enabled)


ENABLED_LOCATIONS = _expanded_locations()
RANDOMIZED_LOCATION_COUNT = sum(
    record.get("kind") != "goal" for record in ENABLED_LOCATIONS
)
ENABLED_ITEMS = _expanded_items(RANDOMIZED_LOCATION_COUNT)

ENABLED_QUEST_ROUTES = tuple(
    record
    for record in QUEST_ROUTE_CATALOG["routes"]
    if record.get("enabled") is True
)
ENABLED_REGIONS = tuple(
    sorted(REGION_CATALOG["regions"], key=lambda record: int(record["sphere"]))
)

LOCATION_BY_KEY = MappingProxyType(
    {record["key"]: record for record in ENABLED_LOCATIONS}
)
LOCATION_BY_GUID = MappingProxyType(
    {
        record["guid"].upper(): record
        for record in ENABLED_LOCATIONS
        if record.get("guid")
    }
)
ITEM_BY_KEY = MappingProxyType(
    {record["key"]: record for record in ENABLED_ITEMS}
)
QUEST_ROUTE_BY_KEY = MappingProxyType(
    {record["key"]: record for record in ENABLED_QUEST_ROUTES}
)


def _validate_unique(records: tuple[dict[str, Any], ...], field: str) -> None:
    values = [record[field] for record in records if record.get(field) is not None]
    if len(values) != len(set(values)):
        raise ValueError(f"Duplicate enabled catalog value for {field}")


_validate_unique(ENABLED_LOCATIONS, "key")
_validate_unique(ENABLED_LOCATIONS, "name")
_validate_unique(ENABLED_LOCATIONS, "ap_id")
_validate_unique(ENABLED_LOCATIONS, "guid")
_validate_unique(ENABLED_ITEMS, "key")
_validate_unique(ENABLED_ITEMS, "name")
_validate_unique(ENABLED_ITEMS, "ap_id")

if sum(int(record.get("pool_count") or 0) for record in ENABLED_ITEMS) != (
    RANDOMIZED_LOCATION_COUNT
):
    raise ValueError(
        "Enabled Echo Point Nova item pool count must equal enabled location count"
    )
