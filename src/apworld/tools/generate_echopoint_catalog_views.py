from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any


SCRIPT_PATH = Path(__file__).resolve()
REPOSITORY_ROOT = SCRIPT_PATH.parents[1]
DEFAULT_DATA_DIRECTORY = REPOSITORY_ROOT / "worlds" / "echopoint_nova" / "data"


def load_json(path: Path) -> dict[str, Any]:
    payload = json.loads(path.read_text(encoding="utf-8"))
    if payload.get("schema_version") != 1:
        raise ValueError(f"Unsupported schema in {path}")
    if payload.get("game") != "Echo Point Nova":
        raise ValueError(f"Wrong game in {path}")
    return payload


def expand_locations(payload: dict[str, Any]) -> list[dict[str, Any]]:
    """Mirror the AP world's full GUID-backed test expansion."""

    config = payload.get("test_generation") or {}
    enable_all = config.get("enable_all_guid_locations") is True
    id_base = int(config.get("generated_location_id_base") or 10000)
    use_zone_region = config.get("generated_region_from_zone") is True
    restore_unchecked = config.get("restore_unchecked_locations") is True
    expanded: list[dict[str, Any]] = []

    for source_index, source_record in enumerate(payload["locations"]):
        explicitly_enabled = source_record.get("enabled") is True
        test_enabled = enable_all and bool(source_record.get("guid"))

        if not explicitly_enabled and not test_enabled:
            continue

        record = dict(source_record)
        record["enabled"] = True
        record["test_generated"] = test_enabled and not explicitly_enabled

        if record.get("ap_id") is None:
            record["ap_id"] = id_base + source_index

        if not record.get("region") and use_zone_region:
            record["region"] = f"Zone - {record['zone']}"

        if test_enabled and restore_unchecked:
            record["restore_if_unchecked"] = True

        expanded.append(record)

    return expanded


def expand_items(
    payload: dict[str, Any],
    location_count: int,
) -> list[dict[str, Any]]:
    """Resolve the test fill item to the number of generated locations."""

    enabled = [
        dict(record)
        for record in payload["items"]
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

    return enabled


def lua_string(value: str) -> str:
    return json.dumps(value, ensure_ascii=False)


def lua_value(value: Any, indent: int = 0) -> str:
    spacing = "    " * indent
    child_spacing = "    " * (indent + 1)

    if value is None:
        return "nil"
    if value is True:
        return "true"
    if value is False:
        return "false"
    if isinstance(value, (int, float)):
        return str(value)
    if isinstance(value, str):
        return lua_string(value)
    if isinstance(value, list):
        if not value:
            return "{}"
        contents = ",\n".join(
            f"{child_spacing}{lua_value(entry, indent + 1)}" for entry in value
        )
        return "{\n" + contents + f",\n{spacing}}}"
    if isinstance(value, dict):
        if not value:
            return "{}"
        entries = []
        for key, entry in value.items():
            if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", key):
                lua_key = key
            else:
                lua_key = f"[{lua_string(key)}]"
            entries.append(
                f"{child_spacing}{lua_key} = {lua_value(entry, indent + 1)}"
            )
        return "{\n" + ",\n".join(entries) + f",\n{spacing}}}"
    raise TypeError(f"Unsupported Lua value: {type(value)!r}")


def generate_lua(
    locations: list[dict[str, Any]],
    items: list[dict[str, Any]],
    routes: list[dict[str, Any]],
    quest_nodes_payload: dict[str, Any],
) -> str:
    location_guid_by_key = {
        record["key"]: record.get("guid", "").upper()
        for record in locations
    }

    locations_by_guid = {
        record["guid"].upper(): {
            "key": record["key"],
            "name": record["name"],
            "ap_id": record["ap_id"],
            "guid": record["guid"].upper(),
            "zone": record["zone"],
            "kind": record["kind"],
            "restore_if_unchecked": bool(record.get("restore_if_unchecked")),
            "suppress_vanilla_reward": bool(record.get("suppress_vanilla_reward")),
            "quest": record.get("quest"),
        }
        for record in locations
        if record.get("guid")
    }

    movement_items: dict[str, dict[str, Any]] = {}
    weapon_items: dict[str, dict[str, Any]] = {}
    artifact_items: dict[str, dict[str, Any]] = {}
    power_items: dict[str, dict[str, Any]] = {}
    agility_orb_items: dict[str, dict[str, Any]] = {}
    no_op_items: dict[str, dict[str, Any]] = {}
    for record in items:
        grant = record.get("grant") or {}
        item_id = str(record["ap_id"])
        if grant.get("method") == "player_ability":
            movement_items[item_id] = {
                "ability": grant["ability_value"],
                "label": grant["ability_name"],
                "refreshJumps": bool(grant.get("refresh_jumps")),
                "sourceGuid": location_guid_by_key.get(
                    grant.get("template_location_key"), ""
                ),
                "fallbackSourceGuid": location_guid_by_key.get(
                    grant.get("fallback_template_location_key"), ""
                ),
            }
        elif grant.get("method") == "artifact_progress":
            artifact_items[item_id] = {
                "label": record["name"],
                "count": int(grant.get("count") or 8),
            }
        elif grant.get("method") == "progressive_power":
            power_items[item_id] = {
                "label": record["name"],
                "stages": [
                    {
                        "label": stage["name"],
                        "hammerType": stage["hammer_type"],
                        "classFullName": stage["class_full_name"],
                        "classAssetPath": stage["class_asset_path"],
                        "slot": 6,
                        "sourceGuid": location_guid_by_key.get(
                            "discovered_nadezone_bp_weaponpickup_sledge_grenade_c_4ef35908"
                            if index == 0 else "", ""
                        ),
                        "fallbackSourceGuid": location_guid_by_key.get(
                            "tutorial_pickaxe", ""
                        ),
                    }
                    for index, stage in enumerate(grant["stages"])
                ],
            }
        elif grant.get("method") == "agility_orb":
            agility_orb_items[item_id] = {
                "label": record["name"],
                "amount": int(grant.get("amount") or 1),
            }
        elif grant.get("method") == "weapon_class":
            weapon_items[item_id] = {
                "label": record["name"],
                "classFullName": grant["class_full_name"],
                "classAssetPath": grant.get("class_asset_path", ""),
                "templateAssetPath": grant.get("template_asset_path", ""),
                "templateDefaultObjectFullName": grant.get(
                    "template_default_object_full_name", ""
                ),
                "archetype": grant.get("archetype", "melee"),
                "slot": grant["slot"],
                "sourceGuid": location_guid_by_key.get(
                    grant.get("template_location_key"), ""
                ),
                "fallbackSourceGuid": location_guid_by_key.get(
                    grant.get("fallback_template_location_key"), ""
                ),
            }
        elif grant.get("method") == "no_op":
            no_op_items[item_id] = {
                "label": record["name"],
            }

    location_routes = {
        route["trigger"]["location_key"]: route
        for route in routes
        if route.get("trigger", {}).get("type") == "location_checked"
    }
    quest_routes = {
        route["trigger"]["quest_property"]: route
        for route in routes
        if route.get("trigger", {}).get("type") == "quest_completed"
    }

    payload = {
        "schema_version": 1,
        "locations_by_guid": locations_by_guid,
        "items_by_key": {
            record["key"]: {
                "ap_id": record["ap_id"],
                "name": record["name"],
                "kind": record["kind"],
                "grant": record.get("grant") or {},
            }
            for record in items
        },
        "movement_items_by_id": movement_items,
        "weapon_items_by_id": weapon_items,
        "artifact_items_by_id": artifact_items,
        "power_items_by_id": power_items,
        "agility_orb_items_by_id": agility_orb_items,
        "no_op_items_by_id": no_op_items,
        "artifact_locations_by_number": {
            str(record["event"]["artifact_number"]): record["guid"].upper()
            for record in locations
            if (record.get("event") or {}).get("type") == "artifact"
        },
        "boss_locations_by_type": {
            str(record["event"]["boss_type"]): record["guid"].upper()
            for record in locations
            if (record.get("event") or {}).get("type") == "boss"
        },
        "quest_event_locations_by_property": {
            record["event"]["quest_property"]: record["guid"].upper()
            for record in locations
            if (record.get("event") or {}).get("type") == "quest"
        },
        "quest_routes_by_location_key": location_routes,
        "quest_routes_by_trigger_quest": quest_routes,
        "quest_engine": quest_nodes_payload["engine"],
        "quest_nodes": quest_nodes_payload["nodes"],
    }

    return (
        "-- Generated from worlds/echopoint_nova/data/*.json.\n"
        "-- Do not hand-edit this file; regenerate it instead.\n\n"
        f"local catalog = {lua_value(payload)}\n\n"
        "catalog.locations_by_key = {}\n"
        "for _, location in pairs(catalog.locations_by_guid) do\n"
        "    catalog.locations_by_key[location.key] = location\n"
        "end\n\n"
        "catalog.quest_nodes_by_property = {}\n"
        "for _, node in ipairs(catalog.quest_nodes) do\n"
        "    catalog.quest_nodes_by_property[node.property] = node\n"
        "end\n\n"
        "return catalog\n"
    )


def parse_guid(guid: str) -> tuple[int, int, int, int]:
    parts = guid.upper().split("-")
    if len(parts) != 4 or any(len(part) != 8 for part in parts):
        raise ValueError(f"Unsupported Unreal GUID format: {guid}")
    return tuple(int(part, 16) for part in parts)  # type: ignore[return-value]


def cpp_string(value: str | None) -> str:
    if value is None:
        return "\"\""
    return json.dumps(value)


def generate_cpp(locations: list[dict[str, Any]]) -> str:
    rows: list[str] = []
    for record in locations:
        guid = record.get("guid")
        if not guid:
            continue
        a, b, c, d = parse_guid(guid)
        quest = record.get("quest") or {}
        rows.append(
            "        LocationRecord{" +
            f"{cpp_string(record['key'])}, {cpp_string(record['name'])}, " +
            f"{int(record['ap_id'])}, " +
            f"0x{a:08X}u, 0x{b:08X}u, 0x{c:08X}u, 0x{d:08X}u, " +
            f"{'true' if record.get('restore_if_unchecked') else 'false'}, " +
            f"{'true' if record.get('suppress_vanilla_reward') else 'false'}, " +
            f"{cpp_string(quest.get('property'))}, " +
            f"{cpp_string(quest.get('script_id'))}, " +
            f"{cpp_string(quest.get('next_property'))}" +
            "}"
        )

    joined_rows = ",\n".join(rows)
    return f"""// Generated from worlds/echopoint_nova/data/locations.json.
// Do not hand-edit this file; regenerate it instead.
#pragma once

#include <array>
#include <cstdint>
#include <string_view>

namespace EPN::Catalog
{{
    struct LocationRecord
    {{
        std::string_view key;
        std::string_view name;
        std::int32_t ap_id;
        std::uint32_t guid_a;
        std::uint32_t guid_b;
        std::uint32_t guid_c;
        std::uint32_t guid_d;
        bool restore_if_unchecked;
        bool suppress_vanilla_reward;
        std::string_view quest_property;
        std::string_view quest_script_id;
        std::string_view next_quest_property;
    }};

    inline constexpr std::array<LocationRecord, {len(rows)}> locations{{{{
{joined_rows}
    }}}};

    inline constexpr auto find_location(
        std::uint32_t a,
        std::uint32_t b,
        std::uint32_t c,
        std::uint32_t d
    ) -> const LocationRecord*
    {{
        for (const auto& location : locations)
        {{
            if (
                location.guid_a == a
                && location.guid_b == b
                && location.guid_c == c
                && location.guid_d == d
            )
            {{
                return &location;
            }}
        }}

        return nullptr;
    }}
}}
"""


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data-dir", type=Path, default=DEFAULT_DATA_DIRECTORY)
    parser.add_argument("--lua-output", type=Path, required=True)
    parser.add_argument("--cpp-output", type=Path, required=True)
    args = parser.parse_args()

    locations_payload = load_json(args.data_dir / "locations.json")
    items_payload = load_json(args.data_dir / "items.json")
    routes_payload = load_json(args.data_dir / "quest_routes.json")
    quest_nodes_payload = load_json(args.data_dir / "quest_nodes.json")

    locations = expand_locations(locations_payload)
    randomized_location_count = sum(
        record.get("kind") != "goal" for record in locations
    )
    items = expand_items(items_payload, randomized_location_count)
    routes = [
        record for record in routes_payload["routes"] if record.get("enabled") is True
    ]

    quest_nodes = quest_nodes_payload["nodes"]
    quest_properties = [record["property"] for record in quest_nodes]
    if len(set(quest_properties)) != len(quest_properties):
        raise ValueError("Quest node properties must be unique")

    if len({record["guid"] for record in locations}) != len(locations):
        raise ValueError("Enabled location GUIDs must be unique")
    if len({record["ap_id"] for record in locations}) != len(locations):
        raise ValueError("Enabled location AP IDs must be unique")
    if len({record["ap_id"] for record in items}) != len(items):
        raise ValueError("Enabled item AP IDs must be unique")
    if sum(int(record.get("pool_count") or 0) for record in items) != (
        randomized_location_count
    ):
        raise ValueError(
            "Enabled Echo Point Nova item pool count must equal enabled "
            "location count"
        )

    args.lua_output.parent.mkdir(parents=True, exist_ok=True)
    args.cpp_output.parent.mkdir(parents=True, exist_ok=True)
    args.lua_output.write_text(
        generate_lua(locations, items, routes, quest_nodes_payload),
        encoding="utf-8",
    )
    args.cpp_output.write_text(generate_cpp(locations), encoding="utf-8")

    print(f"Generated Lua catalog: {args.lua_output}")
    print(f"Generated C++ catalog: {args.cpp_output}")
    print(
        f"Catalog contains {len(locations)} enabled locations, "
        f"{len(items)} enabled items, {len(routes)} enabled quest routes, "
        f"and {len(quest_nodes)} quest nodes."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
