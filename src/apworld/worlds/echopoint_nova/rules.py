from __future__ import annotations

from typing import TYPE_CHECKING

from rule_builder.rules import Has

from .catalog import ENABLED_REGIONS

if TYPE_CHECKING:
    from .world import EchoPointNovaWorld


def set_all_rules(world: EchoPointNovaWorld) -> None:
    """Gate each quest sphere with the milestone that opens it."""

    for region in ENABLED_REGIONS[1:]:
        requirements = region.get("requires") or []
        entrance = world.get_entrance(f"Enter {region['name']}")
        rule = None

        for requirement in requirements:
            condition = Has(
                requirement["item"],
                count=int(requirement.get("count") or 1),
            )
            rule = condition if rule is None else rule & condition

        if rule is not None:
            world.set_rule(entrance, rule)

    world.set_completion_rule(Has("Victory"))
