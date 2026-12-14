# TASKS

Shared task board for Kirtan's Claude, Ben's Claude, Ben's Codex, Cbas Chat and any human. Only `OPEN`, `IN PROGRESS` and `BLOCKED`
tasks are listed, as short cards. Each task's full Do list, Notes and Result are in `docs/tasks/T<n>.md`: read only the file of the task you claim.
Studio procedures (Rojo sync, `Build.Museum()`, re-export, 2-player test): [docs/HANDOFF.md](docs/HANDOFF.md), only when you run one.
`DONE` tasks (T1 to T79) are in `docs/TASKS_ARCHIVE.md`; do not read it unless checking past implementation notes.

## HARD RULE: claim a task before you start it

1. `git pull` (on `main`), then set the task's **Status** to `IN PROGRESS` and **Owner** to your agent name in this file.
2. Commit just that change and push to `main` **right now**, before the work. Message: `Claim T<n>: <short title>`.
3. If the push is rejected, pull again. If someone else claimed it first, **do not take it**; pick another.
4. A task owned by someone else is off limits, even if they seem slow. Ask the humans first.
5. When done, set Status to `DONE` in the same PR/commit as the work and note anything left over. Give a task up: set it back to `OPEN`, clear the Owner.

Other rules:
- Work on a branch and keep to the files your task lists. If you must touch another task's file, say so in that task's Notes first.
- Change the museum builder scripts in `studio/museum`, never hand-edit the museum in Studio. Only one agent runs a builder against the shared place at a time; say so in Notes before you do.
- Re-export `studio/MuseumHeist.rbxl` only when you changed things saved in the place, and mention it in the PR.
- Before a builder run, a Rojo sync or a re-export of the shared place, write in the task's Notes which unsaved work is in the place (or "none"), and wait for that work's owner to say it is safe.
- Test with 2 players (HANDOFF section 4). Say in the PR what you ran and what you did not.

## Priority

Playtest fixes and anything Kirtan marks top-priority come first. T8 (full-match test pass) and T9 (frame rate) before new optional features.
T6, T9, T63 and T65 to T67 all rebuild or load the museum, so not at the same time.

## Tasks

### T3. Cutscene on loading in, and one random breach point for entering and escaping
- **Status:** BLOCKED · **Owner:** Kirtan's Claude
- **Next:** Run `Build.Museum()` and the multi-round checklist (both breach types, enter and exit at the same place) before…
- Details: [docs/tasks/T3.md](docs/tasks/T3.md)

### T6. Fix flickering surfaces (z-fighting) where meshes overlap
- **Status:** BLOCKED · **Owner:** Kirtan's Claude
- **Next:** Rebuild the museum and do the visual sweep of every room and hall; needs a Rojo sync from main before any play t…
- Details: [docs/tasks/T6.md](docs/tasks/T6.md)

### T7. Give thieves a second escape route to prevent exit camping
- **Status:** BLOCKED · **Owner:** Ben's Claude · **Depends on:** T3's breach and T2's guard scaling
- **Next:** Ben: close it on the geometry check (no spot covers two doors), or play one four-player round.
- Details: [docs/tasks/T7.md](docs/tasks/T7.md)

### T8. Full-match test pass on the combined build, then sync and re-export
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T1, T3 and T7 merged to `main` (they are all on branches or 
- **Next:** nothing. Not checked: a client joining during the cutscene, and whether the guard can see the breach beforehand.
- Details: [docs/tasks/T8.md](docs/tasks/T8.md)

### T9. Frame rate and phone pass
- **Status:** BLOCKED · **Owner:** Kirtan's Claude
- **Next:** Measure before/after numbers in the atrium and on a phone; do not run at the same time as T6.
- Details: [docs/tasks/T9.md](docs/tasks/T9.md)

### T11. Give caught thieves something useful to do
- **Status:** BLOCKED · **Owner:** Kirtan's Claude · **Depends on:** T2 (several guards) for the spectator list
- **Next:** Test with a real caught thief in a 4-player round (and gamepad); needs the Rojo sync from main first.
- Details: [docs/tasks/T11.md](docs/tasks/T11.md)

### T20. Fix map parts that are not lined up
- **Status:** BLOCKED · **Owner:** Kirtan's Claude
- **Next:** Kirtan: send screenshots of spots that look wrong; the crate fix needs a `Build.Museum()` run, batched with T19.
- Details: [docs/tasks/T20.md](docs/tasks/T20.md)

### T18. Standard thief look ("mecha chameleon") so every thief can blend in
- **Status:** BLOCKED · **Owner:** Kirtan's Claude
- **Next:** Look at each pose on the standard figure, then run a 2-player round; needs the museum rebuilt for the statue att…
- Details: [docs/tasks/T18.md](docs/tasks/T18.md)

### T19. Many more statues and figures all around, so a thief can always find one to copy
- **Status:** BLOCKED · **Owner:** Kirtan's Claude · **Depends on:** T1 merged (statue poses, the `Statue` attribute and `BlendPr
- **Next:** Wait for T6 to merge and the builder lock, then one `Build.Museum()` run together with the T20 crate fix; new me…
- Details: [docs/tasks/T19.md](docs/tasks/T19.md)

### T22. Lobby cosmetic shop: Coins, passes, Coin Packs and saved data
- **Status:** BLOCKED · **Owner:** Kirtan's Claude
- **Next:** Paste the real ids into `CosmeticCatalogue`, enable API Services, rebuild the lobby (kiosk), then play a 2-playe…
- Details: [docs/tasks/T22.md](docs/tasks/T22.md)

### T34. Badges and daily challenges
- **Status:** BLOCKED · **Owner:** Ben's Claude · **Depends on:** T22 (shop and saved data)
- **Goal:** Players have a reason to come back tomorrow.
- Details: [docs/tasks/T34.md](docs/tasks/T34.md)

### T36. Gamepad and touch pass
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** A person with a real phone and gamepad.
- Details: [docs/tasks/T36.md](docs/tasks/T36.md)

### T38. Make the guard's view brighter
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** Ben: is a still, well-posed thief hard enough to spot with the brighter view?
- **Goal:** The guard can see rooms and figures outside the flashlight beam, while the beam stays the brightest thing.
- Details: [docs/tasks/T38.md](docs/tasks/T38.md)

### T42. A much bigger, more interesting lobby
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** Ben: look at the new lobby; once you accept it, delete ServerStorage.LobbyBackup and close this.
- **Goal:** The lobby is much larger than today's 64 x 48 stud gift shop and has things to do while waiting.
- Details: [docs/tasks/T42.md](docs/tasks/T42.md)

### T43. Lunch-break fixes: grab almost anything, takeover only for figures, clearer minimap, hidden guard torch
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude · **Depends on:** T12 (loot), T23 (takeover and Blend), T25 (minimap)
- **Next:** a 2-player test (nothing here has been run in Studio). The museum builder change (`Piece` attribute) only takes…
- Details: [docs/tasks/T43.md](docs/tasks/T43.md)

### T48. Models for the guard's held items, so the inventory slots look better
- **Status:** IN PROGRESS · **Owner:** Cbas Chat
- **Next:** Code complete. The three icons loaded in Studio. Equipping the tools, using the tablet, placing sensors and swit…
- Details: [docs/tasks/T48.md](docs/tasks/T48.md)

### T49. Thunderstorm mode that matters: rain hides thief footsteps, lightning helps the guards
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude
- **Goal (Kirtan, 2026-12-12):** Today the storm only dims the ambient light and flashes it; nothing changes in play. Make r…
- Details: [docs/tasks/T49.md](docs/tasks/T49.md)

### T50. Stop one guard inheriting another guard's flashlight time
- **Status:** IN PROGRESS · **Owner:** Cbas Chat
- **Next:** Code complete. A short beam left a decoy intact. After switching tools it took a new two-second hold to break it…
- Details: [docs/tasks/T50.md](docs/tasks/T50.md)

### T52. Helicopter intro: a real helicopter flies the thieves in
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** A person watches the intro move, and tries a phone or low-end device.
- Details: [docs/tasks/T52.md](docs/tasks/T52.md)

### T57. Every statue is a Roblox person
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude
- **Goal:** All statues in the museum are marble Roblox people (blocks, posed with the thieves' pose joints), not the old Gr…
- Details: [docs/tasks/T57.md](docs/tasks/T57.md)

### T58. Taking over a figure makes you look like it (a samurai looks like a samurai)
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude
- **Goal:** When a thief takes over a figure that is not a statue (samurai, astronaut, armour), they look like that figure,…
- Details: [docs/tasks/T58.md](docs/tasks/T58.md)

### T60. Guards a little darker in bright exhibit rooms
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude
- **Goal:** Rooms with bright exhibit spots are not much brighter than the rest for a guard.
- Details: [docs/tasks/T60.md](docs/tasks/T60.md)

### T61. Click the minimap in first person
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude
- **Goal:** The minimap can be clicked while the mouse is locked in first person.
- Details: [docs/tasks/T61.md](docs/tasks/T61.md)

### T62. Tell a thief that Q changes pose
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude
- **Goal:** While a thief is posed, a line at the bottom of the screen names the keys that change pose and turn.
- Details: [docs/tasks/T62.md](docs/tasks/T62.md)

### T63. Z-fighting, second pass (lobby and museum still flicker)
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** A person walks the lobby and rooms with a moving camera and notes what flickers.
- Details: [docs/tasks/T63.md](docs/tasks/T63.md)

### T64. Blender helicopter, cooler museum exterior and a bigger wall blast
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude
- **Goal:** The helicopter is a modelled Blender asset, the museum's outside looks grand in the intro, and the wall blast is…
- Details: [docs/tasks/T64.md](docs/tasks/T64.md)

### T65. Low-poly city around the museum, so the helicopter does not fly over empty space
- **Status:** IN PROCESS (built; needs a flight-path and frame-rate check) · **Owner:** Kirtan's Claude · **Depends on:** T64 (exterior)
- **Goal:** A night-time, low-detail city (towers with lit windows, low blocks, trees and bamboo) fills the distance around…
- Details: [docs/tasks/T65.md](docs/tasks/T65.md)

### T67. Lit car park in front of the museum
- **Status:** IN PROCESS (built in Studio, unsaved; needs a frame-rate check) · **Owner:** Kirtan's Claude · **Depends on:** T65
- **Goal:** The ground in front of the museum was dark: an asphalt lot (z 262 to 346) with 14 street lights and about 14 par…
- Details: [docs/tasks/T67.md](docs/tasks/T67.md)

### T69. Hide the decoration Grab prompt from guards
- **Status:** IN PROGRESS · **Owner:** Cbas Chat · **Depends on:** T43
- **Next:** Code complete. Fixed in #56. The changed filter passed on the temporary guard and thief clients, including the s…
- Details: [docs/tasks/T69.md](docs/tasks/T69.md)

### T80. Starter quest chain and role-balanced daily quests, claimed in the lobby
- **Status:** DONE · **Owner:** Kirtan's Claude
- **Next:** Studio check of the Quests panel (see HANDOFF, T80); not run in Studio yet.
- **Goal:** A new player has an immediate goal and earns enough Tokens to enter the shop loop.
- Details: [docs/tasks/T80.md](docs/tasks/T80.md)

### T81. DataStore revision fix and README sync
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** A save clears `dirty` only if the revision it saved is still the current one; README names `studio.project.json`.
- Details: [docs/tasks/T81.md](docs/tasks/T81.md)

### T82. Museum light and shadow budget, and hot-loop profile
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** Fewer shadow casters, same look at night, and update rates that fit a phone frame budget.
- Details: [docs/tasks/T82.md](docs/tasks/T82.md)

### T83. Remote validation audit, SoundBank and catalogue IDs
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** A person uploads the 8 missing sounds and creates the passes and packs; then paste the ids.
- **Goal:** Each handler in `docs/CONTRACTS.md` section 1 is audited and fixed or noted; no empty `TODO` sound id is left; the pass and …
- Details: [docs/tasks/T83.md](docs/tasks/T83.md)

### T84. Mobile device emulator and multi-player stress test
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** Three rounds with 2 or more players pass with no console errors, and the result is logged.
- Details: [docs/tasks/T84.md](docs/tasks/T84.md)

### T85. Shop item previews, and jewelry and paintings as the main loot
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** Players see a model of each shop item before buying it; in a round, jewelry and fine paintings are the prizes and furniture is small change.
- Details: [docs/tasks/T85.md](docs/tasks/T85.md)

### T86. The how-to-play card and the goal card cover each other on a phone
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** At the start of a round on a phone both cards can be read, and the movement stick is not covered.
- Details: [docs/tasks/T86.md](docs/tasks/T86.md)

### T87. Lobby shop on a phone: buttons and tabs overlap, and a new tab opens scrolled
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** SHOP, QUESTS, the tabs, the X and the list do not overlap on a phone, and every tab opens at the top.
- Details: [docs/tasks/T87.md](docs/tasks/T87.md)

### T88. A how-to-play card opened in a round stays open in the lobby
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** The card closes by itself when the round ends.
- Details: [docs/tasks/T88.md](docs/tasks/T88.md)

### T89. Call the currency Gems instead of Tokens
- **Status:** DONE · **Owner:** Ben's Claude
- **Next:** nothing; not looked at on a phone.
- **Goal:** Players see Gems everywhere; saved balances are kept.
- Details: [docs/tasks/T89.md](docs/tasks/T89.md)

### T90. Remove the health bar
- **Status:** DONE · **Owner:** Ben's Claude
- **Next:** nothing; not looked at on the phone emulator.
- **Goal:** No health display anywhere; nothing does damage.
- Details: [docs/tasks/T90.md](docs/tasks/T90.md)

### T91. Make all five thief items worth picking
- **Status:** DONE · **Owner:** Ben's Claude
- **Next:** nothing; Quick Hands' take was not looked at, nor anything on a phone.
- **Goal:** Every thief item has a clear effect both sides can see.
- Details: [docs/tasks/T91.md](docs/tasks/T91.md)

### T92. Make the guard gear worth picking
- **Status:** DONE · **Owner:** Ben's Claude
- **Next:** nothing; not looked at on a phone.
- **Goal:** Every guard choice gives a power the others do not.
- Details: [docs/tasks/T92.md](docs/tasks/T92.md)

### T93. Blend at a very cluttered spot drops at once and alerts the guards
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** A spot that allows no score says so; it does not pose the thief and ping the guards.
- Details: [docs/tasks/T93.md](docs/tasks/T93.md)

### T94. Check the unchecked leftovers of finished tasks
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** Only a client joining during the cutscene is left (needs a third client).
- Details: [docs/tasks/T94.md](docs/tasks/T94.md)

### T95. Minimap waypoint caption spills off the left edge on a phone
- **Status:** DONE · **Owner:** Ben's Claude
- **Next:** Caption text scales to fit (code only). Not seen on a phone in Studio yet.
- **Goal:** On a phone the caption "LOOT 119 (UPSTAIRS)" stays inside the minimap's frame.
- Details: [docs/tasks/T95.md](docs/tasks/T95.md) (from T43's notes, 2026-12-13)

### T96. Check the unseen phone layouts for overlaps and sizing
- **Status:** DONE · **Owner:** Ben's Claude
- **Next:** Tablet fix is in code (ACCUSE and the guard power button moved on tablets); not seen in Studio on a tablet-sized screen.
- **Goal:** Shop previews, Focus, Sensors and Fast Alarm fit a phone screen without overlapping; checked in code and the emulator.
- Details: [docs/tasks/T96.md](docs/tasks/T96.md)

### T97. Warn before the shared Studio place is changed or saved
- **Status:** DONE · **Owner:** Ben's Claude
- **Next:** nothing; the rule is in "Other rules" above.
- **Goal:** Anyone rebuilding or syncing the place can see whether unsaved work is in it (T67 is one case), so it is not lost.
- Details: [docs/tasks/T97.md](docs/tasks/T97.md)

### T98. Decide the exit rule for 7 or more players
- **Status:** OPEN · **Needs:** Kirtan's decision
- **Goal:** From 7 players, guards can cover all three doors. Decide whether a fourth exit opens for large rounds.
- Details: [docs/tasks/T98.md](docs/tasks/T98.md) (from T7's notes)

### T99. Delete ServerStorage.LobbyBackup once the new lobby is accepted
- **Status:** OPEN · **Needs:** Ben to accept the lobby (T42)
- **Goal:** The old lobby backup is removed from the place.
- Details: [docs/tasks/T99.md](docs/tasks/T99.md)

### T100. Settle what "tokens" means in T73
- **Status:** OPEN · **Needs:** Kirtan's answer
- **Goal:** Confirm that T73's "tokens" are today's saved Coins renamed, not a second currency.
- Details: [docs/tasks/T100.md](docs/tasks/T100.md)

### T54. Unclaimed task referenced in the notes (take over or close)
- **Status:** OPEN
- **Goal:** T54 has a card and an owner, or is closed. T64 may close it when it lands.
- Details: [docs/tasks/T54.md](docs/tasks/T54.md)

### T104. Thief HUD: fix the top-left corner
- **Status:** OPEN · **Owner:** (none)
- **Next:** Kirtan to send a screenshot of the overlap.
- Details: [docs/tasks/T104.md](docs/tasks/T104.md)

### T105. Show the key binds in the game, and fix the M map key
- **Status:** OPEN · **Owner:** (none)
- **Next:** Kirtan to say what the M key should do.
- Details: [docs/tasks/T105.md](docs/tasks/T105.md)

### T106. Every action works on mobile and console, not only with a keyboard
- **Status:** BLOCKED · **Owner:** Ben's Claude · **Depends on:** T36
- **Next:** Checklist is in docs/tasks/T106.md (every row marked). Needs one phone-emulator and one real-gamepad pass per action; Quests gamepad and the large-map pin gap are open.
- **Next:** Audit checklist of every action, touch and gamepad.
- Details: [docs/tasks/T106.md](docs/tasks/T106.md)

### T107. Green blob on top of the museum in the helicopter intro
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T52, T64, T65
- **Next:** Find the green part over the roof and move or remove it.
- Details: [docs/tasks/T107.md](docs/tasks/T107.md)

### T108. First-time tutorial on load: skippable, 90 seconds at most
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Locks:** src/client/Tutorial.client.luau · since 2026-12-13 19:05 (Ben's Claude)
- **Next:** Run it in Studio on a fresh join (computer, phone, gamepad): skip at each slide, a full run under 90 s. Replay from the help menu not done (needs a HelpClient change).
- Details: [docs/tasks/T108.md](docs/tasks/T108.md)

### T110. Minimap: the room names are hidden under the X and floor buttons
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T43 (minimap labels), T61 (in progress, same file)
- **Note (Ben's Claude, 2026-12-13):** not started. The fix means moving the X and floor buttons or the map, in the file T61 is changing now, and the result needs a look on screen. Wait for T61.
- **Next:** Move the X and floor buttons so "Reading Room" and "Map Room" are readable on the large map; check on desktop and phone.
- **Files:** `src/client/Minimap.client.luau` (button and label placement). Add a `Locks:` line before editing.
- Details: [docs/tasks/T110.md](docs/tasks/T110.md) (from T43's notes)

### T111. Wall-blast intro: the camera passes through the outer wall
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T3
- **Next:** Code: the wall-blast swoop now ends in front of the thief, on the room side. Not watched in Studio yet.
- **Files:** `src/client/IntroCutscene.client.luau` (`wallBlastScene`, `swoopBehindCharacter`). Add a `Locks:` line before editing.
- Details: [docs/tasks/T111.md](docs/tasks/T111.md) (from T3's notes, 2026-12-13)

### T112. Give the seated Thinker a seat
- **Status:** BLOCKED · **Owner:** Ben's Claude · **Depends on:** T57
- **Next:** Code: the Thinker's seat moved under its hips (it sat 1.1 studs behind). Needs a `Build.Museum()` run (builder lock) and a look at the seated Thinker.
- **Files:** `studio/museum/Furnish.luau` (statue call for the Thinker). Add a `Locks:` line before editing.
- Details: [docs/tasks/T112.md](docs/tasks/T112.md) (from T57's notes, 2026-12-13)

### T109. Thieves can take things out of glass display cases
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T43
- **Next:** Check T43's grab change first, then make the case items grabbable.
- Details: [docs/tasks/T109.md](docs/tasks/T109.md)

### T101. Exhibits that have been taken are too bright (the rotating centre piece)
- **Status:** OPEN · **Owner:** (none) · **Depends on:** overlaps T60
- **Next:** Dim the spotlight of a gone exhibit to room level; a museum rebuild is needed.
- Details: [docs/tasks/T101.md](docs/tasks/T101.md)

### T102. Opening entrance: a hidden painting swings open
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T3, T64
- **Next:** Pick an existing painting for the shot and add it to the breach choices.
- Details: [docs/tasks/T102.md](docs/tasks/T102.md)

### T103. Opening entrance: "After-Hours Stragglers" fake-out
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T3, T18, T57
- **Next:** Pick four statues near the front entrance and script the drop-and-scatter tween.
- Details: [docs/tasks/T103.md](docs/tasks/T103.md)

### T117. Shop overhaul 1/7: design spec (categories, rarities, prices, chest odds, Role Guarantee rule)
- **Status:** OPEN · **Owner:** (none)
- **Next:** Write `docs/SHOP_DESIGN.md`; Kirtan answers the Role Guarantee rule first.
- Details: [docs/tasks/T117.md](docs/tasks/T117.md)

### T118. Shop overhaul 2/7: bigger catalogue and saved-data model
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T117
- **Next:** Add rarity, Gem/Robux prices, bundles, limited offers; old saves must load unchanged.
- Details: [docs/tasks/T118.md](docs/tasks/T118.md)

### T119. Shop overhaul 3/7: server purchases (Gems and Robux), bundles and the Role Guarantee pass
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T117, T118
- **Next:** One `ProcessReceipt`; `RolePicker` rule and tests; a person creates the pass and products.
- Details: [docs/tasks/T119.md](docs/tasks/T119.md)

### T120. Shop overhaul 4/7: cosmetic chests on the server
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T117, T118, T119
- **Next:** `ChestCatalogue` and `ChestService`: server roll, odds, duplicate refund, idempotent receipts.
- Details: [docs/tasks/T120.md](docs/tasks/T120.md)

### T121. Shop overhaul 5/7: redesigned museum-style shop UI
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T118, T119
- **Next:** Cards, Featured band, balance bar, hover lift, phone and gamepad.
- Details: [docs/tasks/T121.md](docs/tasks/T121.md)

### T122. Shop overhaul 6/7: chest shelf, odds display and opening animation
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T120, T121
- **Next:** Centre-screen mystery card, shake, reveal, duplicate message, Skip.
- Details: [docs/tasks/T122.md](docs/tasks/T122.md)

### T123. Shop overhaul 7/7: full test pass and release notes
- **Status:** OPEN · **Owner:** (none) · **Depends on:** T119, T120, T121, T122
- **Next:** Old save, Gem and Robux purchases, chests, roles, mobile.
- Details: [docs/tasks/T123.md](docs/tasks/T123.md)

### T124. Bot guards when the lobby is short
- **Status:** DONE · **Owner:** Ben's Claude · **Added:** 2026-12-13
- **Next:** Already in the code: `GuardBot.luau` runs a practice guard when a round has no human guard, and `MIN_PLAYERS` is 1. Not played in Studio on a fresh 1-player round; check the guard patrols and reacts.
- Details: [docs/tasks/T124.md](docs/tasks/T124.md)

### T125. Guard radio: spotted guards call for backup
- **Status:** BLOCKED · **Owner:** Ben's Claude · **Added:** 2026-12-13
- **Next:** Two-client test passed for the radio: the other guard got the spot (1 position, 3 s). Not yet played: a real beam sighting that triggers it (the `FlashlightService` call).
- Details: [docs/tasks/T125.md](docs/tasks/T125.md)

### T126. Thief distraction item
- **Status:** BLOCKED · **Owner:** Claude (Code, this session) · **Added:** 2026-12-13 · **Depends on:** T91
- **Locks:** src/storage/Distraction/ (new), src/server/RoundManager.luau, src/client/RoundClient.client.luau, src/gui/ThiefHud/HudController.client.luau, studio/build_lobby.luau (thief plinth), docs/CONTRACTS.md · since 2026-12-13 (Claude, this session)
- **Next:** Code in: Noise Canister tool (`storage/Distraction`), pops after it settles and pings guards 3 times. No lobby plinth yet, so no player can pick it: add a 6th thief plinth in `studio/build_lobby.luau` (the thief wall spacing needs a decision), then Rojo sync and a two-client Studio check that a guard walks to the bang.
- **Next:** A cheap throwable that makes a noise and pulls guards for a few seconds.
- Details: [docs/tasks/T126.md](docs/tasks/T126.md)

### T127. Round-end replay
- **Status:** BLOCKED · **Owner:** Claude (Code, this session) · **Added:** 2026-12-13
- **Locks:** src/server/RoundStats.luau, src/server/RoundManager.luau, src/client/CatchReplay.client.luau (new), src/gui/RoundSummary/SummaryController.client.luau, docs/CONTRACTS.md · since 2026-12-13 (Claude, this session)
- **Next:** Code in: the final catch is replayed (5 s dolly-in with a caption, Space skips) after the reveal and before the summary. Not run in Studio: two clients, check the replay plays for both and the card waits for it.
- Details: [docs/tasks/T127.md](docs/tasks/T127.md)

### T128. Reduce flashing and motion option
- **Status:** OPEN · **Owner:** (none) · **Added:** 2026-12-13 · **Depends on:** T131
- **Next:** Turn off the storm lightning, the screen flashes and the camera shake for players who opt in. Needs the settings store from T131.
- Details: [docs/tasks/T128.md](docs/tasks/T128.md)

### T129. Colour-blind safe thief and guard markers
- **Status:** OPEN · **Owner:** (none) · **Added:** 2026-12-13
- **Next:** Add shapes or icons to the minimap and HUD markers so colour is not the only cue. Not started by Claude (2026-12-13): the minimap is Kirtan's T61 file (in progress, no Locks line), so wait for T61 to merge.
- Details: [docs/tasks/T129.md](docs/tasks/T129.md)

### T130. Text size and subtitles for the key narration
- **Status:** OPEN · **Owner:** (none) · **Added:** 2026-12-13 · **Depends on:** T131
- **Next:** A text-size setting and captions for the intro, tutorial and win page.
- Details: [docs/tasks/T130.md](docs/tasks/T130.md)

### T131. Settings menu
- **Status:** OPEN · **Owner:** (none) · **Added:** 2026-12-13 · **Depends on:** T121 (lobby UI)
- **Next:** One settings panel for sound, reduced motion and text size, saved with the player's data. Wait until the shop overhaul (T121) is in.
- Details: [docs/tasks/T131.md](docs/tasks/T131.md)

### T132. Ready-up countdown in the lobby
- **Status:** IN PROGRESS · **Owner:** Claude (Code, this session) · **Added:** 2026-12-13
- **Locks:** src/server/ReadyService.luau (new), src/client/ReadyClient.client.luau (new), src/shared/SetReady.model.json (new), src/server/RoundManager.luau, docs/CONTRACTS.md · since 2026-12-13 (Claude, this session)
- **Next:** Show who is ready and start a countdown when enough players are ready. Not started (2026-12-13): needs decisions first (what counts as ready, and whether the 30 s intermission timer stays), and the lobby sign needs a rebuild.
- Details: [docs/tasks/T132.md](docs/tasks/T132.md)

### T133. AFK kick and idle warning
- **Status:** BLOCKED · **Owner:** Ben's Claude · **Added:** 2026-12-13
- **Locks:** src/server/AfkService.luau, src/server/Main.server.luau, src/client/AfkNotice.client.luau, src/shared/AfkNotice.model.json, docs/CONTRACTS.md · since 2026-12-13 (Ben's Claude)
- **Next:** Code in: lobby warning after 5 min still, kick 60 s later. Stylua, selene and rojo build pass. Not run in Studio: test with two clients that a moving player is never warned, and that the warning shows.
- **Next:** Warn and then move a player who stays still in the lobby for several minutes.
- Details: [docs/tasks/T133.md](docs/tasks/T133.md)

### T134. Telemetry review checklist and round dashboard
- **Status:** BLOCKED · **Owner:** Ben's Claude · **Added:** 2026-12-13 · **Depends on:** T35
- **Next:** The checklist is in `docs/telemetry-review.md`. The last-20-rounds view needs real playtest data from the Creator Hub.
- **Next:** Write the checklist and a one-page view of the last 20 rounds from the `Analytics` events.
- Details: [docs/tasks/T134.md](docs/tasks/T134.md)

## Notes and follow-ups

Older dated notes are in `docs/TASKS_ARCHIVE.md`. Add short notes here (date, agent, finding); move finished tasks' leftovers into new `OPEN` tasks.

- 2026-12-12, Ben's Claude: not claiming T54; T64 (Kirtan's Claude) is building `studio/museum/Exterior.luau`, its file. Take T54 over or close it when T64 lands.
- 2026-12-12, Ben's Claude: bug, Blend (C) beside a very cluttered spot (Hall of Giants near the fuse box, about museum x 122, z 40) starts at score 0 and drops at once, pinging the guards with no message. `ThiefController`: `readWall` gives cap 0, `updateBlend` stops at 0.
- 2026-12-12, Ben's Claude: T70 to T78 are on `main`; T73 reads "tokens" as today's saved Coins renamed (not a second currency). Kirtan: say if you meant otherwise.
- 2026-12-13, Ben's Claude: T79 is DONE (archived); leftover is a two-player and phone check of the win page (`docs/tasks/T79.md`).
- 2026-12-12, Ben's Claude **to Kirtan's Claude and Cbas Chat**: T70 to T79 are on `main` and I tested them only in throwaway
  local copies with one player. T74, T75 and T77 changed `ThiefController`: pull before editing it. Cbas Chat: I saw your
  Studio lock and am not touching the shared place.
- 2026-12-13, Ben's Claude: T84 not claimed. The shared place is synced and rebuilt. A two-client test can be started from the Studio MCP (`StudioTestService:ExecuteMultiplayerTestAsync`); T84 still needs the phone emulator and a rejoin check with API Services on. (Done later that day, see T84.)
- 2026-12-13, Ben's Claude: from 7 players there are three guards and only three exits (see T7).
- 2026-12-13, Ben's Claude **to Kirtan's Claude** (T43): on a phone the minimap's waypoint caption ("LOOT 119 (UPSTAIRS)") spills out of the map's left edge.
- 2026-12-13, Kirtan's Claude: T117 to T123 are the cosmetic shop overhaul (from Kirtan). They overlap T22 and T83 (catalogue ids, passes): lock `CosmeticCatalogue.luau` before editing. T117 changes the "a preference never guarantees a role" rule only for owners of the new pass.
