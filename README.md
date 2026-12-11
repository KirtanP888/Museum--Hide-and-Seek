# Museum Heist (Hide and Seek)

A Roblox asymmetric multiplayer game. **Thieves** sneak through a museum, steal artifacts and carry them out an exit.
**Guards** hunt them with a flashlight, a tablet of security-camera feeds and an alarm. Thieves can *blend in* by
posing like a statue beside a prop; a guard's flashlight only catches a posed thief who moves (or is lit for long enough /
approached closely). Needs at least 2 players for a round.

If you are picking this project up (human, Codex or Claude Code), read this file, then [docs/HANDOFF.md](docs/HANDOFF.md).
Open work is on [TASKS.md](TASKS.md): **claim a task there (commit and push the claim) before you start it.**
Also read [CLAUDE.md](CLAUDE.md) for the coding guidelines used on this project.

## What lives where

| Path | What it is |
|---|---|
| `src/server` | ServerScriptService: round loop, museum setup, rotating exhibits, flashlight, artifacts, alarm, lobby, tension events |
| `src/shared` | ReplicatedStorage: `ThiefController` (blend + sprint), `Poses`, `Ui` helpers, `MuseumPlan` (floor plan), `ExhibitCatalogue`, remote events (`*.model.json`) |
| `src/client` | StarterPlayerScripts: round HUD, spectating, noise pings, camera, exhibit curtains and signs |
| `src/gui` | StarterGui: Guard Tablet, Thief HUD, Blend score meter |
| `src/storage` | ServerStorage: Tablet and Flashlight tools, artifact models, coin-flip tool |
| `default.project.json` | Rojo project for the game code (port 34875, place id 92148171243348) |
| `studio.project.json` | The same plus the museum builder (port 34876); use it to work on the museum |
| `studio/museum` | The builder: creates `Workspace.Museum`, the exhibits and the lighting in Studio |
| `.claude/skills` | Claude Code skills used on this project (Roblox, Blender). Copies of three third-party repos, each with its own README/licence: AshExplained/roblox-skills, brockmartin/roblox-game-skill, kevinbadi/blender-skills |
| `studio/MuseumHeist.rbxl` | Snapshot of the Roblox place, exported 2026-12-11 with the grand museum, exhibits and lobby in it. Re-export after changing them in Studio |
| `studio/MapAssets.rbxm` | The old random map's room and prop models, no longer used |
| `studio/build_lobby.luau` | Script that builds `Workspace.Lobby` (the gift shop) in Studio |
| `blender/*.py` | Python (bpy) scripts that generate every 3D model procedurally |
| `GameAssets/*.glb` | The old random map's models, no longer used |
| `blender/grand`, `GameAssets/Grand` | The museum's model and painting generators, and what they export |

**Important:** Rojo only syncs scripts and small models from `src/`. Things saved *inside the Roblox place* (not in
Rojo): `Workspace.Museum`, `ReplicatedStorage.Exhibits`, `Workspace.Lobby`, lighting, teams' spawn setup. The museum and lobby can
be rebuilt with the scripts in `studio/`; `studio/MuseumHeist.rbxl` is meant to back up the whole place, so refresh it
whenever you change those things.

## Setup

```bash
# install tools (rokit.toml pins rojo 7.7.1, StyLua, selene)
rokit install
rojo serve            # then connect the Rojo plugin in Studio
```

Open the place: either the Roblox place `92148171243348` (Team Create, owner's account) or, to work offline, open
`studio/MuseumHeist.rbxl` in Studio and connect Rojo to it. The snapshot already contains the museum. Lint with `selene src studio/museum`, format with `stylua src studio/museum`.

## Round loop

`RoundManager` cycles **Intermission (30s) -> RoleSelection (8s) -> InGame (300s) -> PostGame (8s)**. State replicates
through Workspace attributes (`RoundState`, `RoundEndsAt`, `RoundMap`, `RoundResult`). Roles are teams (`Guards`,
`Thieves`); lobby players have none; caught thieves get the player attribute `Spectating`. Thieves win by carrying out
`ARTIFACTS_TO_WIN` (3) artifacts; guards win by catching everyone or when time runs out. During the last 60 seconds
`TensionEvents` runs the red "Sweep" alarm (guards speed up, thief stamina drains faster). Lobby players vote on the map
and pick a guard loadout / thief perk at stations in the gift shop (`LobbyService`; attributes `GuardLoadout`, `ThiefPerk`).

Each script has a header comment describing its contract and the attributes it replicates. Read those first.

The map vote only chooses the weather (`Standard` or `Thunderstorm`); every round uses the same museum.

## Status

Done: core mechanics, stealth, heist, round loop, guard tablet (feeds, Alerts page), and the grand museum: 31 rooms on two
floors. The server picks five of the 15 exhibits during intermission and keeps them on display for the whole round.

The museum is built and saved in the Roblox place (version 46), but that version has **not been published**. What is still
unchecked is listed in HANDOFF.md.
