from .world import EchoPointNovaWorld as EchoPointNovaWorld

from worlds.LauncherComponents import Component, Type, components


CLIENT_NAME = "Echo Point Nova Client"


def launch_client(*args: str) -> None:
    """Launch the EPN client like other in-APWorld clients."""

    from worlds.LauncherComponents import launch as launch_component
    from .client import launch

    launch_component(launch, name=CLIENT_NAME, args=args)


if not any(component.display_name == CLIENT_NAME for component in components):
    components.append(Component(
        CLIENT_NAME,
        func=launch_client,
        game_name="Echo Point Nova",
        component_type=Type.CLIENT,
        supports_uri=True,
        description=(
            "Connect Echo Point Nova to an Archipelago multiworld through "
            "the installed UE4SS mod."
        ),
    ))
