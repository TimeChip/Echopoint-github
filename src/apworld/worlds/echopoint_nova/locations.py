from __future__ import annotations

from dataclasses import dataclass
from types import MappingProxyType
from typing import TYPE_CHECKING, Any, Mapping

from BaseClasses import Location

from . import items
from .catalog import ENABLED_LOCATIONS

if TYPE_CHECKING:
    from .world import EchoPointNovaWorld


@dataclass(frozen=True)
class LocationData:
    """Validated information for one enabled Archipelago location."""

    key: str
    code: int
    region: str
    zone: str
    guid: str
    kind: str
    vanilla_item: str | None
    restore_if_unchecked: bool
    suppress_vanilla_reward: bool
    quest: Mapping[str, Any] | None
    event: Mapping[str, Any] | None
    sphere: int


LOCATION_TABLE = {
    record["name"]: LocationData(
        key=record["key"],
        code=int(record["ap_id"]),
        region=record["region"],
        zone=record["zone"],
        guid=record["guid"].upper(),
        kind=record["kind"],
        vanilla_item=record.get("vanilla_item"),
        restore_if_unchecked=bool(record.get("restore_if_unchecked")),
        suppress_vanilla_reward=bool(record.get("suppress_vanilla_reward")),
        quest=(
            MappingProxyType(record["quest"])
            if record.get("quest") is not None
            else None
        ),
        event=(
            MappingProxyType(record["event"])
            if record.get("event") is not None
            else None
        ),
        sphere=int(record["sphere"]),
    )
    for record in ENABLED_LOCATIONS
}

LOCATION_NAME_TO_ID = {
    name: data.code
    for name, data in LOCATION_TABLE.items()
}

GUID_TO_LOCATION_NAME = {
    data.guid: name
    for name, data in LOCATION_TABLE.items()
}


class EchoPointNovaLocation(Location):
    """A checkable location belonging to Echo Point Nova."""

    game = "Echo Point Nova"


def create_all_locations(world: EchoPointNovaWorld) -> None:
    """Create every enabled catalog location in its assigned region."""

    for name, data in LOCATION_TABLE.items():
        world.get_region(data.region).add_locations(
            {name: data.code},
            EchoPointNovaLocation,
        )

    create_events(world)


def create_events(world: EchoPointNovaWorld) -> None:
    """Lock the networked Victory item to the final in-game boss check."""

    final_boss = world.get_location("Final Boss")
    final_boss.place_locked_item(world.create_item("Victory"))
