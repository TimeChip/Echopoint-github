from worlds.AutoWorld import World
from collections.abc import Mapping
from typing import Any

from . import items, locations, regions, rules
from .catalog import ENABLED_ITEMS, ENABLED_QUEST_ROUTES, ENABLED_REGIONS


class EchoPointNovaWorld(World):
    """Randomizes progression and permanent pickups in Echo Point Nova."""

    game = "Echo Point Nova"

    # Archipelago uses these dictionaries when communicating names and IDs
    # to the server and client.
    item_name_to_id = items.ITEM_NAME_TO_ID
    location_name_to_id = locations.LOCATION_NAME_TO_ID

    def fill_slot_data(self) -> Mapping[str, Any]:
        """Send game-specific logic information to the client"""

        return {
            "slot_data_version": 3,
            "location_id_by_guid": {
                data.guid: data.code
                for data in locations.LOCATION_TABLE.values()
            },
            "locations": {
                data.guid: {
                    "key": data.key,
                    "name": name,
                    "id": data.code,
                    "zone": data.zone,
                    "kind": data.kind,
                    "restore_if_unchecked": data.restore_if_unchecked,
                    "suppress_vanilla_reward": data.suppress_vanilla_reward,
                    "quest": dict(data.quest) if data.quest else None,
                    "event": dict(data.event) if data.event else None,
                    "sphere": data.sphere,
                }
                for name, data in locations.LOCATION_TABLE.items()
            },
            "items": {
                str(record["ap_id"]): {
                    "key": record["key"],
                    "name": record["name"],
                    "kind": record["kind"],
                    "grant": record.get("grant"),
                }
                for record in ENABLED_ITEMS
            },
            "quest_routes": ENABLED_QUEST_ROUTES,
            "regions": ENABLED_REGIONS,
        }

    def create_regions(self) -> None:
        """Create the region graph and populate its locations."""

        # Regions must exist before locations can be assigned to them.
        regions.create_and_connect_regions(self)

        # Locations can now retrieve their parent regions by name.
        locations.create_all_locations(self)

    def create_item(
        self,
        name: str,
    ) -> items.EchoPointNovaItem:
        """Create an item from the item catalog."""

        return items.create_item(self, name)

    def create_items(self) -> None:
        """Create the randomized item pool."""

        items.create_items(self)

    def get_filler_item_name(self) -> str:
        """Return an item Archipelago can use as filler."""

        return items.get_filler_item_name()

    def set_rules(self) -> None:
        """Apply traversal, location, and completion rules."""

        rules.set_all_rules(self)
