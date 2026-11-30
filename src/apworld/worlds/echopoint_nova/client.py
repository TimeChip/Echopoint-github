from __future__ import annotations
from pathlib import Path
from collections.abc import Sequence
import os
import re
import string

import asyncio
import colorama
import Utils

from CommonClient import (
    CommonContext,
    get_base_parser,
    gui_enabled,
    handle_url_arg,
    logger,
    server_loop,
)


WIN64_RELATIVE_PATH = Path(
    "steamapps/common/Greylock/Greylock/Binaries/Win64"
)
BRIDGE_RELATIVE_PATH = Path("Mods/EPNArchipelagoObserver")


def _steam_roots_from_registry() -> list[Path]:
    """Return Steam install roots recorded for the current Windows user."""

    if os.name != "nt":
        return []

    try:
        import winreg
    except ImportError:
        return []

    roots: list[Path] = []

    try:
        with winreg.OpenKey(
            winreg.HKEY_CURRENT_USER,
            r"Software\Valve\Steam",
        ) as steam_key:
            for value_name in ("SteamPath", "SteamExe"):
                try:
                    raw_value, _ = winreg.QueryValueEx(
                        steam_key,
                        value_name,
                    )
                except OSError:
                    continue

                value_path = Path(str(raw_value).replace("/", "\\"))
                roots.append(
                    value_path.parent
                    if value_path.suffix.lower() == ".exe"
                    else value_path
                )
    except OSError:
        pass

    return roots


def _steam_library_roots(steam_root: Path) -> list[Path]:
    """Read Steam's library list without requiring the player to browse."""

    roots = [steam_root]
    library_file = steam_root / "steamapps" / "libraryfolders.vdf"

    try:
        library_text = library_file.read_text(
            encoding="utf-8",
            errors="ignore",
        )
    except OSError:
        return roots

    for raw_path in re.findall(
        r'"path"\s+"([^"]+)"',
        library_text,
        flags=re.IGNORECASE,
    ):
        roots.append(Path(raw_path.replace(r"\\", "\\")))

    return roots


def win64_directory_candidates() -> list[Path]:
    """Build an ordered list of likely Greylock Win64 directories."""

    candidates: list[Path] = []
    override = os.environ.get("EPN_ARCHIPELAGO_WIN64")

    if override:
        candidates.append(Path(override).expanduser())

    current_path = Path.cwd().resolve()
    for path in (current_path, *current_path.parents):
        if path.name.casefold() == "win64":
            candidates.append(path)
            break

    steam_roots = _steam_roots_from_registry()

    if os.name == "nt":
        program_files_x86 = os.environ.get("ProgramFiles(x86)")
        program_files = os.environ.get("ProgramFiles")

        if program_files_x86:
            steam_roots.append(Path(program_files_x86) / "Steam")
        if program_files:
            steam_roots.append(Path(program_files) / "Steam")

        for drive_letter in string.ascii_uppercase:
            drive = Path(f"{drive_letter}:\\")
            steam_roots.extend((
                drive / "SteamLibrary",
                drive / "Steam",
            ))

    for steam_root in steam_roots:
        for library_root in _steam_library_roots(steam_root):
            candidates.append(library_root / WIN64_RELATIVE_PATH)

    unique_candidates: list[Path] = []
    seen: set[str] = set()

    for candidate in candidates:
        candidate_key = str(candidate).casefold()
        if candidate_key not in seen:
            seen.add(candidate_key)
            unique_candidates.append(candidate)

    return unique_candidates


def bridge_directory_candidates() -> list[Path]:
    """Resolve the bridge beneath each possible Win64 installation."""

    candidates: list[Path] = []
    legacy_override = os.environ.get("EPN_ARCHIPELAGO_BRIDGE")

    if legacy_override:
        candidates.append(Path(legacy_override).expanduser())

    candidates.extend(
        win64_directory / BRIDGE_RELATIVE_PATH
        for win64_directory in win64_directory_candidates()
    )

    return candidates


def find_bridge_directory(explicit_path: Path | None = None) -> Path:
    """Locate the installed UE4SS bridge automatically."""

    candidates = (
        [explicit_path.expanduser()]
        if explicit_path is not None
        else bridge_directory_candidates()
    )

    for candidate in candidates:
        if candidate.is_dir():
            return candidate.resolve()

    checked_paths = "\n".join(f"  - {path}" for path in candidates)
    raise FileNotFoundError(
        "The Echo Point Nova game bridge was not found. Install the "
        "EPNArchipelagoObserver UE4SS mod in the game's Mods folder, then "
        "open this client again.\n\nLocations checked:\n"
        f"{checked_paths or '  - No Steam installation was detected.'}"
    )

class EchoPointNovaContext(CommonContext):
    """Connection state for the Echopoint Nova client"""

    game = "Echo Point Nova"

    # Receive the items sent by this world and others
    items_handling = 0b111

    def __init__(
            self,
            server_address: str | None,
            password: str | None,
            bride_directory: Path,
    ) -> None:
        super().__init__(server_address, password)

        self.slot_data: dict = {}
        self.location_id_by_guid: dict[str, int] = {}

        self.bridge_directory = bride_directory
        self.outbox_path = bride_directory / "ap_outbox.log"
        self.inbox_path = bride_directory / "ap_inbox.log"
        self.session_path = self.bridge_directory / "ap_session.txt"

        self.checked_locations_path = (
            self.bridge_directory / "ap_checked_locations.log"
        )
        self.identity_path = (
            self.bridge_directory / "ap_identity.txt"
        )

        self.bridge_session_id: str | None = None

    async def server_auth(
            self,
            password_requested: bool = False,
    ) -> None:
        """Authenticate using AP slot!"""

        if password_requested and not self.password:
            await super().server_auth(password_requested)

        await self.get_username()
        await self.send_connect()

    def write_item_snapshot(self) -> None:
            """Write every item received during the current AP session."""

            if self.bridge_session_id is None:
                return

            inbox_lines: list[str] = []

            for receive_index, network_item in enumerate(
                    self.items_received
            ):
                item_name = self.item_names.lookup_in_game(
                    network_item.item,
                    self.game,
                )

                safe_item_name = (
                    item_name
                    .replace("|", "/")
                    .replace("\r", " ")
                    .replace("\n", " ")
                )

                inbox_lines.append(
                    "ITEM|"
                    f"{self.bridge_session_id}|"
                    f"{receive_index}|"
                    f"{network_item.item}|"
                    f"{safe_item_name}"
                )

            temporary_path = self.inbox_path.with_suffix(".tmp")

            try:
                inbox_text = "\n".join(inbox_lines)

                if inbox_text:
                    inbox_text += "\n"

                temporary_path.write_text(
                    inbox_text,
                    encoding="utf-8",
                )

                temporary_path.replace(self.inbox_path)

            except OSError as error:
                logger.error(
                    "Could not write item inbox: %s",
                    error,
                )

            else:
                logger.debug(
                    "Wrote %d received item(s) to the game inbox",
                    len(inbox_lines),
                )

    def write_checked_location_snapshot(self) -> None:
        """Write the locations the AP server says are checked."""

        if self.bridge_session_id is None:
            return

        guid_by_location_id = {
            location_id: guid
            for guid, location_id in self.location_id_by_guid.items()
        }

        checked_lines: list[str] = []

        for location_id in sorted(self.checked_locations):
            guid = guid_by_location_id.get(location_id)

            # Ignore locations that do not correspond to an EPN pickup GUID.
            if guid is None:
                continue

            checked_lines.append(
                "CHECKED|"
                f"{self.bridge_session_id}|"
                f"{location_id}|"
                f"{guid}"
            )

        temporary_path = self.checked_locations_path.with_suffix(".tmp")

        try:
            checked_text = "\n".join(checked_lines)

            if checked_text:
                checked_text += "\n"

            temporary_path.write_text(
                checked_text,
                encoding="utf-8",
            )

            temporary_path.replace(self.checked_locations_path)

        except OSError as error:
            logger.error(
                "Could not write checked-location snapshot: %s",
                error,
            )

        else:
            logger.debug(
                "Wrote %d checked location(s) to the game bridge",
                len(checked_lines),
            )

    def write_identity_snapshot(self) -> None:
        """Write the connected AP slot and seed identity for the game mod."""

        if self.bridge_session_id is None:
            return

        slot_name = str(self.auth or "").strip()

        if not slot_name:
            logger.warning(
                "Could not write AP identity: slot name is empty"
            )
            return

        # A bridge value must remain on one line. We preserve ordinary spaces
        # and punctuation because those may be meaningful in an AP slot name.
        safe_slot_name = (
            slot_name
            .replace("\r", " ")
            .replace("\n", " ")
        )

        identity_text = "\n".join([
            "version=1",
            f"ap_slot={safe_slot_name}",
            f"ap_session={self.bridge_session_id}",
            f"ap_team={self.team}",
            f"ap_slot_id={self.slot}",
            "",
        ])

        temporary_path = self.identity_path.with_suffix(".tmp")

        try:
            temporary_path.write_text(
                identity_text,
                encoding="utf-8",
            )

            temporary_path.replace(self.identity_path)

        except OSError as error:
            logger.error(
                "Could not write AP identity file: %s",
                error,
            )

        else:
            logger.debug(
                "Wrote AP identity: slot=%s session=%s",
                safe_slot_name,
                self.bridge_session_id,
            )


    def on_package(self, cmd: str, args: dict) -> None:
        """Packet reaction after CommonClient processessesesssessesss"""

        if cmd == "ReceivedItems":
            self.write_item_snapshot()
            return

        if cmd == "RoomUpdate":
            self.write_checked_location_snapshot()
            return

        if cmd != "Connected":
            return

        self.slot_data = args.get("slot_data", {})
        raw_guid_mapping = self.slot_data.get(
            "location_id_by_guid",
            {},
        )

        self.location_id_by_guid = {
            guid.upper(): location_id
            for guid, location_id in raw_guid_mapping.items()
        }

        logger.debug(
            "Loaded %d Echo Point Nova pickup GUIDs",
            len(self.location_id_by_guid),
        )

        for guid, location_id in self.location_id_by_guid.items():
            logger.debug(
                "GUID %s -> location %s",
                guid,
                location_id,
            )

        self.bridge_session_id = (
            f"{self.server_seed_name}:{self.team}:{self.slot}"
        )

        try:
            self.session_path.write_text(
                self.bridge_session_id + "\n",
                encoding="utf-8",
            )
        except OSError as error:
            logger.error(
                "Could not write session file: %s",
                error,
            )
        else:
            logger.debug(
                "Bridge session: %s",
                self.bridge_session_id,
            )

        self.write_identity_snapshot()

        self.write_item_snapshot()

        self.write_checked_location_snapshot()

async def outbound_watcher(
        context: EchoPointNovaContext
) -> None:
    """Read checks written by my Lua mod"""

    # Prevents the same line from being repeatedly processed. Should be fine if replayed after a restart since AP checks
    # are idempotent.
    processed_messages: set[str] = set()

    logger.debug(
        "Watching game bridge outbound: %s",
        context.outbox_path,
    )

    while not context.exit_event.is_set():
        # Wait for auth and slot data
        if not context.slot:
            await asyncio.sleep(0.25)
            continue

        if context.outbox_path.exists():
            try:
                outbound_text = context.outbox_path.read_text(
                    encoding="utf-8"
                )
            except OSError as error:
                logger.warning(
                    "Could not read UE4SS outbound: %s",
                    error,
                )
                await asyncio.sleep(1)
                continue

            for raw_line in outbound_text.splitlines():
                message = raw_line.strip()

                if not message or message in processed_messages:
                    continue

                parts = message.split("|", 2)

                if len(parts) != 3 or parts[0] != "CHECK":
                    logger.debug(
                        "Ignoring old or messed up bridge message: %s",
                        message,
                    )
                    processed_messages.add(message)
                    continue
                
                command, session_id, value = parts

                if session_id != context.bridge_session_id:
                    logger.debug(
                        "Ignoring check from old AP session: %s",
                        session_id,
                    )
                    processed_messages.add(message)
                    continue

                guid = value.strip().upper()
                location_id = context.location_id_by_guid.get(guid)

                if location_id is None:
                    logger.debug(
                        "Ignoring bad pickup GUID: %s",
                        guid,
                    )
                    processed_messages.add(message)
                    continue

                newly_sent = await context.check_locations(
                    {location_id}
                )

                if newly_sent:
                    location_name = (
                        context.location_names.lookup_in_game(
                            location_id,
                            context.game,
                        )
                    )
                    logger.info(
                        "Sent check: %s",
                        location_name,
                    )

                processed_messages.add(message)

        await asyncio.sleep(0.25)

async def main(launch_args: Sequence[str] = ()) -> None:
    parser = get_base_parser(
        description="Echo Point Nova Archipelago Client"
    )

    parser.add_argument(
        "--name",
        default=None,
        help="Archipelago slot name",
    )

    parser.add_argument(
        "--bridge-dir",
        default=None,
        type=Path,
        help=(
            "Optional advanced override for the UE4SS bridge directory. "
            "The Greylock Win64 directory and Steam libraries are detected "
            "automatically."
        ),
    )

    parser.add_argument(
        "url",
        nargs="?",
        help="Archipelago connection URL",
    )

    args = handle_url_arg(
        parser.parse_args(tuple(launch_args)),
        parser=parser,
    )

    try:
        bridge_directory = find_bridge_directory(args.bridge_dir)
    except FileNotFoundError as error:
        logger.error("%s", error)
        print(f"\n{error}\n")
        return

    logger.debug("Using game bridge: %s", bridge_directory)

    context = EchoPointNovaContext(
        args.connect,
        args.password,
        bridge_directory,
    )

    # Gotta keep the client from prompting the slot
    context.auth = args.name

    context.server_task = asyncio.create_task(
        server_loop(context),
        name="ServerLoop",
    )

    if gui_enabled and not getattr(args, "nogui", False):
        context.run_gui()

    context.run_cli()

    bridge_task = asyncio.create_task(
        outbound_watcher(context),
        name="GameBridgeWatcher",
    )

    await context.exit_event.wait()

    bridge_task.cancel()
    try:
        await bridge_task
    except asyncio.CancelledError:
        pass

    context.server_address = None
    await context.shutdown()

def launch(*launch_args: str) -> None:
    """Start the text client from either Python or Archipelago Launcher."""

    Utils.init_logging(
        "EchoPointNovaClient",
        exception_logger="Client",
    )

    colorama.just_fix_windows_console()
    try:
        asyncio.run(main(launch_args))
    finally:
        colorama.deinit()


if __name__ == "__main__":
    import sys

    launch(*sys.argv[1:])

