from __future__ import annotations

from typing import TYPE_CHECKING

from BaseClasses import Region

from .catalog import ENABLED_REGIONS

if TYPE_CHECKING:
    from .world import EchoPointNovaWorld


def create_and_connect_regions(world: EchoPointNovaWorld) -> None:
    """Create the six quest-chain spheres and connect them in order."""

    menu = Region("Menu", world.player, world.multiworld)
    region_names = [record["name"] for record in ENABLED_REGIONS]
    regions = {
        name: Region(name, world.player, world.multiworld)
        for name in region_names
    }

    world.multiworld.regions += [menu, *regions.values()]

    if not region_names:
        raise ValueError("The Echo Point Nova catalog has no enabled regions")

    menu.connect(regions[region_names[0]], "Start Game")

    for previous_name, next_name in zip(region_names, region_names[1:]):
        regions[previous_name].connect(
            regions[next_name],
            f"Enter {next_name}",
        )
