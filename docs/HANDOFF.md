# Handoff notes

Everything a new contributor (or AI agent) needs that is not obvious from the code. Written 2026-12-11 from the original
author's working notes.

## 1. Where the game really lives

The game is a Roblox place (id `92148171243348`, Team Create, owned by the project owner). The repo has two kinds of content:

1. **Rojo-synced code** in `src/` (scripts, remotes, tools, artifact models). Source of truth is the repo.
2. **Things saved only in the place**, backed up as snapshots in `studio/`:
   - `ReplicatedStorage.MapAssets` (uploaded room/prop models) -> `studio/MapAssets.rbxm`
   - `Workspace.Lobby` (gift shop; rebuilt by `studio/build_lobby.luau`), lighting, spawns
   - whole place -> `studio/MuseumHeist.rbxl` (place version 25)

   These do not update themselves. After changing them in Studio, re-export and commit the snapshots.
   To fetch the saved place by API: Open Cloud `GET /asset-delivery-api/v1/assetId/92148171243348` (API key scope
   `legacy-asset:manage`), download the URL it returns, decompress with `zstd`.

If you cannot access the Roblox place, open `studio/MuseumHeist.rbxl` locally, run `rojo serve`, and connect the plugin.
You will not be able to publish to the original place or use the uploaded asset IDs below unless the owner shares them
(assets are owned by the owner's account; for a fork you must re-upload the GLBs from `GameAssets/`).

## 2. Uploaded asset IDs (do not re-upload for the original place)

Props: Bench=79853184759492, PottedPlant=103225446495707, SuitOfArmor=107287418997554, TrashReceptacle=82515529869757.

Exhibit rooms: Egypt=113006724831691, Medieval=124785058238994, Space=121484964481779, Japan=120284109689770,
Ruins=88422884344193, Jurassic=117724695250896, Aviation=135673834853184, Automobile=100370591942378,
Arctic=118477591059414, Maya=80833215176075, Music=118294342843164, Clockwork=88339081624408,
Botanical=89952130029337, Chess=110246039143202, Western=139928163327140, Crystals=83610564147788.

### How Blender exports become MapAssets models

`AssetService:LoadAssetAsync(id)`, take the named child, `PivotTo(CFrame.Angles(0, math.pi, 0))`,
`WorldPivot = CFrame.identity`, `ScaleTo(1/0.28)`, anchor all parts, give `_Shell` parts `PreciseConvexDecomposition`
collision. Rooms go in `ReplicatedStorage.MapAssets`, props in `MapAssets.Standalone`.

**`Facing` attribute** (degrees) on a part marks it as a blendable prop: `MapGenerator` tags it `BlendProp`. Its front is
`(part.CFrame * CFrame.Angles(0, math.rad(Facing), 0)).LookVector`.

## 3. Models are generated, not hand-made

`blender/*.py` build everything with bpy (`build.py` = halls + 4 themed rooms, `atrium.py`, `exhibits.py`/
`build_exhibits.py`, `props.py`; textures in `blender/textures`). Run inside Blender:

```python
exec(compile(open(path).read(), path, "exec"), {"__file__": path})
```

or headless: `blender --background --python blender/build.py`. Outputs land in `GameAssets/`. Rooms are modules (imported at 1/0.28 scale)
that connect on a grid (openings listed at the top of `src/server/MapGenerator.luau`).

## 4. Testing a match

A round needs 2 players, so a solo playtest stays in the lobby. In Studio use *Test > Local Server with 2 players*, or from
the Studio MCP `execute_luau` call `StudioTestService:ExecuteMultiplayerTestAsync(2, ...)`. Notes learned the hard way:
- Screenshots omit AlwaysOnTop BillboardGuis and core UI (noise markers, proximity prompts); check those by eye.
- Several statues/halls share names; find the one near a player by distance, not path.
- Equip the Tablet with the **2** key (a script that resets `CameraType` breaks the camera feed).
- Wait for one test's server window to exit before starting another.
- Keep tests to 2 clients; the author's machine has 8 GB of RAM.

## 5. In-flight work: the "grand museum" redesign

Branch **`claude/clever-carson-82953e`** (pushed to origin, **not merged**). It replaces the random `MapGenerator` with
`MuseumSetup` + one big fixed museum, with 15 rotating exhibits on 5 stages (`ExhibitService`/`ExhibitClient`), a shared
floor plan (`src/shared/MuseumPlan.luau`), `blender/grand/*` (model generators), `GameAssets/Grand/*.glb`, and the builder
`studio/museum/*` (run in Studio to create `Workspace.Museum` from the uploaded models). It uses `studio.project.json`
(port 34876) instead of `default.project.json`.

State: layout, pathfinding, exhibit rotation and a 2-player round pass with plain blocks as stand-ins. **The GLBs have not
been uploaded to Roblox**, so `studio/museum/AssetIds.luau` is empty and the museum is not built in the place.

**Do not merge it to `main` until the museum exists in the place** - the new code needs `Workspace.Museum` and would
break rounds otherwise.

To finish it:
1. Upload the 20 GLBs in `GameAssets/Grand/` as Models (Studio Asset Manager / Open Cloud), fill in `studio/museum/AssetIds.luau`.
2. `rojo serve studio.project.json`, connect the plugin, then in the command bar (Edit mode):
   `require(game.ServerStorage.StudioBuild.Build).All()`. Check the importer keeps model orientation.
3. Remaining polish: lighting (about 230 lights and 7,400 instances, over the 150 lights / 4,500 instances targets),
   paintings (`studio/museum/Pictures.luau`), screenshots, a second improvement pass, save the place.
4. Then merge to `main` and refresh the `studio/` snapshots.

(Note: the branch had a few uncommitted tweaks to `ExhibitClient.client.luau`, `studio/museum/Assets.luau` and `Kit.luau`
in the author's working copy when this was written; they are not in the pushed branch.)

## 6. Conventions

- Luau `--!strict`, tabs, StyLua + selene (`rokit.toml`). Every script opens with a header comment on its contract;
  replicated state is Workspace/Player/Character *attributes* (listed in those headers), not RemoteEvents, where possible.
- The server owns all game state (blend, stamina, carrying, catching); clients send input and draw.
- Keep changes surgical; see `CLAUDE.md`.
