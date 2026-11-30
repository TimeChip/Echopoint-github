from __future__ import annotations

from typing import TYPE_CHECKING

from BaseClasses import Item, ItemClassification

from .catalog import ENABLED_ITEMS

if TYPE_CHECKING:
    from .world import EchoPointNovaWorld


CLASSIFICATION_BY_NAME = {
    "progression": ItemClassification.progression,
    "useful": ItemClassification.useful,
    "filler": ItemClassification.filler,
    "trap": ItemClassification.trap,
}

ITEM_NAME_TO_ID = {
    record["name"]: int(record["ap_id"])
    for record in ENABLED_ITEMS
}

ITEM_CLASSIFICATIONS = {
    record["name"]: CLASSIFICATION_BY_NAME[record["classification"]]
    for record in ENABLED_ITEMS
}

ITEM_POOL = tuple(
    record["name"]
    for record in ENABLED_ITEMS
    for _ in range(int(record.get("pool_count") or 0))
)

FILLER_ITEMS = tuple(
    record["name"]
    for record in ENABLED_ITEMS
    if record["classification"] == "filler"
)

MOVEMENT_ITEMS = tuple(
    record["name"]
    for record in ENABLED_ITEMS
    if record.get("kind") == "movement"
    and int(record.get("pool_count") or 0) > 0
)

GUN_ITEMS = tuple(
    record["name"]
    for record in ENABLED_ITEMS
    if record.get("kind") == "weapon"
    and record.get("classification") == "useful"
    and int(record.get("pool_count") or 0) > 0
)

PROGRESSIVE_POWER_ITEM = "Progressive Power"
PROGRESSIVE_POWER_SPHERES = (1, 2, 3, 4)

if not FILLER_ITEMS:
    raise ValueError("The Echo Point Nova item catalog needs one enabled filler item")


class EchoPointNovaItem(Item):
    """An item belonging to Echo Point Nova."""

    game = "Echo Point Nova"


def create_item(
    world: EchoPointNovaWorld,
    name: str,
) -> EchoPointNovaItem:
    """Create a network item from its enabled catalog entry."""

    return EchoPointNovaItem(
        name,
        ITEM_CLASSIFICATIONS[name],
        ITEM_NAME_TO_ID[name],
        world.player,
    )


def create_event_item(
    world: EchoPointNovaWorld,
    name: str,
) -> EchoPointNovaItem:
    """Create an internal logic item with no network ID."""

    return EchoPointNovaItem(
        name,
        ItemClassification.progression,
        None,
        world.player,
    )


def create_items(world: EchoPointNovaWorld) -> None:
    """Create the catalog pool and enforce the minimum playable sphere layout.

    The placements remain random inside their assigned spheres.  Locked items
    are removed from the ordinary fill pool, so these guarantees never create
    duplicates or change the total number of items.
    """

    remaining_pool = list(ITEM_POOL)

    # Every movement tool must be obtainable in the opening sphere.  This
    # prevents later regions from containing the very traversal item needed to
    # reach them.
    for item_name in MOVEMENT_ITEMS:
        _place_in_sphere(world, remaining_pool, item_name, sphere=1)

    # Four powers exist.  Give each of the first four spheres exactly one so
    # the player owns all four before the final-boss portion of the game.
    for sphere in PROGRESSIVE_POWER_SPHERES:
        _place_in_sphere(
            world,
            remaining_pool,
            PROGRESSIVE_POWER_ITEM,
            sphere=sphere,
        )

    # Sphere 1 must also contain a usable firearm.  The particular gun and its
    # location are randomized for each seed.
    opening_gun = world.random.choice(GUN_ITEMS)
    _place_in_sphere(world, remaining_pool, opening_gun, sphere=1)

    world.multiworld.itempool += [
        world.create_item(name)
        for name in remaining_pool
    ]


def _place_in_sphere(
    world: EchoPointNovaWorld,
    remaining_pool: list[str],
    item_name: str,
    sphere: int,
) -> None:
    """Place one existing pool item at a random unfilled sphere location."""

    region_name = f"Sphere {sphere}"
    candidates = [
        location
        for location in world.multiworld.get_locations(world.player)
        if location.parent_region.name == region_name
        and location.item is None
        and location.address is not None
    ]

    if not candidates:
        raise ValueError(
            f"No unfilled Echo Point Nova location remains in {region_name}"
        )

    try:
        remaining_pool.remove(item_name)
    except ValueError as error:
        raise ValueError(
            f"Required placement item is missing from the pool: {item_name}"
        ) from error

    location = world.random.choice(candidates)
    location.place_locked_item(world.create_item(item_name))


def get_filler_item_name() -> str:
    """Return the first enabled filler item."""

    return FILLER_ITEMS[0]
