# Museum Heist (Hide and Seek)

A Roblox asymmetric multiplayer game. **Thieves** sneak through a museum, steal artifacts and carry them out an exit.
**Guards** hunt them with a flashlight, a tablet of security-camera feeds and an alarm. Thieves can *blend in* by
posing like a statue beside a prop; a guard's flashlight only catches a posed thief who moves (or is lit for long enough /
approached closely). Needs at least 2 players for a round.

If you are picking this project up (human, Codex or Claude Code), read this file, then [docs/HANDOFF.md](docs/HANDOFF.md).
Also read [CLAUDE.md](CLAUDE.md) for the coding guidelines used on this project.

## What lives where

| Path | What it is |
|---|---|
| `src/server` | ServerScriptService: round loop, map, flashlight, artifacts, alarm, lobby, tension events |
| `src/shared` | ReplicatedStorage: `ThiefController` (blend + sprint), `Poses`, `Ui` helpers, remote events (`*.model.json`) |
| `src/client` | StarterPlayerScripts: round HUD, spectating, noise pings, camera |
| `src/gui` | StarterGui: Guard Tablet, Thief HUD, Blend score meter |
| `src/storage` | ServerStorage: Tablet and Flashlight tools, artifact models, coin-flip tool |
| `default.project.json` | Rojo project (port 34875, place id 92148171243348) |
| `studio/MuseumHeist.rbxl` | Full snapshot of the Roblox place (version 25, 2026-12-11) |
| `studio/MapAssets.rbxm` | Snapshot of `ReplicatedStorage.MapAssets` (the room/prop models) |
| `studio/build_lobby.luau` | Script that builds `Workspace.Lobby` (the gift shop) in Studio |
| `blender/*.py` | Python (bpy) scripts that generate every 3D model procedurally |
| `GameAssets/*.glb` | Exported models (halls, 4 themed rooms, atrium, 16 exhibit rooms, 4 props) |

**Important:** Rojo only syncs scripts and small models from `src/`. Things saved *inside the Roblox place* (not in
Rojo): `MapAssets` (uploaded meshes), `Workspace.Lobby`, lighting, teams' spawn setup. The `.rbxl`/`.rbxm` snapshots in
`studio/` are the backup of that; refresh them whenever you change those things.

## Setup

```bash
# install tools (rokit.toml pins rojo 7.7.1, StyLua, selene)
rokit install
rojo serve            # then connect the Rojo plugin in Studio
```

Open the place: either the Roblox place `92148171243348` (Team Create, owner's account) or, to work offline, open
`studio/MuseumHeist.rbxl` in Studio and connect Rojo to it. Lint with `selene src`, format with `stylua src`.

## Round loop

`RoundManager` cycles **Intermission (30s) -> RoleSelection (8s) -> InGame (300s) -> PostGame (8s)**. State replicates
through Workspace attributes (`RoundState`, `RoundEndsAt`, `RoundMap`, `RoundResult`). Roles are teams (`Guards`,
`Thieves`); lobby players have none; caught thieves get the player attribute `Spectating`. Thieves win by carrying out
`ARTIFACTS_TO_WIN` (3) artifacts; guards win by catching everyone or when time runs out. During the last 60 seconds
`TensionEvents` runs the red "Sweep" alarm (guards speed up, thief stamina drains faster). Lobby players vote on the map
and pick a guard loadout / thief perk at stations in the gift shop (`LobbyService`; attributes `GuardLoadout`, `ThiefPerk`).

Each script has a header comment describing its contract and the attributes it replicates. Read those first.

## Status

Phases 1-5 are done and on `main`: core mechanics, museum + stealth + heist + round loop, guard tablet (feeds, Alerts page),
asset import (the 20 models listed in HANDOFF.md are uploaded to Roblox). The map is currently **randomly generated**
by `MapGenerator` from the room modules.

**In flight:** a "grand museum" redesign (one large hand-designed museum with rotating exhibits instead of the random map)
is on branch `claude/clever-carson-82953e`. It is **not merged on purpose** - see HANDOFF.md.
