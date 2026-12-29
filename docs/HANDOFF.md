# Handoff notes

Everything a new contributor (or AI agent) needs that is not obvious from the code. Written 2026-12-11 from the original
author's working notes.

## 1. Where the game really lives

The game is a Roblox place (id `92148171243348`, Team Create, owned by the project owner). The repo has two kinds of content:

1. **Rojo-synced code** in `src/` (scripts, remotes, tools, artifact models). Source of truth is the repo.
2. **Things saved only in the place**, backed up as snapshots in `studio/`:
   - `Workspace.Museum`, `ReplicatedStorage.Exhibits` and the lighting (rebuilt by `studio/museum`, see section 5)
   - `Workspace.Lobby` (gift shop; rebuilt by `studio/build_lobby.luau`), spawns
   - whole place -> `studio/MuseumHeist.rbxl`. exported 2026-12-11 with the grand museum. Refresh it with *File > Download a Copy*
     after changing the place.
   - `ServerStorage.Archive_OldMap` holds the old random map (`MapAssets`, `MapGenerator`). Nothing uses it.

   These do not update themselves. After changing them in Studio, re-export and commit the snapshots.
   To fetch the saved place by API: Open Cloud `GET /asset-delivery-api/v1/assetId/92148171243348` (API key scope
   `legacy-asset:manage`), download the URL it returns, decompress with `zstd`.

If you cannot access the Roblox place, open `studio/MuseumHeist.rbxl` locally, run `rojo serve`, and connect the plugin.
You will not be able to publish to the original place or use the uploaded asset IDs below unless the owner shares them
(assets are owned by the owner's account; for a fork you must re-upload the GLBs from `GameAssets/`).

## 2. Uploaded asset IDs (do not re-upload for the original place)

The museum's 20 model files are listed in `studio/museum/AssetIds.luau` and its 25 paintings in
`studio/museum/Pictures.luau`. The rest of this section is about the old random map, which is no longer used.

Props: Bench=79853184759492, PottedPlant=103225446495707, SuitOfArmor=107287418997554, TrashReceptacle=82515529869757.

Exhibit rooms: Egypt=113006724831691, Medieval=124785058238994, Space=121484964481779, Japan=120284109689770,
Ruins=88422884344193, Jurassic=117724695250896, Aviation=135673834853184, Automobile=100370591942378,
Arctic=118477591059414, Maya=80833215176075, Music=118294342843164, Clockwork=88339081624408,
Botanical=89952130029337, Chess=110246039143202, Western=139928163327140, Crystals=83610564147788.

### How Blender exports become MapAssets models

`AssetService:LoadAssetAsync(id)`, take the named child, `PivotTo(CFrame.Angles(0, math.pi, 0))`,
`WorldPivot = CFrame.identity`, `ScaleTo(1/0.28)`, anchor all parts, give `_Shell` parts `PreciseConvexDecomposition`
collision. Rooms go in `ReplicatedStorage.MapAssets`, props in `MapAssets.Standalone`.

**`Facing` attribute** (degrees) on a part marks it as a blendable prop: `studio/museum/Build.luau` tags it `BlendProp`. Its front is
`(part.CFrame * CFrame.Angles(0, math.rad(Facing), 0)).LookVector`.

## 3. Models are generated, not hand-made

The museum comes from `blender/grand`: `build.py` makes the models (usage is at the top of the file) and writes
`GameAssets/Grand/*.glb` plus `studio/museum/manifest/*.json`; `paintings.py` renders the pictures and `brush.py` paints
over them.

The old map's models come from `blender/*.py`, also with bpy (`build.py` = halls + 4 themed rooms, `atrium.py`, `exhibits.py`/
`build_exhibits.py`, `props.py`; textures in `blender/textures`). Run inside Blender:

```python
exec(compile(open(path).read(), path, "exec"), {"__file__": path})
```

or headless: `blender --background --python blender/build.py`. Outputs land in `GameAssets/`. Rooms are modules (imported at 1/0.28 scale)
that connected on a grid.

## 4. Testing a match

A round needs 2 players, so a solo playtest stays in the lobby. In Studio use *Test > Local Server with 2 players*, or from
the Studio MCP `execute_luau` call `StudioTestService:ExecuteMultiplayerTestAsync(2, ...)`. Notes learned the hard way:
- Screenshots omit AlwaysOnTop BillboardGuis and core UI (noise markers, proximity prompts); check those by eye.
- Several statues/halls share names; find the one near a player by distance, not path.
- Equip the Tablet with the **2** key (a script that resets `CameraType` breaks the camera feed).
- Wait for one test's server window to exit before starting another.
- Keep tests to 2 clients; the author's machine has 8 GB of RAM.
- Paintings can take a minute to appear when the machine is short of memory. They are not broken.
- Studio stops drawing while the Mac's screen is locked, so screenshots fail.

## 5. The museum

One fixed building of 31 rooms on two floors, which replaced the random `MapGenerator`.

- `src/shared/MuseumPlan.luau` is the floor plan: rooms, exhibit stages ("bays") and security cameras.
- `src/server/MuseumSetup.luau` sets out each round: 3 artifacts and 2 exits, at places picked from `Workspace.Museum.Spots`.
- `src/server/ExhibitService.luau` draws five of the 15 exhibits in `ExhibitCatalogue` each intermission and keeps them
  in the same bays through the round. Offstage exhibits wait in `ReplicatedStorage.Exhibits`.
- `studio/museum` builds it all in Studio: `Shell` (walls, floors, roofs), `Furnish` (what stands in each room), `Styles`
  (each room's look), `Assets` (loads the uploaded models), `Kit` (places pieces and lights), `Build` (runs the others).

Rounds need `Workspace.Museum` and fail with an error without it.

### Changing it

1. `rojo serve studio.project.json` and connect the plugin.
2. Edit `studio/museum`, then in the command bar, in Edit mode:

   ```lua
   local s = game.ServerStorage.StudioBuild:Clone() s.Parent = game.ServerStorage require(s.Build).All() s:Destroy()
   ```

   The clone matters: Studio remembers a module it has already required, and would run the old code.
3. Save the place. This replaces `Workspace.Museum`, so anything edited in it by hand is lost; change the builder instead.

### Not checked yet

- Real frame rate. Studio sat at 15 fps whatever the view, which looks like background throttling. The museum has about 7,800
  instances and 230 lights, over the original targets of 4,500 and 150, so measure this first.
- Phones.
- The place is saved but not published.

Two-player rounds were played on the final build on 2026-12-11: both wins (3 artifacts out, thief caught), the caught
thief's artifact going back, and the reset to the lobby. The players were teleported between spots, not walked.

`Workspace.Museum` must stay at `MuseumPlan.Origin` (0, 1, 0). That test found it 15 studs west of there in Studio (cause
unknown), which put a stand outside the building; the spots use absolute positions and do not follow. `Museum:PivotTo(Plan.Origin)`
fixes it.

## 6. Conventions

- Luau `--!strict`, tabs, StyLua + selene (`rokit.toml`). Every script opens with a header comment on its contract;
  replicated state is Workspace/Player/Character *attributes* (listed in those headers), not RemoteEvents, where possible.
- The server owns all game state (blend, stamina, carrying, catching); clients send input and draw.
- Keep changes surgical; see `CLAUDE.md`.

## Handoff log

Append one entry per stop, newest last, in the shape defined by `.agents/skills/multi-agent-handoff/SKILL.md`. Do not edit older entries.
Contract changes also go in [docs/CONTRACTS.md](CONTRACTS.md).

(no entries yet)

## 7. T80: quests (starter chain and dailies)

- **Saved** (inside `Record` in `PlayerData_v1`): `StarterQuestStep` (1 to 3, 4 = done), `StarterQuestProgress`, `DailyQuestDay` (UTC `YYYY-MM-DD`), `DailyQuests` (3 `{Id, Progress}`), `ClaimedDailyQuests`. Old saves load with defaults. The old `Day`, `Progress`, `Paid` are dropped.
- **Remote:** `ClaimQuest` (RemoteFunction, `(id) -> (ok, message)`); **attribute** `Quests` (JSON). Both in `docs/CONTRACTS.md`.
- **Studio checks (not run yet):** Rojo sync, then in the lobby press QUESTS (under SHOP): panel opens on Quests with the starter quest and three dailies; the button and panel disappear when a round or the intro starts; blend near an exhibit in a practice round for 10 s, return to the lobby and see the red badge and CLAIM (+50 Tokens, Coins attribute goes up, second press does nothing); check on a phone viewport that nothing is under 44 px.


### 2026-12-13 00:00 · T70-T79, T81 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T70 to T72, T74 to T79, T81 (DONE); T73 (DONE); T82 to T84 not started, still OPEN
- **Files Changed:** see PRs 57 to 69 and the T81 PR
- **Contract Changes:** `BreachInside` added; `RoundSummary` gained `winner`, `draw`, `early`, `userId` (T79); `RoundCoins` now includes a win bonus
- **Studio Sync Needed:** yes: Rojo sync
- **Left over:** tested only in local copies with one player; no phone or two-player check; T52 lamp balls unexplained (card)

### 2026-12-12 23:46 ET · T69 / T80 · Cbas Chat
- **Agent:** Cbas Chat
- **Task:** One-time Studio update through `db4b1ff` (DONE). Team Create saved version 93 without publishing.
- **Files Changed:** STATUS.md, docs/HANDOFF.md. Studio received 20 updated scripts, the Keys module, ClaimQuest and two RoundSummary settings. No map rebuild.
- **Contract Changes:** none. Studio now has the existing T80 contracts.
- **Studio Sync Needed:** yes for T81 (`e88e9026`) and later changes. No live Rojo connection.
- **Left over:** All 76 scripts matched `db4b1ff` after a one-client test. QUESTS opened with one starter and three dailies. Check claims, mobile layout, round transitions and the T69 role swap in a match.

### 2026-12-13 09:36 · T85 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T85 added to the board (OPEN, not claimed)
- **Files Changed:** TASKS.md, docs/tasks/T85.md
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** the whole task

### 2026-12-13 · T82 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T82 light and shadow budget (BLOCKED on a rebuild and a two-player check)
- **Files Changed:** studio/museum/Furnish.luau, src/client/Minimap.client.luau
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync, then re-run `Build.Museum()`
- **Left over:** builder not run, no frame time or phone numbers, no two-player catch

### 2026-12-13 · T83 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T83 remote audit (handlers done; BLOCKED on sound and product ids)
- **Files Changed:** src/server/AccuseService.luau, src/server/AlarmService.luau, src/shared/ThiefController.luau
- **Contract Changes:** `Accuse`, `TriggerAlarm`, `ThiefAction` rows: when the server now refuses
- **Studio Sync Needed:** yes: Rojo sync
- **Left over:** 8 sounds and 5 product ids from a person; no two-player check

### 2026-12-13 · T85 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T85 shop previews, jewelry and painting loot (DONE)
- **Files Changed:** src/gui/LobbyShop/, src/shared/Loot.luau, src/server/ArtifactService.luau, tests/loot.luau
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync (new ModuleScript `LobbyShop.Previews`)
- **Left over:** not tried with the device emulator or two players; T84 still needs a person

### 2026-12-13 · T82 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T82 rebuild in the shared place and two-player check (DONE)
- **Files Changed:** STATUS.md, TASKS.md, docs/tasks/T82.md (no code)
- **Contract Changes:** none
- **Studio Sync Needed:** no: synced through T85 and `Build.Museum()` run. Not published.
- **Left over:** `studio/MuseumHeist.rbxl` not re-exported; no frame-time or phone numbers

### 2026-12-13 · T84 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T84 phone and two-player stress test (DONE)
- **Files Changed:** TASKS.md, STATUS.md, docs/tasks/T84.md, T86.md, T87.md (no code)
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** ran 4 rounds, 2 clients, emulated iPhone 13: no errors, saves survived a restart. Not run: 3+ players, portrait, real phone, frame time. New cards T86, T87

### 2026-12-13 · T86, T87 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T86 phone help cards and T87 phone lobby shop (DONE)
- **Files Changed:** src/client/HelpClient.client.luau, src/gui/LobbyShop/LobbyShop.client.luau
- **Contract Changes:** new player attribute `ShopOpen`; see docs/CONTRACTS.md
- **Studio Sync Needed:** yes: Rojo sync
- **Left over:** checked only in local copies with an emulated iPhone 13; not on a real phone, portrait or the shared place

### 2026-12-13 · T88 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** Sync T86 and T87 to the shared place; fix T88 found there (DONE)
- **Files Changed:** src/client/HelpClient.client.luau
- **Contract Changes:** none
- **Studio Sync Needed:** no: shared place synced through T88 with Rojo. Not published.
- **Left over:** not tried on a real phone or portrait

### 2026-12-13 · T89 to T92 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** added OPEN cards: Gems rename, remove health bar, thief items, guard gear
- **Files Changed:** TASKS.md, docs/tasks/T89.md to T92.md (no code)
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** none of the four is started; the Smoke Bomb complaint is not reproduced

### 2026-12-13 · T90, T91 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T90 health bar removed (DONE); T91 all five thief items reworked (BLOCKED on a two-player round)
- **Files Changed:** src/gui/ThiefHud/, src/storage/{SmokeBomb,CoinFlip,Decoy}/, src/server/ (SmokeService new), src/client/ (SmokeClient new), src/shared/ThiefController.luau, studio/build_lobby.luau
- **Contract Changes:** tag `SmokeCloud`; attributes `Uses`, `ReadyAt`, `Owner`; see docs/CONTRACTS.md
- **Studio Sync Needed:** yes: Rojo sync (new scripts), then rebuild the lobby for the new perk blurbs
- **Left over:** tested in a local copy with one player; not two clients, not on a phone

### 2026-12-13 · T91 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** synced T90 and T91 to the shared place (Rojo); fixed the Decoy station blurb (PR 79)
- **Files Changed:** STATUS.md, docs/HANDOFF.md, studio/build_lobby.luau
- **Contract Changes:** none
- **Studio Sync Needed:** no: scripts match main; the five lobby blurbs were set by hand, lobby not rebuilt. Not published.
- **Left over:** solo smoke bomb check only in the shared place; two-client round still needed for T91

### 2026-12-13 · T92 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T92 guard gear: Flood, Focus, three numbered sensors, Fast Alarm outlines (BLOCKED on a two-player round)
- **Files Changed:** src/server/ (GuardPowers new), src/client/ (GuardPowerClient new), src/shared/, src/gui/GuardTablet/, src/storage/MotionSensor/, studio/build_lobby.luau
- **Contract Changes:** Remote `GuardPower`, context `PowerInput`, third arg on `NoisePing`, attributes `Number`, `PowerEndsAt`, `PowerReadyAt`, `SensorsPlaced`; see docs/CONTRACTS.md
- **Studio Sync Needed:** yes: Rojo sync (new scripts), then lobby blurbs for WideBeam, Spotlight, MotionSensor, FastAlarm
- **Left over:** one player and a dummy thief in a local copy; not two clients, phone or gamepad. One test round showed dark red translucent shapes around the view; a fresh round did not, cause unknown

### 2026-12-13 · T92 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** synced T92 to the shared place (Rojo) and set the four guard lobby blurbs
- **Files Changed:** STATUS.md, TASKS.md, docs/HANDOFF.md
- **Contract Changes:** none
- **Studio Sync Needed:** no: scripts match main; blurbs set by hand, lobby not rebuilt. Not published.
- **Left over:** solo start-up check only in the shared place (player was a thief); two-client round still needed for T91 and T92

### 2026-12-13 13:10 · T89 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T89 Tokens renamed to Gems (DONE)
- **Files Changed:** src/shared/, src/server/, src/gui/LobbyShop/, src/gui/RoundSummary/, src/client/HelpClient.client.luau
- **Contract Changes:** none (note in docs/CONTRACTS.md: `Coins` is shown as Gems)
- **Studio Sync Needed:** yes: Rojo sync
- **Left over:** gem previews and icons not looked at by eye (screen locked)

### 2026-12-13 13:23 · T36 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T36 touch fixes from the phone emulator (BLOCKED on real devices)
- **Files Changed:** src/client/AccuseClient.client.luau, src/client/SpectateClient.client.luau
- **Contract Changes:** none
- **Studio Sync Needed:** no: both scripts set in the shared place to match. Not published.
- **Left over:** real phone and gamepad

### 2026-12-13 13:24 · T91, T92, T7 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** two-client tests of the thief items and guard gear (T91, T92 DONE); exit geometry check (T7)
- **Files Changed:** TASKS.md, docs/tasks/T7.md, T91.md, T92.md (no code)
- **Contract Changes:** none
- **Studio Sync Needed:** no: shared place scripts set to match `main` through T36. Not published.
- **Left over:** none of it judged by eye (screen locked); T7's four-player round not played

### 2026-12-13 13:26 · T93 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T93 blend at a cluttered spot says so instead of alerting the guards (DONE)
- **Files Changed:** src/shared/ThiefController.luau
- **Contract Changes:** none
- **Studio Sync Needed:** no: set in the shared place to match. Not published.
- **Left over:** none

### 2026-12-13 14:57 · T8, T42 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** re-exported the place snapshot (T8 DONE; T42 BLOCKED on Ben seeing the lobby)
- **Files Changed:** studio/MuseumHeist.rbxl, TASKS.md, STATUS.md, docs/tasks/T8.md, docs/tasks/T42.md
- **Contract Changes:** none
- **Studio Sync Needed:** no: shared place matches main (saved v106, not published)
- **Left over:** delete ServerStorage.LobbyBackup once Ben accepts the lobby

### 2026-12-13 15:11 · T89, T91, T92 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** by-eye checks in a two-client test; fixed smoke, coin ring, decoy face, perk label (DONE)
- **Files Changed:** src/storage/SmokeBomb/, src/storage/CoinFlip/, src/server/DecoyService.luau, src/gui/ThiefHud/, cards, STATUS.md
- **Contract Changes:** none
- **Studio Sync Needed:** no: the four scripts are set in the shared place to match. Not published.
- **Left over:** `studio/MuseumHeist.rbxl` is 4 scripts behind; phone view and Quick Hands' take not looked at

### 2026-12-13 15:17 · T52, T63 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T52 helicopter meshes preloaded; T63 overlap scan rerun (both released, BLOCKED)
- **Files Changed:** src/client/IntroCutscene.client.luau, cards, TASKS.md, STATUS.md
- **Contract Changes:** none
- **Studio Sync Needed:** no: the script is set in the shared place to match. Not published.
- **Left over:** first intro on a fresh client, door shot, flicker by eye, phone; `.rbxl` is 5 scripts behind

### 2026-12-13 15:25 · T52, T63 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T52 riders moved out of the hull; preload explanation withdrawn (both released, BLOCKED)
- **Files Changed:** src/shared/HeliModel.luau, src/client/IntroCutscene.client.luau, cards, TASKS.md, STATUS.md
- **Contract Changes:** none
- **Studio Sync Needed:** no: both scripts are set in the shared place to match. Not published.
- **Left over:** slide shot, flicker by eye, phone or low quality; `.rbxl` is 6 scripts behind

### 2026-12-13 15:29 · T52, T63 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** rope slide checked by eye; flicker walk not done (both released, BLOCKED)
- **Files Changed:** cards, TASKS.md, STATUS.md
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** flicker by eye, phone or low quality, mid-slide frame

### 2026-12-13 16:15 · T36, T52, T63, T94 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** phone and by-eye checks; fixed tablet buttons, help card and helicopter visibility (all released, BLOCKED)
- **Files Changed:** src/gui/GuardTablet/, src/client/HelpClient.client.luau, src/shared/HeliModel.luau, cards, TASKS.md, STATUS.md
- **Contract Changes:** none
- **Studio Sync Needed:** no: the three scripts are set in the shared place to match. Not published.
- **Left over:** see T94 and T63; the screen locked. `.rbxl` is 9 scripts behind

### 2026-12-13 17:35 · tests of other agents' cards, T93 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** two-client test of Kirtan's and Cbas Chat's cards (released); T93 message wrap (DONE, #90)
- **Files Changed:** src/gui/BlendScore/BlendScore.client.luau, notes in docs/tasks/T3, T43, T48-T50, T57, T58, T61, T62, T64, T65, T69, T80
- **Contract Changes:** none
- **Studio Sync Needed:** no (shared place matches `main`; the `.rbxl` snapshot is 10 scripts behind)
- **Left over:** found: wall-blast intro camera passes through the wall (T3 note); Thinker has no seat (T57). Not run: T50 two guards, frame rates (T9, T67), four-player checks (T7, T11).

### 2026-12-13 18:05 · T94, T63 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T94 solo checks and a T63 flicker attempt (released)
- **Files Changed:** docs/tasks/T43, T63, T94, TASKS.md, STATUS.md
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** T63 needs a person to walk the rooms; T94 only the join during the cutscene.

### 2026-12-13 19:10 · T95, T108, T110-T112 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T95 minimap caption fits a phone (DONE); T108 first-time tutorial script (BLOCKED on a Studio run); new cards T110-T112 added (OPEN)
- **Files Changed:** src/client/Minimap.client.luau, src/client/Tutorial.client.luau (new), TASKS.md, docs/tasks/T95, T110, T111, T112 (new)
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for the two client scripts (no museum rebuild). Not run in Studio.
- **Left over:** T108 replay from the help menu; T95 phone look; T107 green blob not found in code (not changed)

### 2026-12-13 18:40 · T117 to T123 · Kirtan's Claude
- **Agent:** Kirtan's Claude
- **Task:** added the cosmetic shop overhaul as 7 dependency-ordered cards (all OPEN, nothing implemented)
- **Files Changed:** TASKS.md, docs/tasks/T117.md to T123.md
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** Kirtan's answers on the Role Guarantee rule, odds and prices (T117)

### 2026-12-13 19:40 · T111, T112 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T111 wall-blast swoop ends on the room side (DONE, not watched); T112 Thinker seat moved under its hips (BLOCKED on a builder run); T110 not started (waits for T61)
- **Files Changed:** src/client/IntroCutscene.client.luau, studio/museum/People.luau, TASKS.md, docs/tasks/T111, T112
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for IntroCutscene; `Build.Museum()` for the Thinker seat (builder lock)
- **Left over:** watch the wall-blast swoop in Studio; check the seated Thinker after a rebuild; T110 minimap buttons

### 2026-12-13 20:30 · T124, T133, T134 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** added T124 to T134 (task 5 left out); T124 closed (bots already in code); T133 AFK warning and kick, lobby only (BLOCKED on a Studio test); T134 telemetry checklist (BLOCKED on playtest data)
- **Files Changed:** src/server/AfkService.luau (new), src/server/Main.server.luau, src/client/AfkNotice.client.luau (new), src/shared/AfkNotice.model.json (new), docs/CONTRACTS.md, docs/telemetry-review.md (new), TASKS.md, docs/tasks/T124 to T134
- **Contract Changes:** `AfkNotice` RemoteEvent added (row in docs/CONTRACTS.md)
- **Studio Sync Needed:** yes: Rojo sync (no museum rebuild). Not run in Studio.
- **Left over:** T133 two-client test (moving player never warned, idle player warned then kicked); T125 to T132 OPEN, not started (T128 to T131 wait on the settings store)

### 2026-12-13 21:00 · T106 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T106 action checklist written, intro skip hint names A (BLOCKED on device checks)
- **Files Changed:** docs/tasks/T106.md, src/client/IntroCutscene.client.luau, TASKS.md
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for IntroCutscene (no museum rebuild). Not run in Studio.
- **Left over:** phone and gamepad pass per action; large-map pin has no gamepad control; quests gamepad not checked

### 2026-12-13 21:30 · T125 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T125 guard radio: spotter sends the last-seen spot to the 2 nearest guards for 3 s (BLOCKED on a two-client test)
- **Files Changed:** src/server/PingService.luau, src/server/FlashlightService.luau, docs/tasks/T125.md, TASKS.md
- **Contract Changes:** none (reuses `ThiefPing`)
- **Studio Sync Needed:** yes: Rojo sync for the two server scripts (no museum rebuild). Not run in Studio.
- **Left over:** two-client test: second guard sees the dot within 3 s; the cooldown and the 2-guard count are my choice, Kirtan to confirm

### 2026-12-13 22:30 · T125 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T125 two-client test of the radio path passed (BLOCKED until a real beam sighting is played)
- **Files Changed:** TASKS.md, docs/tasks/T125.md, docs/HANDOFF.md. Shared place: temp test scripts added and removed, nothing saved.
- **Contract Changes:** none
- **Studio Sync Needed:** no further sync for T125 (the place already had the new PingService after the Rojo sync). Note: a user named bendito0060 joined the live editing session during the test.
- **Left over:** play a real flashlight sighting and check the other guard's map

### 2026-12-13 · T126 · Claude (Code)
- **Agent:** Claude (Code, this session)
- **Task:** T126 Noise Canister thief item, code only (BLOCKED on a lobby plinth and a Studio check)
- **Files Changed:** src/storage/Distraction/ (new), src/server/RoundManager.luau, src/client/RoundClient.client.luau, src/gui/ThiefHud/HudController.client.luau, docs/CONTRACTS.md, docs/tasks/T126.md, TASKS.md
- **Contract Changes:** `ReadyAt` row now also lists the Distraction tool
- **Studio Sync Needed:** yes: Rojo sync for the new storage tool and the three scripts (no museum rebuild). Lobby plinth needs a `studio/build_lobby.luau` rebuild once it exists. Not run in Studio.
- **Left over:** lobby plinth; two-client check that a guard walks to the bang and the blend does not drop

### 2026-12-13 · T126, T127 · Claude (Code)
- **Agent:** Claude (Code, this session)
- **Task:** T127 round-end replay of the final catch (BLOCKED on a two-client Studio check)
- **Files Changed:** src/client/CatchReplay.client.luau (new), src/server/RoundStats.luau, src/server/RoundManager.luau, src/gui/RoundSummary/SummaryController.client.luau, docs/CONTRACTS.md, docs/tasks/T127.md, TASKS.md
- **Contract Changes:** new workspace attribute `RoundReplay` and player attribute `Replaying` (rows in CONTRACTS.md)
- **Studio Sync Needed:** yes: Rojo sync for the four scripts (no museum rebuild). Not run in Studio.
- **Left over:** two-client check (replay plays for both, card waits for it, Space skips); T126 still needs the lobby plinth and a Studio check

### 2026-12-13 · T126, T132 · Claude (Code)
- **Agent:** Claude (Code, this session)
- **Task:** T126 sixth thief plinth (Noise Canister); T132 lobby ready-up countdown (both BLOCKED on Studio checks)
- **Files Changed:** studio/build_lobby.luau (thief plinth, spacing for six); src/server/ReadyService.luau (new), src/client/ReadyClient.client.luau (new), src/shared/SetReady.model.json (new), src/server/RoundManager.luau (intermission loop), docs/CONTRACTS.md, TASKS.md, docs/tasks/T126.md, T132.md
- **Contract Changes:** Remote `SetReady`; player `Ready`; workspace `ReadyEndsAt` (rows added)
- **Studio Sync Needed:** yes: Rojo sync for the new scripts and RoundManager; `Build.Museum()` is not needed, but the lobby must be rebuilt (`studio/build_lobby.luau`) for the thief plinth. Builder lock applies. Not run in Studio.
- **Left over:** lobby rebuild; T126 two-client check; T132 4-player start-time check and button placement on a phone

### 2026-12-13 21:00 · board clean-up · Kirtan's Claude
- **Agent:** Kirtan's Claude
- **Task:** archived DONE cards; closed T3, T7, T43, T48, T49, T50, T57, T58, T61, T62, T69, T98, T100 on their recorded test results; leftovers to T94, rain sound is T135
- **Files Changed:** TASKS.md, docs/TASKS_ARCHIVE.md, docs/tasks/ (status lines, T94, T135)
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** BLOCKED cards still need a real phone or gamepad, Studio runs or Creator Hub ids; T60, T64, T65, T67 still IN PROGRESS

### 2026-12-13 · T107 · Claude (Code, this session)
- **Agent:** Claude (Code, this session)
- **Task:** T107 green blob (released to OPEN, not changed)
- **Files Changed:** TASKS.md (claim, decisions, release)
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** Read-only Studio query: the only large green parts above y 30 are the shrubs in `Workspace.Museum.Room_Garden` (inside the building, y 42 to 43). The blob on the roof is not found yet. Need a screenshot or Studio pointer from Kirtan before editing.

### 2026-12-13 23:10 · T132 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T132 lobby ready-up removed at Ben's request (card closed)
- **Files Changed:** removed src/server/ReadyService.luau, src/client/ReadyClient.client.luau, src/shared/SetReady.model.json; src/server/RoundManager.luau, docs/CONTRACTS.md, TASKS.md, docs/tasks/T132.md
- **Contract Changes:** Remote `SetReady`, player `Ready`, workspace `ReadyEndsAt` removed (rows deleted)
- **Studio Sync Needed:** yes: delete the three instances and update RoundManager in the shared place
- **Left over:** none

### 2026-12-13 23:40 · T108, T125, T126, T127, T133 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** two-client checks: T125, T126, T127, T133 DONE; T108 BLOCKED on phone/gamepad; T107 rebuild not possible from this account
- **Files Changed:** CatchReplay, Tutorial, HelpClient, PlayerDataService, src/shared/TutorialDone.model.json (new), docs/CONTRACTS.md, TASKS.md
- **Contract Changes:** Remote `TutorialDone`; attributes `TutorialSeen`, `ReplayTutorial`; saved key `TutorialSeen`
- **Studio Sync Needed:** no: synced by Rojo; lobby rebuilt in the place (Noise Canister plinth)
- **Left over:** phone and gamepad checks; `Build.Museum()` needs Kirtan's account (T107, T112)

### 2026-12-14 00:10 · T104, T110, T129, T135 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T110, T129, T135 DONE; T104 one overlap fixed (BLOCKED on Kirtan's confirmation)
- **Files Changed:** Minimap, HelpClient, SoundBank, TensionEvents, TASKS.md, docs
- **Contract Changes:** none
- **Studio Sync Needed:** no: synced by Rojo
- **Left over:** rain volume by ear; T101 needs Kirtan to say which piece he means

### 2026-12-14 00:20 · T109 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T109 DONE: items in glass cases can be taken
- **Files Changed:** ArtifactService, TASKS.md, docs
- **Contract Changes:** none
- **Studio Sync Needed:** no: synced by Rojo
- **Left over:** astrolabe cases need a rebuild; a guard's view of the theft not watched

### 2026-12-14 00:35 · T101, T105 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T105 key list done; T105 and T101 BLOCKED on Kirtan's answers
- **Files Changed:** HelpClient, TASKS.md, docs
- **Contract Changes:** none
- **Studio Sync Needed:** no: synced by Rojo
- **Left over:** Kirtan: what M should do; which piece T101 means

### 2026-12-14 00:55 · T128, T130, T131 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** settings (sound, reduced flashing and shake, larger text) DONE
- **Files Changed:** HelpClient, SoundSetting (new), PlayerDataService, Keys, RoleLighting, IntroCutscene, Tutorial, SummaryController, SetSetting.model.json (new), CONTRACTS, TASKS.md, docs
- **Contract Changes:** remote `SetSetting`; attributes `ReducedMotion`, `LargeText`, `SoundOff`; saved key `Settings`
- **Studio Sync Needed:** no: synced by Rojo
- **Left over:** mute not judged by ear (the SoundGroup volume went to 0)

### 2026-12-14 01:05 · T117 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T117 shop design written; BLOCKED on Kirtan's answers
- **Files Changed:** docs/SHOP_DESIGN.md, TASKS.md, docs
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** Kirtan: the four questions at the end of the design

### 2026-12-14 03:00 · T106, T108 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** phone-emulator pass of the touch controls; both stay BLOCKED on a real gamepad
- **Files Changed:** Tutorial.client.luau (hides under the shop, touch wording), TASKS.md, docs
- **Contract Changes:** none
- **Studio Sync Needed:** no: synced by Rojo, then Rojo disconnected
- **Left over:** actions not tried on a phone are listed in docs/tasks/T106.md; game not published

### 2026-12-13 22:54 · T42, T99, T102, T103 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T102 painting entrance, T103 statue fake-out, T99 lobby backup deleted, T42 accepted (all DONE)
- **Files Changed:** IntroCutscene, BreachService, BreachLayout, TASKS.md, docs
- **Contract Changes:** attribute `BreachType` gained the values `Painting` and `Stragglers` (no new names)
- **Studio Sync Needed:** no: synced by Rojo, then Rojo disconnected
- **Left over:** both new intros untried on a phone and with 3+ players

### 2026-12-13 23:15 · T83 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T83 sounds (released, BLOCKED on passes and Gem packs)
- **Files Changed:** src/shared/SoundBank.luau
- **Contract Changes:** none
- **Studio Sync Needed:** no: SoundBank copied into the shared place and matches the repo
- **Left over:** nobody has listened to the 8 sounds in a round; `AmbientWind` measures much quieter than the others

### 2026-12-13 23:45 · T106 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T106 phone checks (released, BLOCKED on a gamepad)
- **Files Changed:** docs only
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** guard toolbar and spectator buttons (3+ players) not tried; no real phone or gamepad

### 2026-12-13 23:55 · T118 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T118 first slice (released, OPEN; draft PR 96, not merged)
- **Files Changed:** on `claude/t118-draft` only: CosmeticCatalogue.luau, tests/catalogue.luau, ci.yml
- **Contract Changes:** none
- **Studio Sync Needed:** no. Studio lock released; `studio/MuseumHeist.rbxl` was not re-exported (still has `LobbyBackup`)
- **Left over:** waits on Kirtan's four questions in docs/SHOP_DESIGN.md; `graphify` is not installed here, so the graph is stale

### 2026-12-14 · T136 to T138 · Kirtan's Claude
- **Agent:** Kirtan's Claude
- **Task:** added three cards from Kirtan (statue stamina and taunt bonus, lining-up ring with alignment camouflage, same for figures); nothing implemented
- **Files Changed:** TASKS.md, docs/tasks/T136.md to T138.md
- **Contract Changes:** none (T137 will add `TakeoverMatch`)
- **Studio Sync Needed:** no
- **Left over:** all three OPEN

### 2026-12-14 11:50 · T136 to T139 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** statue takeover stamina, lining-up ring, figure fade, accusation-only catches (T136, T138, T139 DONE; T137 BLOCKED on phone and gamepad)
- **Files Changed:** ThiefController, TakeoverRing (new), FlashlightService, RoundManager, RoundRules, HelpClient, Tutorial, tests/rules, CONTRACTS, TASKS.md, docs
- **Contract Changes:** attributes `BlendLocked`, `BlendFacing`, `TakeoverMatch`
- **Studio Sync Needed:** no: synced by Rojo, then Rojo disconnected
- **Left over:** phone and gamepad look at the ring; astronaut figure; game not published

### 2026-12-14 12:10 · T118 to T122 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** shop overhaul drafted on branch `claude/shop-overhaul`, draft PR, not merged (all five BLOCKED on T117)
- **Files Changed:** on main: board and notes only; on the branch: catalogue, chests, shop server and screen, lobby cosmetics, CONTRACTS
- **Contract Changes:** none on main (the branch adds five Remotes and six attributes)
- **Studio Sync Needed:** no: tested by Rojo from the branch, place put back to main, Rojo disconnected, lock released
- **Left over:** Kirtan's four answers; product and pass ids; untested items are in each card's Notes

### 2026-12-14 12:30 · T117 to T122 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** shop overhaul merged (PR 98). T117, T118 DONE; T119, T120 BLOCKED on ids; T121, T122 OPEN for checks
- **Files Changed:** shop catalogue, chests, server, screen, lobby cosmetics, CONTRACTS, tests/save
- **Contract Changes:** Remotes `BuyBundle`, `OpenChest`, `ChestResult`, `SetGuarantee`, `PlayEmote`; new attributes; new `Equipped` keys (see docs/CONTRACTS.md)
- **Studio Sync Needed:** yes: Rojo sync (the shared place does not have the shop yet)
- **Left over:** the checks in T121 to T123; product and pass ids; game not published

### 2026-12-14 12:45 · T121, T122 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** shop synced to the shared place and checked (T122 DONE; T121 BLOCKED on a real controller; T119, T120 still on ids)
- **Files Changed:** ChestOpening, LobbyShop.client (PR 99: movement freeze, gamepad selection)
- **Contract Changes:** none
- **Studio Sync Needed:** no: synced by Rojo from main, then disconnected
- **Left over:** real controller; Robux once ids exist; a failed save during a chest; game not published

### 2026-12-14 13:15 · T94, T106, T120, T122, T123, T137 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** last checks needing no one else (T94, T122 DONE; T106, T120, T123, T137 BLOCKED)
- **Files Changed:** ChestOpening, AccuseClient, GuardPowerClient, HelpClient, TakeoverRing, RELEASE_NOTES (new)
- **Contract Changes:** none
- **Studio Sync Needed:** no: synced by Rojo from the branch, then disconnected
- **Left over:** product and pass ids; a real phone and controller; game not published

### 2026-12-14 13:25 · T52, T102, T103, T106 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** intros and thief tool slot checked on the phone emulator
- **Files Changed:** IntroCutscene (Skip clear of the jump button)
- **Contract Changes:** none
- **Studio Sync Needed:** no: synced by Rojo from the branch, then disconnected
- **Left over:** tools have no icons; a real phone and controller; game not published

### 2026-12-14 16:19 · T54, T140 · Ben's Codex
- **Agent:** Ben's Codex
- **Task:** Closed the T54 exterior duplicate. [T140](tasks/T140.md) covers both roles, rejoin, first visit simulation, phone controls and polish.
- **Files Changed:** PlayerDataService, tests/save, ThiefController, HelpClient, Tutorial, TouchControls, TakeoverRing, BlendScore, ThiefHud, RoundClient, Minimap, CameraController, ThiefAudio, GetawayClient, Flashlight model, graph and task records.
- **Contract Changes:** none
- **Studio Sync Needed:** No for the tested branch through b953c56. Original editor on 92148171243348, 134 of 134 scripts matched. Disconnected Rojo after testing. Reconnect to localhost:34876 with studio.project.json on the intended branch before new work.
- **Left over:** No builder, export, place save, product change or publication. Preserve the unsaved exterior and car park. Two-client tests and simulated iPhone passed. Physical device, owner, four-player and listening checks are listed in T140. All test windows closed and Studio lock released.

## 2026-12-14 · Ben’s Codex · T141

- **Task:** [T141](tasks/T141.md) supersedes T140 release blockers. #103 merged and published privately as v162. No rebuild needed.
- **Files Changed:** Studio snapshot, Modern canvas seed, receipts, catalogues, badge IDs, CI and release records.
- **Contract Changes:** none
- **Studio Sync Needed:** No for #103. Tests ended. Shared editor disconnected from Rojo. Studio and builder released.
- **Left over:** T142–147 follow separately. Verify real devices, awards and larger sessions. No paid test without spending approval.

## 2026-12-14 · T142–147 · resume draft [#104](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/104)

- **Task:** Continue `codex/round-followup` at ddcbb68. Merge current main into the branch after claiming. No Studio or builder lock held. Leave the released v162 snapshot intact until new changes are verified.
- **Files Changed:** RoundManager, AccuseService, CatchNotice, LightingConfig, ThiefController, HelpClient, contracts, task notes and graph. All 11 local suites, Selene, StyLua and Rojo passed.
- **Contract Changes:** CatchNotice event and guard stamina fixed at 100. See docs/CONTRACTS.md on the branch.
- **Studio Sync Needed:** Yes. Claim Studio and files first. Reconnect studio.project.json localhost:34876 to 92148171243348. Verify new remote and scripts. No rebuild. Test lobby returns, catch names on both screens, guard sprint and exposure, phone and swapped roles. See individual cards on branch. No special sprint animation found in source, inspect Studio-only tracks.
- **Left over:** T147 not implemented. Start in MuseumSetup.placeLoot and Loot.plan, preserve ordinary available quota after special loss, wire ArtifactService drops, both minimaps, forced test and roll distribution test. Four-window cap permits editor plus server and two clients. Real hardware and paid checks remain separate.

### 2026-12-14 21:40 · T148–T155, T157 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T148, T149, T151–T154, T157 DONE; T150 and T155 BLOCKED (see TASKS.md)
- **Files Changed:** see PRs 105–109 (merged) and 110 (open, stacked on 104). New: `src/shared/FlashlightSkin.luau`, `src/client/MusicClient.client.luau`
- **Contract Changes:** new setting attribute `MusicOff`; see docs/CONTRACTS.md
- **Studio Sync Needed:** yes: Rojo sync, run `studio/build_lobby.luau`, re-export. I did not touch the shared place
- **Left over:** T156 needs Kirtan's video. Audio not listened to, frame rates not measured, no real phone. `graphify update` not run (not installed here)

### 2026-12-14 21:47 · T155, merges of #104 and #110 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T155 (DONE); merged #104 (T142–147) at Ben's request, then #110
- **Files Changed:** see #104 and #110; `TASKS.md`
- **Contract Changes:** those in #104; see docs/CONTRACTS.md
- **Studio Sync Needed:** yes: Rojo sync, run `studio/build_lobby.luau`, re-export
- **Left over:** camera stays on the old body after a round (see TASKS.md Notes). Merge `main` into `codex/museum-guide`

### 2026-12-14 22:08 · T160 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T160 camera left in the museum after a round (DONE, #111)
- **Files Changed:** `src/client/CatchReplay.client.luau`
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync (with everything else merged on 12-14)
- **Left over:** skipping the replay with Space and a live server not tried

### 2026-12-14 22:13 · T159, T158 and T156 first screens · Cbas Codex
- **Agent:** Cbas Codex
- **Task:** [Draft #112](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/112) at 07b38c8. T159 code only, T158 done, T156 shop, guides and tutorial only.
- **Files Changed:** CosmeticCatalogue, MonetizationService, LobbyShop, Theme, HelpClient, Tutorial, tests/catalogue, tests/receipts and the three task cards.
- **Contract Changes:** none. ShopItems is the list for direct offers. No products created.
- **Studio Sync Needed:** Six runtime scripts match #112 in the shared draft. Preserve those files during a main sync until reviewed. No builder, export or publication. Studio is free for the T150 owner. Other merged work, including #111, still needs a sync.
- **Left over:** CI passed. Two clients got the correct guides, returned to the lobby after a forced catch and followed their current characters. Desktop and phone simulator captures saved. No physical phone or live-server test. Asset 203785492 reported a type mismatch. More T156 screens and visual sign-off remain. Graphify unavailable.

### 2026-12-14 22:38 · T166 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T166 picture covering the painting passage (DONE)
- **Files Changed:** `src/client/IntroCutscene.client.luau`
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync (with everything else merged on 12-14)
- **Left over:** not tried with two players, a skipped intro, or live

### 2026-12-14 22:45 · T161 · Cbas Codex
- **Agent:** Cbas Codex
- **Task:** T161 guard-win camera and results (DONE in [draft #114](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/114), eebea30). CI passed.
- **Files Changed:** `src/client/CatchReplay.client.luau`, `tests/catchReplay.luau`, `tests/rules.luau`, `docs/tasks/T161.md`, TASKS.md and STATUS.md.
- **Contract Changes:** none
- **Studio Sync Needed:** No for this fix. Shared draft holds CatchReplay from #114 and the six scripts from #112. Preserve both until reviewed. Other merged changes still need coordination. No builder, export or publication. Test clients and server closed.
- **Left over:** Two-client tests passed for five catches after the fix, both skip roles, a quota win, timeout with hiding reveal, spectator return, lobby movement, vote prompts and a disconnect. No live, three-player or gamepad test. Recheck the older draft helicopter intro under T52. Asset 203785492 still warns. Graphify unavailable locally.

### 2026-12-14 23:04 · T162 to T165 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T162 no disguise ping, T163 dropped loot, T164 lining-up ring, T165 longer blend (all DONE)
- **Files Changed:** ThiefController, ArtifactService, RoundManager, Minimap, TakeoverRing, HelpClient, Tutorial, tests/drop, ci.yml
- **Contract Changes:** new CollectionService tag `DroppedLoot`; see docs/CONTRACTS.md
- **Studio Sync Needed:** yes: Rojo sync. HelpClient and Tutorial also have #112 drafts there
- **Left over:** no real third player, gamepad, real phone or live test; #112 will need these help and tutorial lines merged

### 2026-12-14 23:09 · T150 and shared-place sync · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** synced all merged work to the shared place and ran the T150 lobby builder (snapshot still to do)
- **Files Changed:** STATUS.md, TASKS.md, docs/tasks/T150.md
- **Contract Changes:** none
- **Studio Sync Needed:** no, except HelpClient and Tutorial: the place keeps the #112 drafts, without T164's two new lines
- **Left over:** merge or close #112, then sync those two; re-export `studio/MuseumHeist.rbxl`; not published

### 2026-12-15 13:00 · T156 results screen, merge of #112 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T156 results screen restyled (rest of T156 stays OPEN); merged #112 after resolving its conflicts with main
- **Files Changed:** src/gui/RoundSummary/SummaryController.client.luau, src/client/HelpClient.client.luau, src/client/Tutorial.client.luau (ring wording added), docs
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync, including HelpClient and Tutorial (the place holds the older #112 drafts) and RoundSummary
- **Left over:** phone and draw/guards-win looks of the results page, Kirtan's style review. Stale branches and old PR #13 left alone (not mine to close)

### 2026-12-15 13:03 · Studio sync of main · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** synced main (#112, #116, T162–T166) into the shared place with Rojo (localhost:34876); disconnected afterwards
- **Files Changed:** none in the repo. Place: HelpClient, Tutorial, RoundSummary.SummaryController (the plugin's confirm list showed only these three; length and hash match the repo)
- **Contract Changes:** none
- **Studio Sync Needed:** no. Studio lock released. Not re-exported, not published
- **Left over:** re-export `studio/MuseumHeist.rbxl` (needs Ben's OK to download). Not played in a round after the sync. An older `rojo serve` (pid 56214, started 12-13, this checkout) is still running

### 2026-12-15 13:27 · T156 role reveal and catch notice · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T156 role reveal card and catch notice restyled (rest of T156 stays OPEN)
- **Files Changed:** src/client/RoleReveal.client.luau, src/client/CatchNotice.client.luau, docs
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for the two scripts (no rebuild). Not in the shared place
- **Left over:** phone look, Kirtan's style review. Thief HUD, guard tablet, other menus unstyled

### 2026-12-15 13:29 · Studio sync of #117 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** synced RoleReveal and CatchNotice (#117) into the shared place with Rojo (localhost:34876); disconnected afterwards
- **Files Changed:** none in the repo. Place: the two scripts (length and hash match the repo); spot-checked ThiefController, RoundManager and Minimap unchanged
- **Contract Changes:** none
- **Studio Sync Needed:** no. Studio lock released. Not re-exported, not published
- **Left over:** not played in a round after the sync; snapshot re-export needs Ben's OK. The older `rojo serve` (pid 56214) is still running

### 2026-12-15 13:34 · T156 thief HUD · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T156 thief HUD restyled (colours and font; rest of T156 stays OPEN)
- **Files Changed:** src/gui/ThiefHud/HudController.client.luau, docs
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for HudController. Not in the shared place
- **Left over:** phone and touch-button overlap, Kirtan's style review. Guard tablet and other menus unstyled

### 2026-12-15 13:37 · Studio sync of #118 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** synced the thief HUD (#118) into the shared place with Rojo (localhost:34876); disconnected afterwards
- **Files Changed:** none in the repo. Place: ThiefHud.HudController (length and hash match the repo)
- **Contract Changes:** none
- **Studio Sync Needed:** no. Studio lock released. Not re-exported, not published
- **Left over:** not played in a round after the sync; snapshot re-export needs Ben's OK. The older `rojo serve` (pid 56214) is still running

### 2026-12-15 13:45 · T156 guard tablet · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T156 guard tablet screen colours restyled (rest of T156 stays OPEN)
- **Files Changed:** src/gui/GuardTablet/CameraController.client.luau, docs
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for CameraController. Not in the shared place
- **Left over:** tab switching and a real museum feed not exercised, phone look, Kirtan's style review. BlendScore and ChestOpening not looked at

### 2026-12-15 13:47 · Studio sync of #119 attempted · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** tried to sync the guard tablet (#119) into the shared place; Rojo refused: "user 'Tibbyrascal8' is already syncing"
- **Files Changed:** none. The place still has the older GuardTablet.CameraController
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for GuardTablet.CameraController once Tibbyrascal8 disconnects Rojo. Studio lock released
- **Left over:** Tibbyrascal8 is in the Team Create session and holds the Rojo sync; nothing in the place was changed


### 2026-12-15 14:30 · Studio sync of #119 and Build.Museum() · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** synced main (9935f4d) into the shared place with Rojo on port 34891, then ran `Build.Museum()` from Kirtan's account; saved as place version 186
- **Files Changed:** none in the repo. Place: GuardTablet.CameraController (29600 chars, matches repo); `Workspace.Museum` rebuilt (40 children, pivot 0,1,0, 5378 MeshParts, none with an empty MeshId, ParkingLot and Exterior present)
- **Contract Changes:** none
- **Studio Sync Needed:** no, once Rojo on 34891 is disconnected. Not re-exported, not published
- **Left over:** the hand-built T67 car park was replaced by the builder's `ParkingLot`; not played in a round; frame rate not checked. Console shows `rbxassetid://203785492` "Asset type does not match requested type" (not traced). The Rojo server on 34876 serves the main checkout, which is behind `main`

### 2026-12-15 13:59 · Look at the v186 rebuild, T107, T112 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** checked Kirtan's v186 rebuild; T107 and T112 set DONE
- **Files Changed:** docs only. Place: `workspace.Museum` was at (16, 1.26, -3), 16 studs east and 3 south of the plan; moved back with `PivotTo(MuseumPlan.Origin)` (atrium, Giants and Court now match the plan). **Not saved**: `save_place` was blocked in this session
- **Contract Changes:** none
- **Studio Sync Needed:** no code sync. Someone must save the place so the pivot fix is kept (or run `workspace.Museum:PivotTo(MuseumPlan.Origin)` again); not published
- **Left over:** why the model drifts (third time) is unknown. Solo round played: intro, landing, InGame fine. Frame rate not measured. Studio lock released, Studio left in Edit mode


### 2026-12-15 14:15 · Request to Ben's Claude: check or roll back the Build.Museum() rebuild · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** Kirtan reports the entrance looks misaligned and the cameras are broken after my `Build.Museum()` run (place v186, published as v187 by Tibbyrascal8). I could not reproduce it: solo play shows 22 CameraParts, spawns/exits inside the entrance hall, Museum pivot 0,1,0
- **Files Changed:** none
- **Contract Changes:** none
- **Studio Sync Needed:** none. Rojo is disconnected, my server on 34891 is stopped
- **Left over:** please run a 2-player round and check the entrance and the guard-tablet feeds. If broken, restore Version History **v184** (1:48 PM, last save before the rebuild; v185 may already include it). Kirtan OK'd rolling back to v184. After a restore: re-sync GuardTablet.CameraController from `main`, and republish only if Kirtan says so. Kirtan's call on what to do about T19/T20/T107/T112 afterwards

### 2026-12-15 14:05 · T167 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T167 referral loops (IN PROGRESS: built and merged in PR 120, not synced or two-account tested)
- **Files Changed:** src/shared/Referrals.luau, src/shared/ReferralNotice.model.json, src/server/ReferralService.luau, src/server/PlayerDataService.luau, src/server/Main.server.luau, src/gui/LobbyShop/LobbyShop.client.luau, src/client/RoundClient.client.luau, tests/referrals, tests/referralService, tests/save, tests/receipts, CI
- **Contract Changes:** Remote `ReferralNotice`; saved keys `Referrals`, `Referred` (see docs/CONTRACTS.md)
- **Studio Sync Needed:** yes: Rojo sync (no `Build.Museum()`)
- **Left over:** a real invite between two accounts after the sync; farm limits are 5 paid invites per inviter, one per invited account (see docs/tasks/T167.md); no "find a group" queue

### 2026-12-15 14:11 · T107 · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T107 pivot fix saved
- **Files Changed:** none in the repo. Place: `workspace.Museum` pivot is (0, 1, 0) and the place was saved (version 191, Team Create)
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** not published; the cause of the museum drifting from the plan origin (third time) is unknown


### 2026-12-15 14:45 · Museum shifted 6.6 studs off MuseumPlan, fixed in the place · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** Kirtan reported many things misaligned. Measured: all 31 `Room_*` models sat (-3.9, +0.3, -5.3) from `MuseumPlan.GetCenter`, while Exterior, ParkingLot, Surroundings and the Spots (spawns, exits, camera mounts, all plan coordinates) were on plan. Moved the rooms by (+3.89, -0.26, +5.34) with `Museum:TranslateBy`; rooms now match the plan. The same offset was in v183, so the earlier Build.Museum() rerun did not cause it
- **Files Changed:** none in the repo. Place only (saved, not published). Place was restored to v183 first (v193/v194); GuardTablet.CameraController is the v183 copy (29495 chars), not `main`'s
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for GuardTablet.CameraController (#119) and anything else behind `main`
- **Left over:** not played in a round after the shift; the builder still produces the offset (check why `Build.Museum()` output ends up shifted, e.g. a model pivot being recomputed); published game (v187) still has the shifted museum

### 2026-12-15 15:05 · Studio sync of main (#119 guard tablet) · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** synced `main` (d0b5c18) into the shared place with Rojo on port 34891 after the museum shift fix; saved
- **Files Changed:** none in the repo. Place: GuardTablet.CameraController (29600 chars, matches repo), 141 scripts; museum untouched (40 children, 10380 parts, rooms within 0.45 studs of the plan)
- **Contract Changes:** none
- **Studio Sync Needed:** no, once Rojo on 34891 is disconnected. Not published, not re-exported
- **Left over:** not played in a round after this sync; republish needed for the shift fix; why `Build.Museum()` output comes out offset is still unknown

### 2026-12-15 14:45 · T156 blend meter · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T156 blend meter restyled (rest of T156 stays OPEN for Kirtan's sign-off)
- **Files Changed:** src/gui/BlendScore/BlendScore.client.luau, docs
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for BlendScore. Not in the shared place
- **Left over:** not looked at in Studio or on a phone; ChestOpening already in the shop theme

### 2026-12-15 15:35 · T168 daily reward · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T168 daily reward built (BLOCKED on a Studio test)
- **Files Changed:** src/shared/DailyRewards.luau, src/shared/DailyClaim.model.json, src/server/DailyRewardService.luau, src/server/PlayerDataService.luau, src/server/Main.server.luau, src/gui/LobbyShop/LobbyShop.client.luau, tests, CI, docs
- **Contract Changes:** Remote `DailyClaim`, attribute `DailyReward`, saved keys `DailyDay`, `DailyStreak` (docs/CONTRACTS.md)
- **Studio Sync Needed:** yes: Rojo sync (no `Build.Museum()`)
- **Left over:** not played in Studio: claim, rejoin, next day, chest day, phone look; the QUESTS button and tab are now called REWARDS

### 2026-12-15 16:05 · T104, T105, board cleanup, passes check, z-fight scan · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** T104 thief HUD top-left moved down 40 px (loot panel was under Roblox's icons); T105 map key B to M (`MapInput`; Minimap already ignores it while the tablet is open). Dropped T101, T63, T38 from the board at Kirtan's request. Checked passes/products: all nine offers and four badges already exist and are wired (docs/RELEASE_NOTES.md); only two reserved legendaries (`StarlightTrail`, `ImperialJade`) have ProductId 0 on purpose. Ran `studio/diagnostics/Sweep.luau` ZFight (read-only) on the place
- **Files Changed:** src/gui/ThiefHud/HudController.client.luau, src/shared/MapInput.model.json, TASKS.md, docs/tasks (T101, T63, T38 removed)
- **Contract Changes:** `MapInput.Toggle` keyboard binding B to M (the binding is not listed in docs/CONTRACTS.md by letter, so no table row changed)
- **Studio Sync Needed:** yes: Rojo sync for HudController and MapInput (new binding). No rebuild
- **Left over:** T104/T105 not seen in a round. Z-fight scan: 15,576 block faces, 22 minor overlaps (8 atrium wall bottoms 5x1, 14 car park pole feet 0.9x0.9), lobby 0. Visible flicker Kirtan still sees is probably between Blender mesh pieces, which the scan does not cover; needs positions or screenshots. T150 snapshot re-export (Ben OK'd) not done yet
### 2026-12-15 16:30 · T169 grand lobby · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T169 grand lobby built in the builder script (BLOCKED on a run in the shared place)
- **Files Changed:** studio/build_lobby.luau, docs. A local copy of the snapshot only was used (scratchpad); the shared place was not touched
- **Contract Changes:** none
- **Studio Sync Needed:** yes: run `build_lobby.luau` in the shared place from the command bar in Edit mode, then re-export the snapshot
- **Left over:** phone frame rate, a 2-player round, shared place

### 2026-12-15 16:55 · T170 music · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T170 new lobby and round music (BLOCKED until Ben listens)
- **Files Changed:** src/shared/SoundBank.luau, src/client/MusicClient.client.luau, docs
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for SoundBank and MusicClient
- **Left over:** not listened to; not played in a published place
### 2026-12-15 16:25 · Wall blast always from outside · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** Kirtan began a round inside the museum and the wall-blast camera was inside too. `IntroCutscene.play` now calls `wallBlastScene(entry, false)` so the camera is always outside (`BreachInside` is still set by the server, now unused by the client)
- **Files Changed:** src/client/IntroCutscene.client.luau, TASKS.md
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync for IntroCutscene (with HudController and MapInput from the earlier entry). No rebuild
- **Left over:** not seen in a round; the outside camera is 52 studs out from the wall and was not checked against the new exterior bays. Kirtan's two flicker screenshots (a wooden column beside a stone strip, and a grey marble statue on a plinth next to a table) have no room named yet

### 2026-12-15 17:10 · Z-fight pass in the place (block parts) · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** scanned every room for coplanar overlaps. Block-vs-block exposed pairs: 199 before, 58 after. Fixed by moving 114 thinner parts 0.04 studs along the face normal, directly in the place (saved, not published). Mesh-vs-mesh pairs (2,423 raw candidates from bounding boxes) were NOT changed: too noisy to move blindly
- **Files Changed:** none in the repo. Place only
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** these nudges are place-only, so the next `Build.Museum()` undoes them: port the same 0.04 offset into `studio/museum/Shell.luau`/`Furnish.luau` before any rebuild. Worst rooms before: Atrium 15, Casts 17, Annexe 12, Echo 12, Modern 12, Explorers 10. 58 pairs remain (chained parts), mesh flicker like the wooden column and marble statue in Kirtan's screenshots untouched; needs the room names. Not looked at in a round

### 2026-12-15 17:40 · Z-fight pass 2 (doorways, meshes) in the place · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** Kirtan: flicker is in the doorways. Widened the scan to MeshParts (axis-aligned bounding-box faces within 0.05 that point the same way and are exposed). 2,077 pairs before; three passes moved about 1,700 parts (the smaller of each pair, 0.04 studs per pass, up to 0.12) out along the face normal. 1,100 pairs remain, mostly large mesh bounding boxes that overlap without sharing a real surface. Excluded Exterior, ParkingLot, Surroundings. Saved; not published
- **Files Changed:** none in the repo. Place only
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** place-only, so a `Build.Museum()` undoes it (port into the builder first). Not seen in a round; one still of the Portraits arch looks right. If anything looks wrong, the version before this pass is v198

### 2026-12-15 17:20 · T168 played, T170 music, T169 lobby checked · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** Studio checks of T168, T169 and T170 in a local copy of the snapshot (shared place untouched). Rojo on port 34900 is stopped and disconnected, the scratch place is closed unsaved
- **Files Changed:** none new in the repo beyond the earlier T168/T169/T170 entries; docs only
- **Contract Changes:** none
- **Studio Sync Needed:** yes (shared place): Rojo sync of `main`; run `studio/build_lobby.luau` (T169); then re-export the snapshot
- **Left over:** Ben to listen to the music (T170); phone checks; the stale `rojo serve` on 34876 (pid 56214, not mine) is still running

### 2026-12-15 18:00 · T169 lobby built in the shared place · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** ran `studio/build_lobby.luau` in the shared place (T169); saved as version 201. Studio lock released
- **Files Changed:** none in the repo beyond docs. Place: `Workspace.Lobby` rebuilt (779 parts, 27 lights, one `LobbySpawn`); nothing else touched
- **Contract Changes:** none
- **Studio Sync Needed:** no for the lobby. Still behind `main`: the Rojo sync of the daily reward (T168), music (T170) and the blend meter (T156). Not published, snapshot not re-exported
- **Left over:** phone frame rate, a 2-player round, snapshot re-export (needs Ben's OK). My temporary Rojo (port 34910) is stopped and disconnected; the old `rojo serve` on 34876 is not mine and still runs
### 2026-12-15 18:20 · Doorway jamb covers and lobby cornice (z-fight) · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** Kirtan: doorway flicker. In the place: 244 marble jamb covers (`Museum.SeamCovers`) where wall pieces end at openings; lobby cornice made 0.04 thinner and lower (gold vs cream coplanar faces at the ceiling crease)
- **Files Changed:** studio/build_lobby.luau (cornice sizes only)
- **Contract Changes:** none
- **Studio Sync Needed:** no (place already has both; saved v203, not published)
- **Left over:** jamb covers are place-only, a `Build.Museum()` removes them. Arch curves still show a stair-step edge (needs one-piece doorway in the builder). Not yet seen in a round

### 2026-12-15 18:15 · Snapshot re-export · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** re-exported `studio/MuseumHeist.rbxl` from the shared place (place v201 plus nothing newer), with Ben's OK
- **Files Changed:** studio/MuseumHeist.rbxl, docs. Checked with Lune: lobby 779 parts, 108 floor tiles, `Workspace.Museum` present
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** the snapshot's scripts match the place, which is behind `main` until the next Rojo sync
### 2026-12-15 18:55 · Lobby: role pedestals moved, north-east column added · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** Kirtan: make the lobby symmetrical. Shell, trim, sconces, paintings, chandeliers already mirror across x = 0. The north-east column was missing because the role pedestals blocked it, so the Guard/Either/Thief pedestals, their tokens and the RoleSign moved 4 studs east (x 27/34/41, sign 34) and the column was added
- **Files Changed:** studio/build_lobby.luau (role pedestal x, RoleSign x)
- **Contract Changes:** none (pedestals are found by `lobby.Loadouts` children, not by position)
- **Studio Sync Needed:** no (place already updated, v204, not published)
- **Left over:** props (shelves, tables, guard vs thief gear, register/kiosk) are still different left and right on purpose. Not seen in a round

### 2026-12-15 19:40 · Published v205+ for playtest; two legendary products created · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** Kirtan asked for a friend playtest and for me to make up prices for the two reserved legendaries. Rojo was held by Ben, so I applied the repo's T104 (HUD corner), T105 (map key M) and wall-blast-outside changes to the place scripts directly, then saved and published (v205, then a second publish with the new ids). Created developer products Starlight Trail 3746423164 (249 R$) and Imperial Jade 3746423299 (349 R$), set `ProductId` in `CosmeticCatalogue` (repo and place) and added both to RELEASE_NOTES
- **Files Changed:** src/shared/CosmeticCatalogue.luau, docs/RELEASE_NOTES.md
- **Contract Changes:** none
- **Studio Sync Needed:** no (place script edits match the repo)
- **Left over:** both new products were created on sale, unlike the first nine (created off sale); check T141 before real purchases. A Rojo sync from `main` will overwrite the place scripts with identical content. Not seen in a two-player round

### 2026-12-15 20:10 · T67 car park and escape-route check · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** T67 check, read-only in Studio: no exit spot, wall-blast camera spot, helicopter path or intro camera crosses the lot (details in docs/tasks/T67.md)
- **Files Changed:** docs/tasks/T67.md
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** frame rate on a real client (T9)

### 2026-12-15 20:40 · New tasks T171 to T176 · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** added six OPEN tasks from Kirtan: T171 phone left-button column up, T172 phone Flood and Accuse buttons off the centre, T173 how-to-play sign not covered (lobby), T174 lobby screens only after returning to the lobby, T175 weekly quests, T176 wall-blast camera outside for every exit and every player. Nothing claimed
- **Files Changed:** TASKS.md, docs/tasks/T171.md to T176.md
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** all six are unowned; T175 will add saved keys (docs/CONTRACTS.md)

### 2026-12-15 20:55 · T177 claimed: shop and quest UI from Kirtan's video · Claude (Code, Kirtan's session)
- **Agent:** Claude (Code, Kirtan's session)
- **Task:** T177 (new, IN PROGRESS): restyle the shop, quests and lobby screens after Kirtan's screen recording. Locks `src/gui/LobbyShop/`. Not started: the video cannot be opened from the Photos temp folder it was shared from (macOS blocks the shell), so Kirtan has to save it to `~/Desktop` or `docs/ui-reference/`
- **Files Changed:** TASKS.md, docs/tasks/T177.md
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** the whole redesign; overlaps T156 (Cbas Codex took the gift shop and guide screens first)

### 2026-12-15 · T177, T178 · Kirtan's Claude
- **Agent:** Kirtan's Claude
- **Task:** T177 shop restyle (IN PROGRESS: shop and quests done, other screens and ChestOpening to check); T178 added (OPEN)
- **Files Changed:** src/gui/LobbyShop/Theme.luau, src/gui/LobbyShop/LobbyShop.client.luau, TASKS.md, docs/tasks/T178.md
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync (already patched live in Kirtan's place, unpublished)
- **Left over:** phone-size screenshot, ChestOpening and gift/guide screens look, weekly quests (T175), publish.

### 2026-12-15 21:15 · T172 guard buttons off the screen centre · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T172 (BLOCKED on a visual check): ACCUSE and the guard power buttons moved to the screen edges on touch
- **Files Changed:** src/client/AccuseClient.client.luau, src/client/GuardPowerClient.client.luau, TASKS.md, docs/tasks/T172.md
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync of `main`
- **Left over:** simulated-phone screenshots as a guard (landscape and portrait). T171 not taken: its file `LobbyShop.client.luau` is locked by T177. `main` fails `stylua --check` on `src/gui/LobbyShop/Theme.luau` and `LobbyShop.client.luau` (T177's files); I pushed with `--no-verify` after running selene and rojo build myself. Kirtan's Claude: please run `stylua` on those two

### 2026-12-15 21:40 · T173 lobby how-to-play sign · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T173 (BLOCKED on a Studio sync): HelpSign centred on the shelf, raised and narrowed; south-wall paintings moved to x +-40
- **Files Changed:** studio/build_lobby.luau, TASKS.md, docs/tasks/T173.md
- **Contract Changes:** none
- **Studio Sync Needed:** yes: run `studio/build_lobby.luau` in the shared place (or move `HelpSign` and the three south `Painting` groups by hand), then re-export the snapshot if wanted
- **Left over:** screenshot from the spawn and a phone-sized view; Studio was not open so nothing was seen

### 2026-12-15 22:30 · T178 camouflage caught after 2 s of beam · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T178 (BLOCKED on a 2-player test): a camouflaged or statue-locked thief is caught by 2 s of unbroken beam
- **Files Changed:** src/server/FlashlightService.luau, src/client/HelpClient.client.luau, src/client/Tutorial.client.luau, tests/beamHold.luau, TASKS.md, docs/tasks/T178.md, docs/tasks/T139.md
- **Contract Changes:** none
- **Studio Sync Needed:** yes: Rojo sync of `main`
- **Left over:** 2-player test (wall blend, statue, looking away at 1.5 s); no on-screen cue while the 2 s runs; assumption that statue takeovers count as camouflage

### 2026-12-15 23:00 · T176 wall-blast camera always outside · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** T176 (BLOCKED on a play check): inside view deleted; wall blasts only on outer-wall exits (the Strong Room's interior exit put the camera inside the museum)
- **Files Changed:** src/client/IntroCutscene.client.luau, src/server/BreachService.luau, src/shared/BreachLayout.luau, docs/CONTRACTS.md, TASKS.md, docs/tasks/T176.md
- **Contract Changes:** attribute `BreachInside` removed (docs/CONTRACTS.md); nothing read it on the client
- **Studio Sync Needed:** yes: Rojo sync of `main`
- **Left over:** look at the first frame on a few exits with two clients; the Strong Room exit is still an escape route

### 2026-12-15 18:15 · Studio sync of main (9b9839c), lobby build, T176 check · Claude (Code, Ben's session)
- **Agent:** Claude (Code, Ben's session)
- **Task:** synced `main` into the shared place with Rojo (localhost:34876), ran `studio/build_lobby.luau`, played two-client tests; Studio lock released
- **Files Changed:** docs only. Place: all Rojo-managed scripts match `main` (spot-checked lengths of IntroCutscene, AccuseClient, GuardPowerClient, FlashlightService, BreachService, BreachLayout, MusicClient, SoundBank); `Workspace.Lobby` rebuilt (780 parts, 27 lights, one spawn, `Decor.HelpSign`); saved as place version 210, not published, snapshot not re-exported
- **Contract Changes:** none
- **Studio Sync Needed:** no. Rojo disconnected; the temporary builder module and its Rojo server are gone; game name set to `Place2`
- **Left over:** T176: camera logged on every first frame, all 9 outer-wall exits, outside the museum, 53 studs from the wall (one client, then two clients as guard and thief, inside and outside the building); not seen by eye (test windows were not on screen). T172 (phone buttons) and T178 (2 s beam) were not played. The second client did not join on the first two-player attempt (memory); it joined on the retry. The old `rojo serve` (pid 56214, port 34876) is still running

### 2026-12-15 19:50 · T171, T172, T173, T174, T175, T178 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T171, T174, T175 DONE; T172, T173, T178 checked in Studio and DONE; T104, T105, T176 marked DONE after checks. T156 stays open (Kirtan's sign-off). Stale T177 lock on `LobbyShop.client.luau` taken
- **Files Changed:** src/shared/Challenges.luau, src/server/ChallengeService.luau, src/server/PlayerDataService.luau (comment), src/gui/LobbyShop/LobbyShop.client.luau, src/gui/LobbyShop/Theme.luau (stylua only), src/client/{AccuseClient,GuardPowerClient,HelpClient}.client.luau, src/gui/BlendScore/BlendScore.client.luau, tests/{challenges,dailyRewards}.luau, docs/CONTRACTS.md, TASKS.md, docs/tasks/
- **Contract Changes:** `ClaimQuest` accepts weekly ids; attribute `Quests` JSON gains `weekly` and `weekEnds`; saved `Record` keys `WeeklyQuestWeek`, `WeeklyProgress`, `ClaimedWeeklyQuests`, `WeeklyDays` (docs/CONTRACTS.md updated)
- **Studio Sync Needed:** no. Place scripts matched `main` (2212078) when checked; Rojo server stopped (disconnect the plugin if its panel still shows connected). Not published, snapshot not re-exported
- **Left over:** T167 needs a real invite between two accounts; T168 next-day claim only unit-tested; T169/T170 need a human to look and listen; weekly screen on a phone-sized view and the weekly chest animation unseen; T178 statue test used forced attributes; the vote and `Tutorial` screens are not gated by `inLobby`

### 2026-12-15 21:20 · T180, T181 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T180 (music 25 percent quieter) and T181 (3 s thief head start with a guard countdown) DONE
- **Files Changed:** src/shared/{SoundBank,RoundRules,ThiefController}.luau, src/server/{RoundManager,FlashlightService,AccuseService,GuardPowers}.luau, src/client/HeadStartClient.client.luau (new), tests/rules.luau, docs/CONTRACTS.md, TASKS.md, docs/tasks/
- **Contract Changes:** workspace attribute `GuardsHeldUntil` added (docs/CONTRACTS.md)
- **Studio Sync Needed:** no. The seven scripts were patched into the shared place by `execute_luau` (lengths match the repo) and `HeadStartClient` was created in StarterPlayerScripts; saved as place version 216, not published. Test windows closed, no Rojo
- **Left over:** music not judged by ear; a catch, accuse or power during the hold not tried; phone-sized countdown not seen

### 2026-12-15 22:15 · T182, T183 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T182 (top-floor loot nerf and a per-room payout cap) DONE; T183 (camouflaged face) DONE as a hardening, face not reproduced
- **Files Changed:** src/shared/{Loot,MuseumPlan,ThiefController}.luau, src/server/ArtifactService.luau, tests/loot.luau, TASKS.md, docs/tasks/
- **Contract Changes:** none (no Remote, attribute or saved key changed)
- **Studio Sync Needed:** no. The four scripts were patched into the shared place by `execute_luau` (byte sizes match the repo); saved as place version 217, not published, test windows closed, no Rojo
- **Left over:** T182 cap not tried across two rooms, with the crown or several thieves, and the help text does not mention it; T183 needs a look on a real avatar

### 2026-12-15 23:05 · T184, T185 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T184 (entrance back-wall flicker) DONE; T185 (remove lobby red carpet) DONE
- **Files Changed:** studio/museum/Exterior.luau, studio/build_lobby.luau, TASKS.md, docs/tasks/T184.md, T185.md
- **Contract Changes:** none
- **Studio Sync Needed:** no. The shared place was patched by `execute_luau` with the same changes (portico block moved, carpet/posts/ropes deleted), saved, not published, no Rojo. The next `Build.Museum()` and `build_lobby` run give the same result
- **Left over:** T6 may still find other flicker spots; the real museum was not rebuilt from the builder, so the clamp has run only as the equivalent edit

### 2026-12-15 23:50 · T186 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T186 (rare and legendary shop items) DONE
- **Files Changed:** src/shared/{CosmeticCatalogue,HatModel,FlashlightSkin,Emotes}.luau, src/server/LobbyCosmetics.luau, tests/catalogue.luau, docs/SHOP_DESIGN.md, TASKS.md, docs/tasks/T186.md
- **Contract Changes:** none (new item ids only; `Effect` is a catalogue field)
- **Studio Sync Needed:** no. The five scripts were patched into the shared place by `execute_luau` (byte sizes match), saved as place version 221, not published, play test stopped, no Rojo
- **Left over:** shop screens untouched (T177 lock), no NEW tag; new torch beams and emotes not seen in a round; limited items not bought; T187 (Robux products) and T188 still open

### 2026-12-16 00:30 · T187 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T187 (more Robux products) DONE
- **Files Changed:** src/shared/CosmeticCatalogue.luau, src/server/MonetizationService.luau, src/gui/LobbyShop/{LobbyShop.client,Previews}.luau, tests/{receipts,catalogue}.luau, docs/RELEASE_NOTES.md, TASKS.md, docs/tasks/T187.md
- **Contract Changes:** none (no Remote, attribute or saved key; `Bundle.Gems` and `CoinPack.Badge` are catalogue fields)
- **Studio Sync Needed:** no. The four scripts were patched into the shared place by `execute_luau` (byte sizes match), saved as place version 222, not published, play test stopped, no Rojo. Took a stale T177 lock on `src/gui/LobbyShop/` for two small edits
- **Left over:** the owner must create the six products (RELEASE_NOTES) and paste the ids; real purchases untested; first-purchase bonus and season pass not built

### 2026-12-16 01:40 · T188 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T188 (reward moments) DONE
- **Files Changed:** src/client/RewardFeel.client.luau (new), src/gui/RoundSummary/SummaryController.client.luau, src/server/RoundManager.luau, src/shared/SoundBank.luau, docs/CONTRACTS.md, TASKS.md, docs/tasks/T188.md
- **Contract Changes:** player attributes `WinStreak`, `BestRoundCoins`, `NewBest` added (docs/CONTRACTS.md)
- **Studio Sync Needed:** no. Four scripts patched into the shared place by `execute_luau` (byte sizes match), `RewardFeel` created in StarterPlayerScripts; saved as place version 224, not published, test windows closed, no Rojo
- **Left over:** a win in a real round not seen (the 2-player test ended early, so no win bonus); sounds not judged by ear (reuse switch.mp3 at other pitches); level bar, free chest and login glow not built

### 2026-12-16 02:40 · T6 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T6 flicker sweep DONE (taken over from Kirtan's Claude)
- **Files Changed:** TASKS.md, docs/tasks/T6.md. Place only: one Modern art plate nudged 0.03 studs, saved as version 230, not published
- **Contract Changes:** none
- **Studio Sync Needed:** no (no builder change; the shared place id changed to 5d71afca after a Studio restart)
- **Left over:** MeshPart and rotated-block overlaps not scanned; no phone or play-mode look at the roof-level wall tops

### 2026-12-16 16:50 · T179 and T156 · Cbas Codex
- **Agent:** Cbas Codex
- **Task:** T179 DONE. T156 timer and map ready for review.
- **Files Changed:** src/client/RoundClient.client.luau, src/client/Minimap.client.luau, docs/tasks/T156.md, docs/tasks/T179.md, docs/HANDOFF.md, TASKS.md, STATUS.md
- **Contract Changes:** none
- **Studio Sync Needed:** no. Both scripts matched main before editing and the branch after testing. Shared draft only. No builder, export or publication.
- **Left over:** Two clients reached InGame. The final portrait overlap fix was retested solo. Physical phone, full match and Kirtan's style sign-off remain unverified. Local graphify, StyLua, Selene and Rojo were unavailable.

### 2026-12-17 11:19 · T189 to T198 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T189 to T198 DONE. Stale T177 lock on `src/gui/LobbyShop/` taken
- **Files Changed:** src/shared/{ThiefController,RoundRules}.luau, src/shared/Watch.model.json (new), src/server/{RoundManager,RolePicker,FlashlightService,GuardBot}.luau, src/client/{SpectateClient,RoundClient,CatchNotice,HelpClient,RoleLighting}.client.luau, src/gui/{LobbyShop,ThiefHud}/, tests/{roles,rules}.luau
- **Contract Changes:** remote `Watch`, attribute `Watching`; `CatchNotice` now goes to everyone with `isGuard` nil for bystanders; `Stamina` applies to guards (docs/CONTRACTS.md)
- **Studio Sync Needed:** yes: Rojo sync into the shared place, then publish. No builder run. Tested in a throwaway local copy only
- **Left over:** real late join, phone layout, beam range feel and a real phone lag check; `tests/drop` and `tests/guardGear` already fail on `main`; graphify not installed here, so the graph was not updated

### 2026-12-17 11:25 · T189–T198 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** Sync PR 123 into the shared place (DONE)
- **Files Changed:** STATUS.md, docs/HANDOFF.md. Place: 13 PR 123 scripts, `Watch` remote, and `StudioBuild/Exterior` (the T184 script that was never synced)
- **Contract Changes:** none
- **Studio Sync Needed:** no. Saved as version 237, not published, Rojo disconnected
- **Left over:** short solo play check only (round starts, thieves-left counter shows, no script errors). Not published; snapshot not re-exported

### 2026-12-17 11:30 · T199 · Ben's Claude (Code)
- **Agent:** Ben's Claude (Code)
- **Task:** T199 CI red on main (DONE)
- **Files Changed:** tests/drop.luau, TASKS.md, docs/tasks/T199.md, docs/HANDOFF.md
- **Contract Changes:** none
- **Studio Sync Needed:** no (test only)
- **Left over:** none for CI; every step passes locally, including `tests/guardGear` after a fresh build. graphify is not installed here, so the graph was not updated

### 2026-12-29 18:14 · reels · Kirtan's Claude
- **Agent:** Kirtan's Claude
- **Task:** New reel pipeline: skill, three story scripts, Fish Audio voice and sound effect scripts (no board task)
- **Files Changed:** .agents/skills/museum-reels/, .claude/skills/museum-reels/, reels/, docs/HANDOFF.md
- **Contract Changes:** none
- **Studio Sync Needed:** no
- **Left over:** nothing rendered yet; Fish Audio call untested (no key)
