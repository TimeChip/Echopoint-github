# Echo Point Nova Archipelago

An unofficial [Archipelago](https://archipelago.gg/) integration for **Echo
Point Nova**.

Permanent pickups become Archipelago location checks, and items received from
the multiworld are applied to the bound game profile. The current integration
supports guns, movement abilities, the Pickaxe, Progressive Powers,
Progressive Artifacts, and Agility Orbs. It does not control story or quest
progression.

> This project is a work in progress. Back up important saves before testing a
> new release.

## Requirements

- Echo Point Nova on Windows
- Archipelago 0.6.9
- UE4SS 3.0.1 installed in the game's `Win64` folder

## Downloads

Download these two files from the repository's latest GitHub release. Until a
release is published, the same files are available in the [`dist`](dist)
folder:

- `echopoint_nova.apworld`
- `EchoPointNova-AP-Mod.zip`

An example player file is available at
[`examples/Echo Point Nova.yaml`](examples/Echo%20Point%20Nova.yaml).

## Install the APWorld

1. Close the Archipelago Launcher.
2. Double-click `echopoint_nova.apworld`.
3. If Windows asks which program to use, select the Archipelago Launcher.
4. Reopen the Archipelago Launcher. **Echo Point Nova Client** should now
   appear in the component list.

## Install the game mod

1. In Steam, right-click **Echo Point Nova**.
2. Select **Manage > Browse local files**.
3. Open:

   ```text
   Greylock\Binaries\Win64
   ```

4. Extract `EchoPointNova-AP-Mod.zip` directly into the `Win64` folder.
5. Allow Windows to merge the `Mods` folder and replace older mod files.

The resulting files should include:

```text
Win64\Mods\EPNArchipelagoObserver\scripts\main.lua
Win64\Mods\EPNArchipelagoObserver\scripts\catalog.lua
Win64\Mods\EPNArchipelagoNative\dlls\main.dll
```

## Connect and bind a profile

1. Start or join your Archipelago room.
2. Open **Echo Point Nova Client** from the Archipelago Launcher.
3. Enter the server address, slot name, and password when requested.
4. Start Echo Point Nova and load the game profile you want to use for this
   Archipelago slot.
5. Press `F10` to open the UE4SS console.
6. Enter:

   ```text
   epbind
   ```

7. Check that the displayed profile and AP slot are correct, then enter:

   ```text
   epbind confirm
   ```

The connection becomes active immediately; restarting the game is not
required. You can verify it with:

```text
epapstatus
```

It should report `gate=AUTHORIZED`.

`epbind confirm` binds the current AP slot and seed to the exact profile that
is loaded. Do not confirm while a different save is open.

## Repository layout

```text
dist/          Ready-to-install APWorld and Win64 mod ZIP
examples/      Example Archipelago player YAML
src/apworld/   APWorld source
src/runtime/   UE4SS Lua runtime source
src/native/    Native UE4SS mod source
src/apworld/tools/  Catalog generation tools
```

## Disclaimer

This is an unofficial community project. It is not affiliated with Greylock
Studio or the Archipelago project.
