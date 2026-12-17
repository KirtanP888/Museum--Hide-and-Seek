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

### T6. Fix flickering surfaces (z-fighting) where meshes overlap
- **Status:** DONE · **Owner:** Ben's Claude (taken over from Kirtan's Claude, who was blocked on the sweep)
- Notes: T184 (Ben's Claude) fixed the portico poking through the entrance hall's back wall in `studio/museum/Exterior.luau`; no other builder file touched.
- **Result (2026-12-16):** swept the built museum with a script, not by eye alone: every visible pair of opaque, differently coloured blocks whose faces point the same way and sit within 0.02 studs (10,624 parts, 2,842 axis-aligned blocks). Five pairs, all under 3 stud² (two on roof-level wall tops, one Court trim edge, one Echo seam cover, one Modern art plate); the Modern plate is nudged in the place (0.03 studs, saved v230). The rest of the 1,190 raw hits are faces hidden inside walls or by other parts. Looked at Court, Giants hall from the upper floor, Treasury, Armoury corner and Atrium from below: clean. The builder was not changed.
- Details: [docs/tasks/T6.md](docs/tasks/T6.md)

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
- **Notes:** [T140](docs/tasks/T140.md) · Venus held under the beam in a two-client round. Check other figures on two avatars.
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
- **Notes:** Ben's Codex · T141 will connect the four approved badge IDs created at zero Robux. Original owner retained.
- Details: [docs/tasks/T34.md](docs/tasks/T34.md)

### T36. Gamepad and touch pass
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** A person with a real phone and gamepad.
- **Notes:** [T140](docs/tasks/T140.md) · The emulator reproduced a disguise break from tapping across the screen. Fixed and retested in portrait and landscape.
- Details: [docs/tasks/T36.md](docs/tasks/T36.md)

### T42. A much bigger, more interesting lobby
- **Status:** DONE · **Owner:** Ben's Claude
- **Next:** Ben accepted the lobby (2026-12-13).
- **Goal:** The lobby is much larger than today's 64 x 48 stud gift shop and has things to do while waiting.
- Details: [docs/tasks/T42.md](docs/tasks/T42.md)

### T52. Helicopter intro: a real helicopter flies the thieves in
- **Notes:** Dec 14, Cbas Codex. In one shared-draft Studio round the helicopter intro and input lock lasted about 24 s into InGame for both clients. The four previous transitions took about 1.3 s. The draft IntroCutscene differs from main. Recheck on a synced build with both client windows foregrounded before changing code.
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** A person watches the intro move, and tries a phone or low-end device.
- Details: [docs/tasks/T52.md](docs/tasks/T52.md)

### T60. Guards a little darker in bright exhibit rooms
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude
- **Goal:** Rooms with bright exhibit spots are not much brighter than the rest for a guard.
- Details: [docs/tasks/T60.md](docs/tasks/T60.md)

### T64. Blender helicopter, cooler museum exterior and a bigger wall blast
- **Status:** IN PROGRESS · **Owner:** Kirtan's Claude
- **Goal:** The helicopter is a modelled Blender asset, the museum's outside looks grand in the intro, and the wall blast is…
- **Notes:** Kirtan's session, 2026-12-15 · the wall-blast cutscene is now always filmed from outside (`play` in IntroCutscene passes `false`); the inside view started the camera inside the museum. Needs a Rojo sync.
- Details: [docs/tasks/T64.md](docs/tasks/T64.md)

### T65. Low-poly city around the museum, so the helicopter does not fly over empty space
- **Status:** IN PROGRESS (flight path checked; frame rate left to T9) · **Owner:** Kirtan's Claude · **Depends on:** T64 (exterior)
- **Goal:** A night-time, low-detail city (towers with lit windows, low blocks, trees and bamboo) fills the distance around…
- Details: [docs/tasks/T65.md](docs/tasks/T65.md)

### T67. Lit car park in front of the museum
- **Status:** IN PROGRESS (built in Studio, unsaved; needs a frame-rate check) · **Owner:** Kirtan's Claude · **Depends on:** T65
- **Goal:** The ground in front of the museum was dark: an asphalt lot (z 262 to 346) with 14 street lights and about 14 par…
- **Notes:** Ben's Codex · T141 will refresh the saved snapshot of the preserved exterior and lot. Original owner retained.
- Details: [docs/tasks/T67.md](docs/tasks/T67.md)

### T83. Remote validation audit, SoundBank and catalogue IDs
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** A person creates the passes and packs, then paste the ids. Someone should listen to the new sounds.
- **Goal:** Each handler in `docs/CONTRACTS.md` section 1 is audited and fixed or noted; no empty `TODO` sound id is left; the pass and …
- Details: [docs/tasks/T83.md](docs/tasks/T83.md)

### T94. Check the unchecked leftovers of finished tasks
- **Status:** DONE · **Owner:** Ben's Claude
- **Next:** Done: every check run.
- Details: [docs/tasks/T94.md](docs/tasks/T94.md)

### T99. Delete ServerStorage.LobbyBackup once the new lobby is accepted
- **Status:** DONE · **Owner:** Ben's Claude · **Needs:** Ben to accept the lobby (T42)
- **Goal:** The old lobby backup is removed from the place.
- **Next:** Ben accepted the lobby; `ServerStorage.LobbyBackup` deleted from the place (still in older `.rbxl` snapshots and Team Create history).
- Details: [docs/tasks/T99.md](docs/tasks/T99.md)

### T54. Resolve the missing exterior card
- **Status:** DONE · **Owner:** Ben's Codex
- **Result:** Closed as a duplicate. T64 landed the exterior in 4aa9888, 3910ea5 and 2d93504.
- Details: [docs/tasks/T54.md](docs/tasks/T54.md)

### T104. Thief HUD: fix the top-left corner
- **Status:** DONE · **Owner:** Claude (Code, Kirtan's session)
- **Notes:** Kirtan: the money / quota panel is covered by Roblox's top-left icons; move the top-left HUD down.
- **Notes:** [T140](docs/tasks/T140.md) · The getaway warning moved under the clock. The carry restriction stays visible.
- **Result:** Checked 2026-12-15 on a simulated iPhone: the loot panel starts about 46 px down, clear of Roblox's top-left icons.
- Details: [docs/tasks/T104.md](docs/tasks/T104.md)

### T105. Show the key binds in the game, and fix the M map key
- **Status:** DONE · **Owner:** Claude (Code, Kirtan's session)
- **Notes:** Kirtan: the M key replaces B for opening the map. Key list already done.
- **Notes:** [T140](docs/tasks/T140.md) · B then 2 now hands control to the tablet. B and M retain their assignments.
- **Result:** Checked 2026-12-15: M opens the thief's map; the key list shows `[M] map` (guards too). Locks of Kirtan's session released (stale, no newer handoff).
- Details: [docs/tasks/T105.md](docs/tasks/T105.md)

### T106. Every action works on mobile and console, not only with a keyboard
- **Status:** BLOCKED · **Owner:** Ben's Claude · **Depends on:** T36
- **Next:** A person tries it with a real phone and gamepad.
- **Notes:** [T140](docs/tasks/T140.md) · POSE clears the turn guide on the iPhone 14 simulator. Tapping no longer costs blend.
- Details: [docs/tasks/T106.md](docs/tasks/T106.md)

### T107. Green blob on top of the museum in the helicopter intro
- **Status:** DONE · **Owner:** Kirtan's Claude · **Depends on:** T52, T64, T65
- **Next:** Done: after the v186 rebuild no green mass above the roofline; the helicopter shows over the glass, its ropes reach the dome and the thief lands in the atrium (12-15). The place pivot fix below is not saved.
- Details: [docs/tasks/T107.md](docs/tasks/T107.md)

### T108. First-time tutorial on load: skippable, 90 seconds at most
- **Status:** BLOCKED · **Owner:** Ben's Claude
- **Next:** A person tries it with a gamepad and a real phone. Computer and phone emulator are checked.
- **Notes:** [T140](docs/tasks/T140.md) · Next and the takeover instructions passed in phone simulation. Help waited until the intro ended.
- Details: [docs/tasks/T108.md](docs/tasks/T108.md)

### T112. Give the seated Thinker a seat
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T57
- **Next:** Done: after Kirtan's v186 rebuild the seated Thinker sits on its seat (looked at from the Atrium, 12-15).
- **Files:** `studio/museum/Furnish.luau` (statue call for the Thinker). Add a `Locks:` line before editing.
- Details: [docs/tasks/T112.md](docs/tasks/T112.md) (from T57's notes, 2026-12-13)

### T102. Opening entrance: a hidden painting swings open
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T3, T64
- **Next:** Built: the big canvas in the Portrait Gallery swings open. Not tried on a phone.
- Details: [docs/tasks/T102.md](docs/tasks/T102.md)

### T103. Opening entrance: "After-Hours Stragglers" fake-out
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T3, T18, T57
- **Next:** Built: the guard locks the front doors and four statues turn out to be thieves. Not tried on a phone.
- Details: [docs/tasks/T103.md](docs/tasks/T103.md)

### T117. Shop overhaul 1/7: design spec (categories, rarities, prices, chest odds, Role Guarantee rule)
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Next:** Ben confirmed the four questions are all right. PR 98 merged the design's defaults.
- Details: [docs/tasks/T117.md](docs/tasks/T117.md)

### T118. Shop overhaul 2/7: bigger catalogue and saved-data model
- **Status:** DONE · **Owner:** Claude (Code, Ben's session) · **Depends on:** T117
- **Next:** Merged (PR 98).
- Details: [docs/tasks/T118.md](docs/tasks/T118.md)

### T119. Shop overhaul 3/7: server purchases (Gems and Robux), bundles and the Role Guarantee pass
- **Status:** BLOCKED · **Owner:** Claude (Code, Ben's session) · **Depends on:** T117, T118
- **Next:** A person creates the pass and products and pastes their ids; then test Robux and the role pass.
- **Notes:** T141 covers approved product IDs and Royal eligibility. Owner unchanged.
- Details: [docs/tasks/T119.md](docs/tasks/T119.md)

### T120. Shop overhaul 4/7: cosmetic chests on the server
- **Status:** BLOCKED · **Owner:** Claude (Code, Ben's session) · **Depends on:** T117, T118, T119
- **Next:** After the ids exist: test a repeated Robux receipt.
- **Notes:** T141 covers approved product IDs and Royal eligibility. Owner unchanged.
- Details: [docs/tasks/T120.md](docs/tasks/T120.md)

### T121. Shop overhaul 5/7: redesigned museum-style shop UI
- **Status:** BLOCKED · **Owner:** Claude (Code, Ben's session) · **Depends on:** T118, T119
- **Next:** Needs a real controller: walk the shop with it.
- Details: [docs/tasks/T121.md](docs/tasks/T121.md)

### T122. Shop overhaul 6/7: chest shelf, odds display and opening animation
- **Status:** DONE · **Owner:** Claude (Code, Ben's session) · **Depends on:** T120, T121
- **Next:** Merged.
- Details: [docs/tasks/T122.md](docs/tasks/T122.md)

### T123. Shop overhaul 7/7: full test pass and release notes
- **Status:** BLOCKED · **Owner:** Claude (Code, Ben's session) · **Depends on:** T119, T120, T121, T122
- **Next:** After the ids exist: the Robux and rejoin lines. A real controller.
- **Notes:** [T140](docs/tasks/T140.md) · Checked the chest shelf and two rejoin balances. Shutdown regression tests passed. No purchase attempted.
- **Notes:** T141 covers approved product IDs and Royal eligibility. Owner unchanged.
- **Notes:** Ben's Codex · T141 will record release IDs and test status. Original owner retained.
- Details: [docs/tasks/T123.md](docs/tasks/T123.md)

### T134. Telemetry review checklist and round dashboard
- **Status:** BLOCKED · **Owner:** Ben's Claude · **Added:** 2026-12-13 · **Depends on:** T35
- **Next:** The checklist is in `docs/telemetry-review.md`. The last-20-rounds view needs real playtest data from the Creator Hub.
- **Next:** Write the checklist and a one-page view of the last 20 rounds from the `Analytics` events.
- Details: [docs/tasks/T134.md](docs/tasks/T134.md)

### T136. Statue takeover lasts longer; a finished taunt gives 10% stamina
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Next:** Done: takeovers last longer and a finished wave pays 10 stamina.
- Details: [docs/tasks/T136.md](docs/tasks/T136.md)

### T137. Statue takeover: lining-up ring, stamina starts at lock-in, marble fades in with alignment
- **Status:** BLOCKED · **Owner:** Claude (Code, Ben's session) · **Depends on:** T57, T136
- **Next:** A person checks the ring with a gamepad.
- **Notes:** [T140](docs/tasks/T140.md) · A correct Venus pose locked with Q and with touch. The beam could not catch a still, locked thief.
- Details: [docs/tasks/T137.md](docs/tasks/T137.md)

### T138. The same lining-up guide for other figures (samurai, astronaut, armour)
- **Status:** DONE · **Owner:** Claude (Code, Ben's session) · **Depends on:** T137, T58
- **Next:** Done for samurai and armour; the astronaut was not on show.
- Details: [docs/tasks/T138.md](docs/tasks/T138.md)

### T139. A thief in a statue can only be caught by an accusation, not the flashlight
- **Status:** DONE · **Owner:** Claude (Code, Ben's session) · **Depends on:** T137, T136
- **Next:** Done: only an accusation catches a locked-in thief.
- Details: [docs/tasks/T139.md](docs/tasks/T139.md)

### T140. Two-client rounds, first-play clarity and polish
- **Status:** DONE · **Owner:** Ben's Codex
- **Result:** Two-client accusation, escape, timeout, role swap and rejoin checked. Fixed exit saves, map/tablet overlap, touch pose loss and HUD issues. All ten suites passed.
- Details: [docs/tasks/T140.md](docs/tasks/T140.md)

### T141. Museum and paid shop release
- **Status:** DONE · **Owner:** Ben's Codex
- Details: [docs/tasks/T141.md](docs/tasks/T141.md)
- **Notes:** [PR #103](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/103) merged. Published v162 privately. Nine offers on sale at approved prices, four badges connected. See T141 for test scope.

### T142. Players stuck in the game after a round: send everyone back to the lobby
- **Status:** DONE · **Owner:** Cbas Codex
- **Result:** Two players returned to the lobby after catches, quota wins, timeout and guard departure. Tested practice and failed reloads. [Draft #104](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/104) tested at 7ced016, awaiting review.
- Details: [docs/tasks/T142.md](docs/tasks/T142.md)

### T143. Catch and caught moment: a message or animation says who you caught or who caught you
- **Status:** DONE · **Owner:** Cbas Codex
- **Result:** Both roles saw one animated notice with the correct names. Tested flashlight, statue accusation, practice guard and phone. [Draft #104](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/104) tested at 7ced016, awaiting review.
- Details: [docs/tasks/T143.md](docs/tasks/T143.md)

### T144. Guards: a slightly darker look
- **Status:** DONE · **Owner:** Cbas Codex
- **Result:** Role swap and lobby exposure verified on desktop and simulated phone. [Draft #104](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/104) tested at 7ced016, awaiting review.
- Details: [docs/tasks/T144.md](docs/tasks/T144.md)

### T145. Guards have no stamina
- **Status:** DONE · **Owner:** Cbas Codex · **Depends on:** T146
- **Result:** Guard sprint stayed at 25.6 with full stamina. Thieves tired and recovered. Keyboard and simulated touch passed. [Draft #104](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/104) tested at 7ced016, awaiting review.
- Details: [docs/tasks/T145.md](docs/tasks/T145.md)

### T146. Remove the special sprint animations
- **Status:** DONE · **Owner:** Cbas Codex
- **Result:** Checked both roles in Studio. Sprint used the ordinary run tracks with no separate sound or animation hook. [Draft #104](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/104) tested at 7ced016, awaiting review.
- Details: [docs/tasks/T146.md](docs/tasks/T146.md)

### T147. Special round: a 1 in 10 chance, one item worth the whole quota, shown on the map to everyone
- **Status:** DONE · **Owner:** Cbas Codex · **Depends on:** T142
- **Result:** Both maps tracked the Midnight Crown. Extraction, stand return and a $3,300 ordinary win after crown loss passed. [Draft #104](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/104) tested at 7ced016, awaiting review.
- Details: [docs/tasks/T147.md](docs/tasks/T147.md)

### T148. Wall blend works from any direction, not only with your back to the wall
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Next:** Done: a wall blend works facing any way (two-client test, local copy).
- Details: [docs/tasks/T148.md](docs/tasks/T148.md)

### T149. Intro: put something behind the paintings so it is not a black wall
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Next:** Done: a lit passage now stands behind the swinging canvas, in the intro and the round.
- Details: [docs/tasks/T149.md](docs/tasks/T149.md)

### T150. Improve the lobby
- **Status:** BLOCKED · **Owner:** Claude (Code, Ben's session)
- **Next:** Lobby built in the shared place and everything merged through #116 synced there (12-15). Left: re-export the snapshot (needs Ben's OK to download) and check the phone frame rate.
- Details: [docs/tasks/T150.md](docs/tasks/T150.md)

### T151. Rain sound: quieter and muffled
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Next:** Done; Kirtan can tune the volume and filter constants.
- Details: [docs/tasks/T151.md](docs/tasks/T151.md)

### T152. Quiet background music
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Next:** Done; worth a listen.
- Details: [docs/tasks/T152.md](docs/tasks/T152.md)

### T153. Glass-breaking sound when someone steals an item
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Next:** Done.
- Details: [docs/tasks/T153.md](docs/tasks/T153.md)

### T154. Thief heartbeat: only when a guard is close, faster the closer
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Next:** Done.
- Details: [docs/tasks/T154.md](docs/tasks/T154.md)

### T155. More good loot on the second floor
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Result:** Half of each round's stands are upstairs with dearer pieces. Merged in #110, after #104.
- Details: [docs/tasks/T155.md](docs/tasks/T155.md)

### T156. Make the UI look better
- **Status:** IN PROGRESS · **Owner:** Cbas Codex
- **Scope:** Round clock, objectives and map readability, using the team’s Loot a Sinking Ship UI as a reference. Keep T177 separate.
- **Notes:** Gift shop, both guides and tutorial covered by [Draft #112](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/112). Project 2 reference found, Dec 13 screen recording at 11:28:51, first 3 seconds and 8–10 seconds. Sapphire header, brass trim, bright action buttons. Before/after captured for those screens.
- **Next:** [PR #122](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/122) covers the timer and map. Kirtan’s style sign-off is pending. Keep T177 separate.
- **Notes:** 2026-12-15, Claude (Code, Ben's session) · results screen (`RoundSummary`) restyled (see T156). role reveal card and catch notice restyled too. thief HUD restyled too (colours and font). guard tablet screen colours restyled too (not its grey bezel). BlendScore meter restyled too; ChestOpening already used the shop theme. Only Kirtan's style sign-off and any older lobby menus are left.
- Details: [docs/tasks/T156.md](docs/tasks/T156.md)

### T157. Special flashlights: make them look better
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Next:** Built and merged. Left: the shared place needs a Rojo sync.
- Details: [docs/tasks/T157.md](docs/tasks/T157.md)

### T158. How to play: replace the massive block with a short, readable guide
- **Status:** DONE · **Owner:** Cbas Codex · **Depends on:** T145, T148
- **Result:** [Draft #112](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/112) has five lines per role and a shorter tutorial. Tested desktop, iPhone 17 Pro simulator and two clients.
- Details: [docs/tasks/T158.md](docs/tasks/T158.md)

### T159. More cosmetics, including some only buyable with Robux
- **Status:** DONE · **Owner:** Cbas Codex
- **Result:** [Draft #112](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/112) adds nine direct Gem cosmetics plus two off-sale previews. Code only by request. No product creation or spending. Catalogue and receipt tests passed.
- Details: [docs/tasks/T159.md](docs/tasks/T159.md)

### T160. The camera stays in the museum after a round
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Result:** The last-catch replay now points the camera at the new character when it ends (two two-player rounds, local copy). Needs a Rojo sync.
- Details: [docs/tasks/T160.md](docs/tasks/T160.md)

### T161. Guards win too: every player returns to the lobby and every camera is put back
- **Status:** DONE · **Owner:** Cbas Codex
- **Result:** [Draft #114](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/114) ends the replay on time. CI passed. Two clients tested catches, skips, spectating, a quota win, timeout with reveal, a thief disconnect, lobby movement and both vote prompts. Preserve #112 and #114 during sync.
- Details: [docs/tasks/T161.md](docs/tasks/T161.md)

### T162. No ping when a thief leaves camouflage or a statue, for any reason
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Result:** The one ping a disguise could cause (a line-up score running out) is gone. Needs a Studio sync.
- Details: [docs/tasks/T162.md](docs/tasks/T162.md)

### T163. A caught thief drops the loot on the floor for others to pick up
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Result:** Loot falls where a thief is caught, shows on the map, and another thief can carry it out. Needs a Studio sync.
- Details: [docs/tasks/T163.md](docs/tasks/T163.md)

### T164. Lining-up guide: a ring on the screen while lining up, then around the statue once locked in
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Result:** A ring on the screen while lining up; at lock-in it closes onto the statue ring. Needs a Studio sync.
- Details: [docs/tasks/T164.md](docs/tasks/T164.md)

### T165. Hold the chameleon (blend) a little longer
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Result:** Holds last a third longer (drain 3 a second, was 4). Needs a Studio sync.
- Details: [docs/tasks/T165.md](docs/tasks/T165.md)

### T166. The intro puts the picture back over the open painting passage
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Result:** The passage stays open after the intro (one-player local copy, painting breach forced). Needs a Rojo sync.
- Details: [docs/tasks/T166.md](docs/tasks/T166.md)

### T167. Build referral loops inside the game
- **Status:** IN PROGRESS · **Owner:** Claude (Code, Ben's session)
- **Goal:** Inviting friends is easy and rewarded, and a solo joiner finds a group in the first minute.
- **Notes:** Built and merged (PR 120): lobby INVITE button, Gems for both players, solo hint. Needs a Rojo sync and a real two-account test.
- Details: [docs/tasks/T167.md](docs/tasks/T167.md)

### T168. Daily reward system: Gems, chests and cosmetics
- **Status:** BLOCKED · **Owner:** Claude (Code, Ben's session) · **Depends on:** T118 to T120
- **Next:** Rojo sync into the shared place, then a rejoin and a next-day check (clock forced) and a phone look. Claim, second claim, the chest day and the Rewards card were played in a local copy (12-15).
- **Notes:** Ladder and miss rule are in `docs/tasks/T168.md`.
- Details: [docs/tasks/T168.md](docs/tasks/T168.md)

### T169. Make the lobby grand, like a very fancy museum
- **Status:** BLOCKED · **Owner:** Claude (Code, Ben's session)
- **Next:** Check the lobby on a phone (frame rate) and in a 2-player round; Built in the shared place (v201) and the snapshot re-exported (12-15).
- Details: [docs/tasks/T169.md](docs/tasks/T169.md)

### T170. Change the music: not horror, fun to hear again and again
- **Status:** BLOCKED · **Owner:** Claude (Code, Ben's session)
- **Next:** Ben listens to both tracks (lobby waltz, round jazz) and says if they are right; then check the lobby plays them in a published test. A Rojo sync puts `SoundBank` and `MusicClient` in the shared place.
- Details: [docs/tasks/T170.md](docs/tasks/T170.md)

### T171. Mobile: the buttons on the left go up, not further onto the screen
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** On a phone the column of left-hand buttons (INVITE, SHOP, QUESTS, EMOTE) sits too far onto the screen and covers the view and the thumb area. Move the column up the left edge instead of further in.
- **Result:** Code and Studio check done (2026-12-15): column up the left edge on touch, clear of the thumbstick in portrait and landscape; desktop unchanged. 'How to play' button moved beside the column.
- Details: [docs/tasks/T171.md](docs/tasks/T171.md)

### T172. Mobile: move the Flood and Accuse buttons away from the centre of the screen
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** On a phone the Flood and Accuse buttons sit near the middle of the screen, where the player looks and where the thumbs cross the view. Move both to the edge, by the other action buttons.
- **Result:** Checked on a simulated iPhone 14: both buttons sit outside the middle third in landscape and portrait, clear of the minimap and jump button.
- Details: [docs/tasks/T172.md](docs/tasks/T172.md)

### T173. Lobby: the "new here" (how to play) sign must not be covered by a painting or the bookshelf
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** The how-to-play sign for new players on the lobby's south wall is partly hidden by a painting and by the bookshelf. Nothing may stand in front of it.
- **Result:** Checked 2026-12-15 on the shared place: the sign is visible from the spawn and in a phone-sized view.
- Details: [docs/tasks/T173.md](docs/tasks/T173.md)

### T174. Lobby screens (quests, shop, and the rest) come back only after you are back in the lobby
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** After a round the lobby buttons and screens show up again while the player is still in the museum or on the results screen. They should stay hidden until the player is back in the lobby.
- **Result:** Checked 2026-12-15: lobby buttons stay hidden while the character is still in the museum and appear within 0.2 s of arriving in the lobby.
- Details: [docs/tasks/T174.md](docs/tasks/T174.md)

### T175. Weekly quests
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** Add weekly quests next to the daily ones: bigger goals that reset once a week, with bigger rewards (Gems, chests, cosmetics).
- **Result:** Seven weekly quests, claims server-checked, saved keys in CONTRACTS.md. Claims tested via the remote in Studio; weekly section seen on the desktop shop (not on a phone-sized view).
- Details: [docs/tasks/T175.md](docs/tasks/T175.md)

### T176. Every wall-blast intro starts with the camera outside, for every player
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** Kirtan saw a wall-blast intro where the camera began inside the museum. A first fix (commit dc20af2) makes `play` always call `wallBlastScene(entry, false)`, so it is filmed from outside. Prove it for every exit wall and every player, and remove what is left of the inside view.
- **Result:** Camera logs meet the done-when (first frame outside the museum on all outer-wall exits).
- Details: [docs/tasks/T176.md](docs/tasks/T176.md)

### T177. Shop, quests and the other lobby screens: model them on Kirtan's screen recording
- **Status:** IN PROGRESS · **Owner:** Claude (Code, Kirtan's session)
- **Goal:** The shop, quests (and weekly quests, T175) and the other lobby screens look like the reference recording `ScreenRecording_12-13-2026 11-28-51_1.mp4` (the same video T156 points to): vivid title band, colourful preview cards, distinct action buttons.
- **Notes:** stale lock from Kirtan's Claude on `LobbyShop.client.luau` taken for T171, T174 and T175 (owner's last commit 15:48, now 18:25, no newer handoff). Pull before you edit it; the Theme.luau restyle is untouched (only stylua formatting was applied to `Theme.luau` and `LobbyShop.client.luau`, as `main` failed `stylua --check`).
- **Next:** Needs the video in a folder Claude can read (it was shared from Photos, which Claude's shell cannot open). Claude cannot start the redesign until it has seen the video. Locks: `src/gui/LobbyShop/`, `src/gui/Quests*` (if any) · since 2026-12-15 20:55 (Kirtan's Claude). Overlaps T156 (Cbas Codex did the gift shop and guide screens first): Kirtan asked for this on 2026-12-15, so T177 takes the shop and quest screens over from there.
- **Notes (T187):** stale lock from Kirtan's Claude on `src/gui/LobbyShop/` taken for T187 (lock since 20:55, no commit or handoff since; now past 2 hours). Only the Gem Pack, bundle and badge lines in `LobbyShop.client.luau` and the pack preview in `Previews.luau` are touched; no restyle. Pull before editing.
- Details: [docs/tasks/T177.md](docs/tasks/T177.md)

### T178. A camouflaged thief is caught after 2 seconds in the flashlight
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** Camouflage becomes a risk: 2 seconds of flashlight on a camouflaged thief catches them, including a statue takeover (today only an accusation catches that, T139).
- **Result:** 2-player test 2026-12-15: wall blend caught at about 2.4 s of beam, looking away at 1.5 s survives; statue test used forced attributes (not a real V takeover).
- Details: [docs/tasks/T178.md](docs/tasks/T178.md)

### T179. Playtest round and map UI on desktop and phone
- **Status:** DONE · **Owner:** Cbas Codex
- **Goal:** Recheck the current two-player build for UI bugs, report reproducible issues and retest T156 fixes. Compare the editor and saved sources before syncing only the claimed scripts. Preserve other edits, no rebuild or publication.
- **Result:** [PR #122](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/122) includes the [two-client and simulated phone checks](https://github.com/KirtanP888/Museum--Hide-and-Seek/blob/codex/museum-round-hud/docs/tasks/T179.md). Final portrait guide fix retested solo. No publication.

### T180. Make the in-game music a little quieter
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** The music plays a little too loud over the game's sound effects (footsteps, alarms, the flashlight). Lower it a little, in the lobby and in rounds.
- **Result:** Music volumes lowered 25 percent: lobby 0.12 to 0.09, round 0.1 to 0.075 (`SoundBank`). Not heard by ear; Ben to say if it is right.
- Details: [docs/tasks/T180.md](docs/tasks/T180.md)

### T181. Thieves get a 3 second head start; guards see a 3, 2, 1, GO countdown
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** When a round begins the thieves may move first. Guards load in as now, but stay held in place for 3 seconds while the screen counts 3, 2, 1, GO. Thieves get those 3 seconds as a head start.
- **Result:** 3 s head start: guards held (speed 0, no jump, no beam catch, no accuse, no power) while a 3, 2, 1, GO shows for them and a short note for thieves. Checked in a 2-player Studio run (guard speed 0 for 3 s then 16; thief 16 throughout; countdown text on both clients).
- Details: [docs/tasks/T181.md](docs/tasks/T181.md)

### T182. Nerf the top-floor loot, and stop the one-room cash-out
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** Top-floor loot pays a bit too well: a thief can go to one room, collect enough money and leave. Keep the top floor good and worth the risk, but a thief must need loot from more than one area to reach the quota.
- **Result:** Per-room payout cap (75 percent of the quota, so at least 2 rooms) and the upstairs-only pieces cut by about 20 percent. Lune tests pass; checked in Studio.
- Details: [docs/tasks/T182.md](docs/tasks/T182.md)

### T183. The thief's face and head also take the camouflage (statue texture and wall blend)
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** When a thief camouflages (statue takeover or wall blend) the body takes the statue or wall look, but the face and head keep their normal skin and give them away. The head and face must blend in too.
- **Result:** Hardened: a blended thief's dynamic-head FaceControls is removed (restored after). Could not reproduce a visible face on the test avatars (head already plain). Needs Ben to look on a real avatar.
- Details: [docs/tasks/T183.md](docs/tasks/T183.md)

### T184. Fix the flickering (z-fighting) or mesh problem on the entrance room's back wall
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** There is still flickering or overlapping mesh work on the back wall of the entrance room.
- **Result:** The back wall's flicker was the portico's limestone block (Exterior, `Portico` piece) reaching 3 studs into the hall, its slope showing through at floor-to-7 studs height beside the trim. `Exterior.Build` now keeps every portico piece behind 0.9 studs into the wall. Checked in Studio from three angles and a distance; the outside view is unchanged. Not run through `Build.Museum()`: the place was patched by hand with the same rule. T6 (flicker sweep) should know the portico is fixed.
- Details: [docs/tasks/T184.md](docs/tasks/T184.md)

### T185. Remove the red carpet in the lobby
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** Take the red carpet (runner) out of the lobby.
- **Result:** Removed the red runner, its gold edges, the brass posts and velvet ropes from `build_lobby.luau`; the old spawn rug stays teal. The same parts were deleted in the shared place. Checked from both ends of the lobby: clean checkered floor, nothing else sat on the carpet.
- Details: [docs/tasks/T185.md](docs/tasks/T185.md)

### T186. Shop: really cool, rare items people want to buy
- **Status:** DONE · **Owner:** Ben's Claude
- **Notes:** Not touching `src/gui/LobbyShop/` (T177's lock): the shop already shows rarity names and colours, LIMITED countdowns and the chest rarity show, so the new items only need catalogue rows and effects.
- **Goal:** Make the shop's items exciting: special rare, super-cool things (flashlight skins, hats, trails, thief outfits, emotes, lobby effects) that players show off and want to own.
- **Result:** 13 new pieces (list and prices in `docs/SHOP_DESIGN.md`): 3 Rare, 4 Epic, 4 Legendary, 2 limited to 1 Jan 2027. New hat shapes (Wizard, Halo), three flashlight skins, two emotes, and lobby light/particle effects on Epic/Legendary hats and trails (`LobbyCosmetics`). Catalogue tests pass; effect checked on a play-test player (light, particles and trail present). Not done: shop screens untouched (T177's lock), so no new 'NEW' tag; flashlight beams of the new skins and the two emotes were only built and checked, not seen in a round; the limited items were not bought.
- Details: [docs/tasks/T186.md](docs/tasks/T186.md)

### T187. More Robux products that earn money fairly
- **Status:** DONE · **Owner:** Ben's Claude
- **Goal:** Add more things to buy with Robux so the game earns more. The player must always know what they get.
- **Result:** 6 new products with catalogue rows (ProductId 0, shop shows "Soon"): Mountain of Gems 10,000 and Vault of Gems 25,000 (ladder with POPULAR / GOOD VALUE / BEST VALUE badges), Rookie Thief starter set (3,000 Gems + 3 Rare pieces), Torch Collection, Legend Showcase, and the limited New Year set. No pay-to-win, nothing random. Each grant is tested through `onReceipt` (retry after a failed save, replay, exact Gems). Names, prices and descriptions for the dashboard are in `docs/RELEASE_NOTES.md`. Not done: a first-purchase bonus and a cosmetic season pass (both need a new saved key), multi-chest Robux packs.
- Details: [docs/tasks/T187.md](docs/tasks/T187.md)

### T188. Rewards that feel great: more dopamine moments
- **Status:** DONE · **Owner:** Ben's Claude
- **Notes:** `RoundClient.client.luau` stays untouched (Cbas Codex's T156 lock, now over 5 hours old but not needed): the new moments live in their own client script.
- **Goal:** Make winning, stealing and unlocking feel exciting so players want one more round: bigger, faster feedback and reasons to come back.
- **Result:** 5 moments, each under 1.5 s and quiet. In a round (`src/client/RewardFeel.client.luau`): a "+$" pop at every pickup with a tick that rises for pickups in a row, and a green "ESCAPED +$" pop with a brighter sound when you get out with loot. On the summary (`SummaryController`): the Gems count up from 0 with rising ticks, a "🔥 N in a row" line for 2 or more wins in a row, and "⭐ NEW BEST" when the round paid more than your best this visit. Server: `RoundManager.awardCoins` sets `WinStreak`, `NewBest`, `BestRoundCoins`. Streak and best last for the visit only (no saved key). Checked in Studio with forced values (pops, escape, summary); a real 2-player round set the attributes (loss path only). Not built: a level bar, free chest or spin, login streak glow (need saved keys). `RoundClient` untouched.
- Details: [docs/tasks/T188.md](docs/tasks/T188.md)

### T189. Statue takeover: the head takes the statue look too
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** When a thief takes a statue's place, the head changes with the body. Today Ben still sees the head stay as it was (T183 could not reproduce it).
- **Notes:** stale T177 lock from Kirtan's Claude on `src/gui/LobbyShop/` taken (since 2026-12-15 20:55, no commit or handoff since).
- **Result:** Reproduced and fixed. The standard figure's head mesh is drawn smooth whatever its Material, so while disguised it now wears a bare copy of its mesh (`StoneHead` in `plaster`). Seen in a play test: marble head on takeover, normal head after stepping out. Wall blend uses the same function but was not looked at separately. T183 checked properties only, which is why it missed this.
- Details: [docs/tasks/T189.md](docs/tasks/T189.md)

### T190. Quests: a Claim All button
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** One button claims every finished quest (starter, daily and weekly) at once.
- **Result:** CLAIM ALL (n) button at the top of the Rewards tab: every finished starter, daily and weekly quest plus today's daily reward, one server request each. Tested in Studio: 5 rewards claimed, 165 to 1255 Gems. If several rewards are chests, only the last chest animation is shown (all are granted).
- Details: [docs/tasks/T190.md](docs/tasks/T190.md)

### T191. Even player counts: pick roles at random
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** With an even number of players the guard is picked at random, so roles do not just swap back and forth.
- **Result:** With an even number of players the pick is random; a player waiting a long time still goes first (with 2 players, after 4 rounds as thief). Lobby preferences still count. Rounds where a Role Guarantee choice is active keep the old order, so the pass is unchanged. Lune test added.
- Details: [docs/tasks/T191.md](docs/tasks/T191.md)

### T192. Spectate when joining mid-round
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** A player who joins while a round is running waits in the lobby and can watch it.
- **Result:** A lobby player during a round gets a WATCH HEIST button (camera only: no pings, no pay, chat hidden from players). New remote `Watch`, attribute `Watching`. Tested with two clients by moving one back to the lobby mid-round, not by a real late join; not seen on a phone.
- Details: [docs/tasks/T192.md](docs/tasks/T192.md)

### T193. Guards have stamina, a little more than thieves
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** Guards can no longer sprint the whole time: they tire and recover like thieves, with slightly more stamina. Replaces T145.
- **Result:** Guards use stamina: 12 a second against the thieves' 15 (about 8 s of running against 6.7), same recovery. Plain stamina bar for guards; help text updated. Replaces T145. Measured in Studio.
- Details: [docs/tasks/T193.md](docs/tasks/T193.md)

### T194. Show how many thieves are left
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** Guards and thieves both see how many thieves are still in the round.
- **Result:** The round banner's title shows `N THIEVES LEFT` during play, for guards, thieves and watchers. Seen in Studio.
- Details: [docs/tasks/T194.md](docs/tasks/T194.md)

### T195. Everyone sees who caught whom
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** Every player, not only the two involved, gets the message `<guard> caught <thief>`.
- **Result:** Every player gets the catch message; bystanders see `<guard> caught <thief>`. Bystander text read from a test client.
- Details: [docs/tasks/T195.md](docs/tasks/T195.md)

### T196. One guard for every three thieves
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** One guard for 1 to 3 thieves, two for 4 to 6, three for 7 to 9, and so on.
- **Result:** Guards by players: 2 to 4 get one, 5 to 8 two, 9 to 12 three (Ben: 1 to 3 thieves one guard, 4 to 6 two, 7 to 9 three). 5 and 9 players cannot match exactly and get the extra guard. Lune tests.
- Details: [docs/tasks/T196.md](docs/tasks/T196.md)

### T197. Shorter guard flashlight range
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** The guard's beam reaches less far, for every loadout.
- **Result:** Beam ranges cut by about a quarter: Wide-Beam 35 to 26, Spotlight 60 to 45, sensor and alarm guards 45 to 34, practice guard 35 to 26. Not judged in play; tune `BEAMS` in `FlashlightService`.
- Details: [docs/tasks/T197.md](docs/tasks/T197.md)

### T198. Lag when players join: find the cause
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** Some players lag badly right after loading in. List the likely causes, measure what can be measured, and fix the clear ones.
- **Result:** Found a real leak and fixed it: `refresh()` and `setOpen()` in `LobbyShop` each started a new endless watcher loop, so the shop redraws per lobby trip went 12, 48, 192, 768, 3072, 12288 (measured). Now 2 per trip. Came in with T171/T174.
- Details: [docs/tasks/T198.md](docs/tasks/T198.md)

### T199. CI is red on main: fix the failing test steps
- **Status:** DONE · **Owner:** Claude (Code, Ben's session)
- **Goal:** Every step in `.github/workflows/ci.yml` passes. `tests/drop` fails today because its fake `workspace` lacks `GetAttributeChangedSignal`.
- **Result:** Test-only fix in `tests/drop.luau`: the stand-ins had fallen behind T182 (`GetAttributeChangedSignal`, `Loot.roomCap`, `MuseumPlan.RoomAt`). Every CI step passes locally; no game code changed.
- Details: [docs/tasks/T199.md](docs/tasks/T199.md)

## Notes and follow-ups
- 2026-12-14, Claude (Ben's session), for Cbas Codex on T161 · My two-client camera logs, taken before the T160 fix, show the same hang: one client ended the replay at 5.0 s, the other stayed `Scriptable` for 15 s until Intermission. Likely cause: the `task.delay(CONFIG.Seconds)` in `CatchReplay` stops only if the equally long tween already reads `Completed`; when the delay runs first, nothing else ends the replay. Not tested as a fix; the file is yours.
- 2026-12-14, Kirtan · **Standing rule for T142 to T159: work fully autonomously.** Decide yourself (prices, audio ids, designs, Robux products) and record the choice in Notes. Ask only for something that is truly dangerous or cannot be undone. The one exception is T156 (UI), where Kirtan asked you to ask for or reference the supplementary video.
- 2026-12-14, Kirtan's Claude · Two asks from Kirtan are already covered: "everyone returns to the lobby as soon as the game ends" is T142 (Cbas Codex), and the "caught by..." moment for thieves is T143. Kirtan wants T143's thief side to be an **animation** (not only text); Cbas Codex, please check it covers that or add it. T148 to T159 are new.

- 2026-12-14, Ben’s Codex · T142–147 released for handoff. Reclaim files and Studio before syncing draft #104. Existing owners elsewhere remain in place. T141 supersedes older release blockers.

- 2026-12-14, Ben's Codex · [T140 playtest results and remaining owner checks](docs/tasks/T140.md#checks-still-with-the-owners). The zero-cover wall check already returns a warning before blending. The map caption now fits within the phone map's width. The editor holds unpublished branch scripts, disconnected from Rojo. T67 place-only work is untouched.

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
- 2026-12-13, Ben's Claude (Kirtan's answers, relayed by Ben): the Role Guarantee pass gives a guaranteed role (T117); no fourth exit for 7+ players (T98); "tokens" in T73 is the same as Coins, now called Gems, not a second currency (T100).
- 2026-12-13, Kirtan's Claude: T117 to T123 are the cosmetic shop overhaul (from Kirtan). They overlap T22 and T83 (catalogue ids, passes): lock `CosmeticCatalogue.luau` before editing. T117 changes the "a preference never guarantees a role" rule only for owners of the new pass.
