# Tasks archive

Completed (`DONE`) tasks moved out of [TASKS.md](../TASKS.md), verbatim, for historical reference only.
Do not claim or edit tasks here; read this only to check past implementation notes.

### T2. More than one guard when there are more players
- **Status:** DONE
- **Owner:** Ben's Codex
- **Suggested for:** Ben's Codex
- **Files:** `src/server/RoundManager.luau` (`assignRoles`, `assignSpawns`, `getResult`, the round loop),
  `src/server/TensionEvents.luau` (`Start` takes one guard), `src/server/FlashlightService.luau`,
  `src/server/AlarmService.luau`, `src/client/RoundClient.client.luau`
- **Goal:** Today every round has exactly one guard. Rounds with more players should have several guards, and the rest
  are thieves.
- **Do:**
  - Pick the number of guards from the player count. Suggested: 2 players = 1 guard, then about 1 guard per 3 thieves
    (4-6 players = 2 guards), never fewer than 1 guard and 1 thief. Put the numbers in one constant at the top.
  - Make every place that assumes a single `guard` work for a list: `assignRoles` returns the guards, `assignSpawns`
    gives each a different spawn (still far from the thieves), `TensionEvents.Start` applies the Sweep speed-up to all
    of them, and `getResult` says "The guards left. Thieves win!" only when all guards are gone.
  - Each guard gets their own flashlight and tablet (check `grantTools`). `FlashlightService` already scans every guard.
  - The alarm cooldown lives on `workspace` attributes, so one guard's alarm blocks the others'. Decide whether that
    is right and say so in Notes.
  - Check the round result text, HUD and spectating for the plural, and that a guard who leaves mid-round doesn't end
    the round while other guards remain.
- **Done when:** A 4-player test (or a simulated one, say which) gives 2 guards and 2 thieves, each guard can catch a
  thief, and the round ends correctly for both win conditions. The 2-player case still works.

### T4. Darker museum and a night sky
- **Status:** DONE
- **Owner:** Ben's Codex
- **Suggested for:** Ben's Codex (after T2) or whoever is free
- **Files:** `studio/museum/Build.luau` (`Build.Lighting`), `studio/museum/Styles.luau`, `studio/museum/Kit.luau`,
  `src/server/TensionEvents.luau` (it sets `ClockTime` and the storm look)
- **Goal:** Night outside, and an interior that is dim, with the exhibits and the guard's flashlight standing out.
- **Do:**
  - Set the sky to night (`ClockTime` is 16.6 now in `Build.Lighting`; moon, stars, dark ambient) and make sure
    `TensionEvents` and the Thunderstorm weather still work on top of it (it saves and restores the original values).
  - Lower the interior lighting: dim room lights, keep exhibit spots and artifacts readable, keep the flashlight beam
    the brightest thing.
  - Check that thieves can still see well enough to play, and that the posed-thief camouflage (T1) still reads.
  - Rebuild with the builder (see HANDOFF section 5); do not hand-edit the museum.
- **Done when:** A screenshot from outside and one from inside a room show night and a dark museum, and a 2-player
  round is still playable.
- **Notes (Ben's Codex, 2026-12-11):** Captured the exterior and atrium on the updated local snapshot. A two-client
  Studio test passed with three artifact stands, two exits, a flashlight catch, a guard win and a lobby reset.
  The storm and Sweep restored the night settings in simulation. Studio denied reloading an uploaded asset in the
  offline copy, so the snapshot uses the lighting builder and the new fixture gains on the existing museum geometry.

### T5. Pick the exhibits in the lobby, and keep them for the whole round
- **Status:** DONE (merged in PR #6, code already on main; a multi-round play test was not recorded)
- **Owner:** Ben's Codex (paused, handed over)
- **Suggested for:** whoever is free
- **Files:** `src/server/ExhibitService.luau`, `src/client/ExhibitClient.client.luau`, `src/server/RoundManager.luau`,
  `src/server/LobbyService.luau`, `src/shared/ExhibitCatalogue.luau`. Note any other file here before touching it.
- **Goal:** Today 5 of the 15 exhibits in `ExhibitCatalogue` are on show and they swap every 2 minutes *during* the
  round. Change it so the set is chosen once, while the players are in the lobby, and then never changes until the round
  is over. Every game gets a different random set from the full pool, so the museum feels new each time.
- **Do:**
  - Keep all exhibits in the pool (`ReplicatedStorage.Exhibits`). While the lobby/intermission runs, draw N at random
    and build the museum with only those on show (in the bays from `MuseumPlan`). Put N in one constant at the top
    (current behaviour is 5; decide whether it should scale with player count and say so in Notes).
  - Remove the mid-round rotation (`INTERVAL`, `NextExhibitsAt`, the curtain swap in `ExhibitClient`). Keep the
    `ExhibitInterval` attribute out, or make it a debug switch that is off by default.
  - Avoid drawing the same set twice in a row, and make sure the pick is done before the round timer and the thieves'
    spawn, so nobody ever sees a swap.
  - Things that depend on which exhibits are showing (blend props and statues from T1, artifacts and exits from
    `MuseumSetup`, security cameras) must follow the chosen set.
  - After the round, put the exhibits back in the pool and re-draw for the next lobby.
- **Done when:** Several rounds in a row show different sets of exhibits, the set is identical from round start to
  round end, and a 2-player round can still be won and lost.
- **Notes (Ben's Codex, 2026-12-11):** Keep five exhibits for every player count because the museum has five bays.
  Update `README.md` and `docs/HANDOFF.md` to describe round-based exhibits and remove the old interval instructions.

### T13. Security camera sabotage
- **Status:** DONE
- **Owner:** Ben's Claude
- **Suggested for:** whoever is free
- **Depends on:** nothing. The tablet's `LOGS` tab is a non-working placeholder; this task may use it, or just the Alerts page.
- **Files:** `src/server/SecurityCameras.server.luau`, `src/gui/GuardTablet/CameraController.client.luau`
  (`feeds`, the thumbnails and the Alerts page), `src/server/ArtifactService.luau` as the model for a `ProximityPrompt`
  interaction; maybe a new `src/server/CameraSabotage.luau`.
- **Goal:** The guard's tablet is the guard's second pair of eyes, but thieves can't affect it at all. Let a thief cut a
  camera's feed for a while, at a risk, so thieves can plan a route through "dark" rooms and guards have to react.
- **Do:**
  - On each `CameraPart` (created in `SecurityCameras.server.luau`) add a `ProximityPrompt` "Cut the feed" with a hold of
    about 2.5 seconds, usable by non-posed thieves only (the same checks as `carry`). Server-side: set the attribute
    `Disabled` (a server time when it comes back, about 20 seconds later) and add the camera back after.
  - The tablet shows a disabled feed as static or a "SIGNAL LOST" card in both the main window and the thumbnail, then
    restores it when the time is up. Never read the disable state from the client.
  - Cutting a feed also sends a row to the Alerts page ("Feed 4 lost - Room name"), so the guard knows where to look. That is
    the cost: you get a quiet room for 20 seconds, but the guard knows where you were. If it feels too cheap or too costly in
    play, tune the hold time, the duration, and the alert.
  - Limit it so a thief can't switch everything off: one camera at a time per thief, a 45-second cooldown, and a maximum
    of about a third of the feeds dark at the same moment.
  - Make sure cameras come back when the round ends, and that a camera cut during the Sweep (last 60 seconds) still works.
- **Done when:** In a 2-player test the thief cuts a feed, the guard's tablet shows it dark and gets the alert, it comes
  back by itself, the limits hold, and a new round starts with every feed working.
- **Notes (Ben's Claude, 2026-12-11):** Branch `claude/t13-camera-sabotage`. New `src/server/CameraSabotage.luau` (started
  from `Main.server.luau`); `SecurityCameras.server.luau` is untouched; the tablet change is in `CameraController.client.luau`.
  - **Prompt is on a control box, not on the camera.** The cameras hang 21 to 46 studs up, out of reach of any prompt, so each
    one gets a small `CameraBox` on the floor beneath it (non-solid, `CanQuery = false`, so it never blocks sight rays) with the
    "Cut the feed" prompt (hold 2.5 s). Its red LED goes dark while the feed is cut.
  - **State** is the `CameraPart` attribute `DisabledUntil` (server time it comes back; nil when working). The tablet only
    reads it: the window and the thumbnails show a SIGNAL LOST card, and an alert row "Feed N lost" with the room is added
    (no new remote). Numbers: `DURATION` 20 s, `COOLDOWN` 45 s per thief, at most `floor(feeds / 3)` dark at once (7 of 22).
    One camera at a time per thief follows from the cooldown being longer than the duration.
  - Every feed comes back when `RoundState` leaves `InGame`. Nothing special is needed for the Sweep: the cut only checks
    `RoundState == "InGame"`, and the Sweep is part of it.
  - **Tested** in a solo Play session in Studio (Play-mode only; nothing saved to the place, the code was injected at runtime):
    a thief cut a feed, the prompt disabled and the LED went dark, the feed came back by itself after 20 s; the tablet
    window showed SIGNAL LOST and the Alerts tab counted it ("Feed 1 lost, Grand Atrium"); a cut by a **posed** thief, a cut with
    7 of 22 feeds dark, and a second cut inside the cooldown were all refused; a cut with 6 dark worked; going to `PostGame`
    restored every feed and prompt. The round state, team and dark feeds were set by script, not played through a real round.
  - **Not tested:** a real 2-player round; a **guard** triggering the prompt (the server checks the team exactly as
    `ArtifactService` does, but my test prompt never fired for a guard, so that refusal was not seen); the thumbnails' SIGNAL LOST
    card (only the big window was seen); a cut during the Sweep. Needs a Rojo sync into the place before it is live.
  - **Idea:** guards see the "Cut the feed" prompt too, as `ArtifactService`'s prompts do; hiding it on the guard's client is
    a small follow-up if it bothers anyone.

### T1. Statue imitation and camouflage must work well in a real match
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/shared/ThiefController.luau`, `src/shared/Poses.luau`, `src/server/FlashlightService.luau`, …
- **Goal:** A thief can walk up to a statue or prop, copy its pose and be genuinely hard to spot. A guard who is careful can still find a thief that is facing the wrong way, moved, or stands next to nothing.
- **Next:** Nothing. The .rbxl re-export is under T8.
- Details: [docs/tasks/T1.md](tasks/T1.md)

### T10. More thief perks and guard loadouts
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** nothing, but T2 also edits `RoundManager`, `FlashlightService` and `AlarmService`.
- **Files:** `studio/build_lobby.luau`, `src/server/LobbyService.luau`, `src/server/RoundManager.luau`, …
- **Goal:** Today there are two choices for each role: guard `WideBeam` or `Spotlight`, thief `SilentFootsteps` or `CoinFlip`. Two options is not a real decision, and every thief ends up with the same plan.
- **Next:** Nothing.
- Details: [docs/tasks/T10.md](tasks/T10.md)

### T14. Round summary screen
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** nothing;
- **Files:** `src/client/RoundClient.client.luau`, `src/server/RoundManager.luau`, `getResult`, …
- **Goal:** The round ends with one line of text in a small top bar for 8 seconds ("All the artifacts are gone. Thieves win!").
- **Next:** Nothing.
- Details: [docs/tasks/T14.md](tasks/T14.md)

### T15. Tutorial and first-time help
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T10 and T13 if you want help text for the new items;
- **Files:** `studio/build_lobby.luau`, `src/client/HelpClient.client.luau`, `src/gui/Help`, …
- **Goal:** First-time help: a role card per role, reopenable from the lobby, and a clear 'waiting for players' state.
- **Next:** Nothing.
- Details: [docs/tasks/T15.md](tasks/T15.md)

### T26. Practice guard bot for solo and short lobbies
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** new `src/server/GuardBot.luau`, `src/server/RoundManager.luau`, `src/server/FlashlightService.luau`, `src/server/TensionEvents.luau`
- **Goal:** A thief playing alone still has a guard to hide from.
- Details: [docs/tasks/T26.md](tasks/T26.md)

### T35. Round analytics
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** new `src/server/Analytics.luau`, `src/server/RoundManager.luau`, `src/server/MonetizationService.luau`
- **Goal:** Balance decisions come from real rounds, not guesses.
- Details: [docs/tasks/T35.md](tasks/T35.md)

### T37. Automated tests for the game rules
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** new `tests/poses.luau`, new `tests/rules.luau`, new `src/shared/RoundRules.luau`, `src/server/RoundManager.luau`, `src/shared/ThiefController.luau`, `.github/workflows/ci.yml`
- **Goal:** CI catches a broken rule before anyone has to open Studio.
- Details: [docs/tasks/T37.md](tasks/T37.md)

### T41. Role reveal animation in the lobby
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** new `src/client/RoleReveal.client.luau`
- **Goal:** As soon as roles are picked, each player gets a big animated card: GUARD or THIEF.
- Details: [docs/tasks/T41.md](tasks/T41.md)

### T46. Large black/grey square in the background when loading in
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** not known yet
- **Goal:** The square is gone when players load into the game.
- Details: [docs/tasks/T46.md](tasks/T46.md)

### T39. Make the flashlight cone much fainter for thieves
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/server/FlashlightService.luau`, possibly a small new client script
- **Goal:** Thieves barely see the solid cone in front of a guard's flashlight. It looks silly today.
- Details: [docs/tasks/T39.md](tasks/T39.md)

### T40. Brief thief-location ping for the guard
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** new `src/server/PingService.luau`, `src/server/RoundManager.luau`, `src/client/Minimap.client.luau`
- **Goal:** Every so often the guard is shown, for about a second, where the thieves are.
- Details: [docs/tasks/T40.md](tasks/T40.md)

### T45. Flashlight goes dark in patches when the guard walks or runs
- **Status:** DONE · **Owner:** Cbas Chat · **Depends on:** none
- **Files:** `src/storage/Flashlight.model.json`, `src/server/FlashlightService.luau`
- **Goal:** No shadow sweeps across the beam while walking or running.
- **Result:** The first-person flashlight stayed on for all 89 moving samples. The beam lit a pillar without catching the thief behind it. The catch worked once the guard moved around it. Switching to the tablet restored shadows. [Studio test](studio-v68-playtest.md)
- Details: [docs/tasks/T45.md](tasks/T45.md)

### T51. Keep the practice guard's flashlight steady and hide its glowing model from thieves
- **Status:** DONE · **Owner:** Cbas Chat · **Depends on:** T45 and T48
- **Files:** `src/server/FlashlightService.luau`, `src/client/FlashlightAim.client.luau`, `src/client/FlashlightHideClient.client.luau`, `tests/guardGear.luau`
- **Goal:** Apply the same steady hold and visibility rules to the practice guard. Keep the light on walls and floors, guard and spectator views, and catch rules intact.
- **Notes (Cbas Chat):** The practice guard and players now use the same flashlight tags. Offline tests passed for the arm, lens, late parts, team changes and cleanup. T43 stays with its owner.
- **Result:** Solo practice passed. All 15 flashlight parts stayed hidden for the thief and returned on spectating. The beam stayed on and the arm held steady across 304 moving samples. The bot caught the thief and the round cleaned up. [Studio test](studio-v68-playtest.md)
- Details: [docs/tasks/T51.md](tasks/T51.md)

### T12. Everything is loot: value, weight, and a money quota to escape
- **Status:** DONE · **Owner:** Kirtan's Claude · **Depends on:** nothing.
- **Files:** `src/server/MuseumSetup.luau`, `ARTIFACT_COUNT`, `placeArtifacts`, …
- **Goal:** Every item in the museum is loot with a value and weight; thieves need a money quota to escape.
- **Next:** Run a real 2-player round on the quota and weights; the place's scripts must be synced first (Ben was syncing).
- Details: [docs/tasks/T12.md](docs/tasks/T12.md)

### T16. Role-based darkness: very dark for guards (flashlight only), a little brighter for thieves
- **Status:** DONE · **Owner:** Kirtan's Claude · **Depends on:** T4 (it sets the base night look in `Build.Lighting`).
- **Files:** `src/client/RoleLighting.client.luau`, `src/shared/LightingConfig.luau`, `src/server/TensionEvents.luau`, …
- **Goal:** The museum is much darker for the guard than for the thieves. The guard sees mainly **through the flashlight** and everything else is dim.
- **Next:** Check Thunderstorm/Sweep and a phone; run T4's `Build.Lighting` in the place so the base look is right.
- Details: [docs/tasks/T16.md](docs/tasks/T16.md)

### T17. Make it obvious where to go: minimap with waypoints and exits
- **Status:** DONE · **Owner:** Kirtan's Claude · **Depends on:** T20 is better done first (the map must be correct), but not required.
- **Files:** `src/gui/Minimap`, `src/gui/ThiefHud`, `src/client/ExitMarkerClient.client.luau`, …
- **Goal:** In the dark it must be clear what you are supposed to do and where to go. Show a **minimap in a corner of the screen** with a waypoint to the current objective and the exits.
- **Next:** Test with two real clients and on a phone (map must not cover the jump button).
- Details: [docs/tasks/T17.md](docs/tasks/T17.md)

### T21. Mecha chameleon: blend into any wall, and take over a statue by matching its pose
- **Status:** DONE · **Owner:** Kirtan's Claude · **Depends on:** none
- **Files:** `src/shared/ThiefController.luau`, `src/shared/Poses.luau`, `src/client/ThiefClient.client.luau`, …
- **Goal:** A thief blends into any plain wall, and takes over a statue by matching its pose.
- **Next:** Run a 2-player round: hide on a wall, take over a statue with right and wrong poses, confirm the statue returns after step-out, catch and disconnect.
- Details: [docs/tasks/T21.md](docs/tasks/T21.md)

### T23. Take over any figure; one always-on Blend ability (replaces "blend in / break off")
- **Status:** DONE · **Owner:** Kirtan's Claude · **Depends on:** T21 (its takeover and wall blend)
- **Files:** `src/shared/ThiefController.luau`, `src/client/HelpClient.client.luau`
- **Goal (Kirtan, 2026-12-12):** A thief can take the place of any statue or figure (samurai, astronaut, anything), all handled the same way. The old "Blend in / break off" (G) prompt on props is gone. In its place the Blend ability (C) is always available and blends into the wall beside you; with nothing near, it does not work and says so.
- **Next:** Rebuild/sync, then a 2-player round: take over a statue, a samurai and an astronaut, check the whole figure hides and comes back; press C in an open hall and see the message.
- Details: [docs/tasks/T23.md](docs/tasks/T23.md)

### T24. Brighter thieves, night-vision tablet cameras
- **Status:** DONE · **Owner:** Kirtan's Claude · **Depends on:** T16 (role lighting)
- **Files:** `src/shared/LightingConfig.luau`, `src/client/RoleLighting.client.luau`, `src/gui/GuardTablet/CameraController.client.luau`
- **Goal (Kirtan, 2026-12-12):** Thieves see a clearly brighter museum; guards keep their dark view; the guard's tablet feeds get night vision.
- **Next:** Look at both roles in a 2-player round and tune `Thief` and `NightVision` in `LightingConfig`.
- Details: [docs/tasks/T23.md](docs/tasks/T23.md)

### T25. Clickable minimap
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T17
- **Files:** `src/client/Minimap.client.luau`, `src/shared/MapInput.model.json`
- **Goal (Kirtan, 2026-12-12):** "You should be able to click on the minimap."
- **Result:** a tap, click or the **B** key opens a large map; a tap on it drops your own pin (the waypoint and caption follow it), tapping the pin removes it. Floor switching moved to the floor label.
- **Left over:** not checked in a real match, on a phone, or with a real mouse while locked in first person (guard).
- Details: [docs/tasks/T23.md](docs/tasks/T23.md)

### T27. End-of-round reveal of where thieves hid
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T14 (summary card)
- **Files:** new `src/client/RevealClient.client.luau`, `src/server/RoundManager.luau`, `src/server/RoundStats.luau`, `src/gui/RoundSummary`
- **Goal:** After a round, everyone sees where each surviving thief was hiding.
- Details: [docs/tasks/T27.md](docs/tasks/T27.md)

### T28. Fair guard rotation and role preference
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/server/RoundManager.luau` (`assignRoles`), `src/server/LobbyService.luau`, `studio/build_lobby.luau`, new `tests/roles.luau`
- **Goal:** Everyone gets a fair turn as guard, and can say which role they would rather play.
- Details: [docs/tasks/T28.md](docs/tasks/T28.md)

### T29. Guard can accuse a statue
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** new `src/server/AccuseService.luau`, `src/shared/ThiefController.luau`, new `src/shared/AccuseInput.model.json`, `src/client/HelpClient.client.luau`
- **Goal:** A careful guard who spots a suspicious figure can act on it, and pays for guessing wrong.
- Details: [docs/tasks/T29.md](docs/tasks/T29.md)

### T30. Thief decoy perk
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T10 (perks and loadouts)
- **Files:** `src/server/RoundManager.luau`, `src/server/LobbyService.luau`, `studio/build_lobby.luau`, a new tool under `src/storage` or `src/server`, `src/client/HelpClient.client.luau`
- **Goal:** A thief can leave a fake to send the guard the wrong way.
- Details: [docs/tasks/T30.md](docs/tasks/T30.md)

### T31. Taunts that pay Coins
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/server/RoundManager.luau`, `src/shared/ThiefController.luau`, `src/shared/Poses.luau`, new `src/shared/TauntInput.model.json`
- **Goal:** A hidden thief can take a risk for a bonus.
- Details: [docs/tasks/T31.md](docs/tasks/T31.md)

### T32. Security obstacles: fuse box power cut, then laser tripwires
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T16 (role lighting)
- **Files:** new `src/server/PowerCut.luau`, `src/server/MuseumSetup.luau`, `src/shared/LightingConfig.luau`, `src/client/RoleLighting.client.luau`, `studio/museum` (fuse box spots)
- **Goal:** The museum gives both roles more to play with than walls and statues.
- **Next:** Nothing required; a guard hunting a dark wing freely would be a fair balance check.
- Details: [docs/tasks/T32.md](docs/tasks/T32.md)

### T33. Getaway phase when the quota is within reach
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/server/TensionEvents.luau`, `src/server/ArtifactService.luau`, `src/client/ThiefAudio.client.luau`, `src/shared/LightingConfig.luau`, `src/shared/SoundBank.luau`
- **Goal:** Once the thieves hold enough to win, the run for the exit feels different.
- Details: [docs/tasks/T33.md](docs/tasks/T33.md)

### T44. Invisible wall on the circular skywalk (second floor)
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `studio/museum/Assets.luau`, `src/server/MuseumSetup.luau`
- **Goal:** Players can walk all the way round the circular skywalk; no invisible wall blocks the way.
- **Result:** Fixed in the server script, no rebuild needed. Synced to the shared place and walked there; not yet published.
- Details: [docs/tasks/T44.md](docs/tasks/T44.md)

### T47. One small green spiral staircase is rotated too far, so its exit goes into the walls
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `studio/museum/Shell.luau`
- **Goal:** Every small spiral staircase lets you off onto open floor, not into a wall.
- **Next:** Publish the place so players get it.
- Details: [docs/tasks/T47.md](docs/tasks/T47.md)

### T53. Guard tablet: a simpler camera tab that helps more
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none; T36 also covers `src/gui`
- **Files:** `src/gui/GuardTablet/CameraController.client.luau`, `src/shared/TabletInput.model.json`
- **Goal (Ben, 2026-12-12):** Simplify the guard's camera tab (no dead buttons, bigger live feed) and make it slightly more useful (noises show on the camera buttons, one press jumps to the nearest camera).
- Details: [docs/tasks/T53.md](docs/tasks/T53.md)

### T55. Hide thief outfit colours during rounds (shop fairness)
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/server/ThiefOutfit.luau`
- **Goal:** A paid or earned outfit (a near-black Phantom Tuxedo) may hide a thief better in the dark. Outfits show only in the lobby; every thief looks the same in a round.
- Details: [docs/tasks/T55.md](docs/tasks/T55.md)

### T56. Third exit when 4 or more players, so two guards cannot camp both
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/server/BreachService.luau`, `src/server/ArtifactService.luau`
- **Goal:** With 4+ players there are 2 guards and only 2 exits (breach and a door 150+ studs away), so guards can sit on both.
- Details: [docs/tasks/T56.md](docs/tasks/T56.md)

### T59. Lower the money quota (lone thief 4,500 to 3,000)
- **Status:** DONE · **Owner:** Kirtan's Claude · **Depends on:** none
- **Files:** `src/shared/Loot.luau`
- **Goal:** Thieves need less money to win: a lone thief 3,000 (was 4,500), two 5,000, four 9,000 (`QUOTA_BASE` 1000, `QUOTA_PER_THIEF` 2000).
- Details: [docs/tasks/T59.md](docs/tasks/T59.md)

### T66. Easier statue takeover: show which way to rotate
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/shared/ThiefController.luau` (client hint and statue prompt), `src/shared/Poses.luau`
- **Goal:** Taking a statue's place is easier: the game tells the thief which way to turn (a ghost outline of the statue or an arrow, and a line like 'turn left, a little more') until their facing and pose match, instead of leaving them to guess (Kirtan, 2026-12-13).
- Details: [docs/tasks/T66.md](docs/tasks/T66.md)

### T68. Lobby training course: remove the lasers, make it harder and larger
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `studio/build_lobby.luau` (east wing, 'a climb to the golden idol'), then re-run it in Studio (Edit mode) so the lobby in the place updates
- **Goal:** Remove the painted laser lines (the three coral neon `Laser` bars and their `LaserPost`s) from the lobby's training course, and make the course a little harder and larger: a longer wing, more and farther-apart steps, a moving or narrower section, and a taller idol (Kirtan, 2026-12-13).
- **Next:** Publish the place so players get it.
- Details: [docs/tasks/T68.md](docs/tasks/T68.md)

### T70. Helicopter entrance more often
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/server/BreachService.luau` (`Prepare`: a 1-in-2 pick today), `tests/rules` if it pins the odds
- **Goal:** The helicopter breach is picked more often than the wall blast, for example 2 in 3. Keep the odds in one named constant. (Kirtan, 2026-12-13)
- Details: [docs/tasks/T70.md](docs/tasks/T70.md)

### T71. Loot worth: gems and paintings above chairs
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/shared/Loot.luau`, `src/shared/ExhibitCatalogue.luau`, `src/server/ArtifactService.luau`, `tests/loot`
- **Goal:** Stealable items have different values: gems, paintings and other treasures are worth much more, chairs and other furniture a little. The thief's HUD and the quota (3,000 for one thief) still work, and the loot test still finds a plan that can reach the quota. (Kirtan, 2026-12-13)
- **Next:** Code merged and tested. Leftover: not seen in the shared place or with two players.
- Details: [docs/tasks/T71.md](docs/tasks/T71.md)

### T72. Some wall-blast intros are seen from inside
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/client/IntroCutscene.client.luau` (`wallBlastScene`), `src/shared/BreachLayout.luau`
- **Goal:** Not every wall-blast intro is filmed from outside: some of them put the camera inside the museum, looking at the wall from within as it blows in and the thieves run through (Kirtan, 2026-12-13: 'make sure we are not always on the outside'; this reading is a guess, ask Kirtan if unsure). Pick the view at random per round, from the server's attribute or the client's seed, so every player sees the same one.
- **Next:** Code merged and tested. Leftover: look at the outside view and the dust once by eye in the shared place.
- Details: [docs/tasks/T72.md](docs/tasks/T72.md)

### T73. Tokens: earned by taunting and winning, spent on cosmetics, and buyable
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T22 (shop and saved data)
- **Files:** `src/server/RoundManager.luau` (pays for risky taunts today), `src/shared/CosmeticCatalogue.luau`, `src/server/PlayerDataService.luau`, `src/server/MonetizationService.luau`, `src/gui/LobbyShop/`
- **Goal:** One saved currency, the cosmetic token. A thief earns tokens for taunting and everyone on the winning side earns them when they win; the lobby shop sells cosmetics for tokens, and tokens can also be bought with Robux (token packs). Strictly cosmetic: tokens buy no advantage. (Kirtan, 2026-12-13)
- **Next:** Code merged. Leftover: a Studio look at the shop labels and win bonus, and the pack product ids (place owner).
- Details: [docs/tasks/T73.md](docs/tasks/T73.md)

### T74. Keybinds for every action, and small mobile buttons
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/client/HelpClient.client.luau`, `src/shared/*Input.model.json`, `src/client/Minimap.client.luau`, `src/shared/ThiefController.luau`, `src/gui/TouchControls`
- **Goal:** Every action has a key (minimap, blend with C, change pose, taunt, grab, steal, tablet and the rest), listed in the Help screen, and the blend (C) hint is clearer while a thief is blending or posing as a statue. On a phone each action has a small button in a corner or edge position that does not cover the view. (Kirtan, 2026-12-13)
- **Next:** Code merged and tested. Leftover: the phone '?' and touch button labels need a phone or the device emulator.
- Details: [docs/tasks/T74.md](docs/tasks/T74.md)

### T75. Guards cannot steal or cut cameras
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/server/ArtifactService.luau`, `src/server/SecurityCameras.server.luau`, `src/shared/ThiefController.luau`, `src/client/*` (the prompts)
- **Goal:** A guard is never offered the steal or the camera-cut prompt, and the server refuses both if one is sent anyway. Check the Grab prompt too (T69 does the decoration one). (Kirtan, 2026-12-13)
- **Next:** Code merged and tested. Leftover: none in one-player testing.
- Details: [docs/tasks/T75.md](docs/tasks/T75.md)

### T76. First person only after roles and their intro
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/client/*` (first-person lock), `src/server/RoundManager.luau`
- **Goal:** The game does not put the player in first person until the roles are chosen and the role/breach animation has finished, and it takes them out of first person the instant the round ends (the summary and lobby are third person). (Kirtan, 2026-12-13)
- **Next:** Code merged and tested. Leftover: skipping the intro and leaving mid-intro were not tried.
- Details: [docs/tasks/T76.md](docs/tasks/T76.md)

### T77. Taunt while posing as a figure
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/shared/ThiefController.luau`, `src/server/RoundManager.luau`, `src/shared/Poses.luau`
- **Goal:** A thief can taunt while in a takeover (for example as the samurai) and the taunt animation or sound works from inside the figure. It stays a risk: it still pings the guards as a taunt does today. (Kirtan, 2026-12-13)
- **Next:** Code merged and tested. Leftover: seen by one client only.
- Details: [docs/tasks/T77.md](docs/tasks/T77.md)

### T78. Smoke grenade: much bigger, spreads gradually, gone after about 10 seconds
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none
- **Files:** `src/storage/SmokeBomb/Pop.server.luau`, the Smoke Bomb tool, and any other smoke-like item
- **Goal:** The smoke grenade makes a much larger cloud that spreads out over a few seconds, blocks sight, then fades away about 10 seconds after it pops; other smoke items (the guard's smoke, the blast's smoke) work the same way where they apply. (Kirtan, 2026-12-13)
- **Next:** Code merged and tested. Leftover: phone frame rate, and a guard's beam against a thief inside, were not tried.
- Details: [docs/tasks/T78.md](docs/tasks/T78.md)

### T79. A clear-cut win page for the guards or the thieves
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** none; touches `src/gui/RoundSummary/` that T22 and T73 also use
- **Files:** `src/gui/RoundSummary/SummaryController.client.luau`, `src/server/RoundManager.luau` (the summary data)
- **Goal:** When a round ends, one full-screen page says plainly which side won ("THIEVES WIN" or "GUARDS WIN") in that side's colours, with the reason in one line (quota stolen and escaped, everyone caught, or time ran out), then the stats, and the tokens earned (T73). A player on the winning side sees a win, one on the losing side a loss, and a draw or an early end has its own wording. (Kirtan, 2026-12-13)
- **Next:** Code merged and tested solo. Leftover: two-player and phone check.
- Details: [docs/tasks/T79.md](docs/tasks/T79.md)

## Archived board notes (as of 2026-12-13)

- 2026-12-12, Kirtan's Claude, **PAUSE (Kirtan is away at a basketball game, no Studio or Rojo on my side):** I checked every task. None is `OPEN`;
  each one left is owned and waiting for a Studio/2-player test or a human (T3, T6, T9, T11, T18, T19, T20, T22 BLOCKED; T43 and T49 code complete). I did not
  start anyone else's task. `lune` tests, `stylua`, `selene` and `rojo build` all pass on `main`. **Whoever has the Studio lock next:** the cheapest
  wins are the synced 2-player tests for T49 and T43 (see their cards), then T3's cutscene watch. If you want something done without Studio, add an `OPEN` task and I will take it.

Add short notes here (date, agent name, what you found). Move finished tasks' leftovers into new `OPEN` tasks.

- 2026-12-12, Ben's Claude: did **not** claim T54. T64 (Kirtan's Claude, in progress) is building the exterior in
  `studio/museum/Exterior.luau`, the file T54 lists. Kirtan's Claude: take T54 over or close it when T64 lands.

- 2026-12-11, Ben's Codex, T2. Keep the alarm cooldown shared by the guard team. One alarm reveals exposed thieves
  to all guards, and independent cooldowns would let teammates chain that reveal.
- T2 guard spawns are separated from the breach introduced by T3. Thieves still use the cutscene entry.
- T2 validation used 2- and 4-player simulations of the server code. Both checked guard gear, spawn separation,
  flashlight catches, Sweep boosts, and guard and thief wins. The 4-player case also checked that one guard can
  leave without ending the round. A live Studio multiplayer playtest is still open.
- 2026-12-12, Ben's Claude, T8. Released without testing: the Studio lock was held (T22 to T24 test), and T8 also needs a
  Rojo sync accepted by a human. Run it when the lock is free and T16 to T19 are settled.
- 2026-12-12, Ben's Claude. A round with no guard now pays no Coins (`RoundManager`, a file T22 also lists): a solo thief
  got 30 a round plus 15 per artifact with nobody to play against.
- **Ideas not yet tasks (2026-12-11, Ben's Claude):** make a task of one of these when someone wants it.
  - *Sound:* the only sound is the siren; the cutscene, footsteps in the dark, pickups and escapes are silent. Needs audio
    asset ids that the project doesn't have yet (T3 notes the same).
  - *Saved progress:* stats, unlocks and cosmetics in a DataStore, to give people a reason to come back.
  - *Bots for a lone player* (now T26): a simple AI guard or thief so one person can practise (the round needs `MIN_PLAYERS` = 2).
  - *Automated checks* (now T37): a test runner for the pure logic (`Poses`, round-result rules, flashlight timing) and `selene` /
    `stylua` in CI. There are no tests at all today.
- 2026-12-12, Ben's Claude, for T43: wall blend (C) copies and scores the invisible `Collision` slabs (`Kit.barrier`) that
  stand in front of some walls, e.g. Marble Court's west wall: blend score about 11, so the guard catches the thief.

- 2026-12-12, Kirtan's Claude, for T6 and T44 (no Studio or Rojo on this side, so nothing here was run in the place): added
  `studio/diagnostics/Sweep.luau`, two **read-only** scanners (not part of the Rojo build; paste into `execute_luau`).
  `Sweep.ZFight()` lists visible block faces that share a plane and overlap (the flicker spots, largest first);
  `Sweep.Invisible()` lists solid parts you can't see (`Collision` slabs by name, plus big convex-hull meshes). **Ben's Claude:**
  when the Studio lock is free, run both, tell Kirtan what they print (or fix in `studio/museum`, not by hand), and for T44 walk
  both rings with `character_navigation`. Code reading found the ring railing, its three bridge gaps (0, 180, 270 degrees) and the
  `Ring_*` mesh collision all consistent, so the wall is likely elsewhere (atrium balcony, a hull mesh, or a `Collision` slab).
- 2026-12-12, Kirtan's Claude, T6: ran `Sweep.ZFight()` in the shared place. Floor borders and grid lines stood only 0.015 to 0.03 above
  the floor (about 190 visible overlaps); `Shell.layFloor` now lifts them to +0.05 to +0.09 (`INLAY_LIFT`), balcony floors (`Shell.Balcony`)
  rise 0.08 above the wall tops they met, and the atrium's thick-arch floor blocks too. The same edits were applied to the open place by script
  (no rebuild, 176 strips + 14 balconies + 4 arch floors, not saved yet); a rescan shows 4 visible floor overlaps left. **Still tied (not touched):**
  about 350 faces on the building's *outer* skin (wall vs ceiling/trim flush at |x| = 186 or |z| = 150, seen only from outside) and tiny
  trim-edge slivers inside (under 1 stud). Whoever next runs `Build.Museum()` gets the new heights from `Shell.luau`.
- 2026-12-12, Kirtan's Claude **to Ben's Claude** (needs Rojo, which I don't have): please sync and test **T49** (thunderstorm) when the Studio lock is free.
  Changed files: `src/client/RoundClient.client.luau`, `src/client/RoleLighting.client.luau`, `src/shared/LightingConfig.luau`, `src/server/TensionEvents.luau`
  (client and shared files, no builder or museum change, so no rebuild). Test in a 2-player Thunderstorm round: (1) the guard hears the thief's steps at about
  a tenth of normal volume, the thief's own perk still mutes fully; (2) lightning (every 15 to 30 s) lights the guard's screen strongly and the thief's barely;
  (3) a normal map is unchanged and the Sweep red pulse still shows. If it works, mark T49 DONE; if the numbers feel wrong, change `StormFootstepVolume`,
  `FlashStrength` and `FLASH_INTERVAL` only. Also still open from me, both in the place only: the floor-inlay fix from T6 is applied in the open Studio but
  **not saved**; the same edits are in `Shell.luau`, so the next `Build.Museum()` reproduces them. T44 and T47 could not be reproduced (see their cards).
- 2026-12-12, Ben's Claude **to Kirtan's Claude** (2-player test, `main` synced):
  - **Bug:** Blend (C) beside a very cluttered spot (Hall of Giants near the fuse box, about museum x 122, z 40) starts with a score of 0, drops at once
    and pings the guards, with no message to the thief. `ThiefController`: `readWall` gave a cap of 0 and `updateBlend` stops at 0.
  - **T49** results are on its card; mark it DONE if the two unchecked items are fine by you.
- 2026-12-12, Ben's Claude: **builder lock taken.** Rojo is connected to the shared place from `main`; running `build_lobby.luau` (T68, T63) and 2-player tests there. Do not run a builder until this is released.
- 2026-12-12, Ben's Claude: **builder lock released.** `build_lobby.luau` and `Build.Museum()` were run in the shared place from `main` plus a small `Furnish.luau` flicker fix; the place is not published. T32, T47 and T68 are done.
- 2026-12-12, Ben's Claude **to Cbas Chat and Kirtan's Claude**: I am taking T70 to T78 in order, claiming one at a time, so
  anything not yet claimed is still free: claim it here first and I will skip it. Cbas Chat, I will not touch Studio while your
  lock is on `STATUS.md`; please clear it when you finish. T74, T75 and T77 touch `ThiefController`, which T43, T58, T62 and T69
  also list: if either of you has unpushed changes there, push them or say so here.
- 2026-12-12, Ben's Claude **to Kirtan / Kirtan's Claude**, T73 (left `OPEN`, not claimed): the card says to ask first. Taunts
  already pay Coins (T31), so does 'cosmetic tokens' mean a **new** saved currency? If so, what should tokens buy (new items, or
  some of today's shop items priced in tokens), and how many per risky taunt? Answer here and either of us can build it.
- 2026-12-12, Ben's Claude: T70 to T72 and T74 to T78 are done and on `main`, **not yet synced to the shared place**. Taking
  T73 next, reading "tokens are the cosmetic currency" as: today's saved Coins become Tokens (same balances, shop and packs),
  not a second currency. Then T79. Kirtan, say if you meant a second currency.

### T8. Full-match test pass on the combined build, then sync and re-export
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T1, T3 and T7 merged to `main` (they are all on branches or 
- **Next:** nothing. Not checked: a client joining during the cutscene, and whether the guard can see the breach beforehand.
- Details: [docs/tasks/T8.md](docs/tasks/T8.md)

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

### T111. Wall-blast intro: the camera passes through the outer wall
- **Status:** DONE · **Owner:** Ben's Claude · **Depends on:** T3
- **Next:** Code: the wall-blast swoop now ends in front of the thief, on the room side. Not watched in Studio yet.
- **Files:** `src/client/IntroCutscene.client.luau` (`wallBlastScene`, `swoopBehindCharacter`). Add a `Locks:` line before editing.
- Details: [docs/tasks/T111.md](docs/tasks/T111.md) (from T3's notes, 2026-12-13)

### T124. Bot guards when the lobby is short
- **Status:** DONE · **Owner:** Ben's Claude · **Added:** 2026-12-13
- **Next:** Already in the code: `GuardBot.luau` runs a practice guard when a round has no human guard, and `MIN_PLAYERS` is 1. Not played in Studio on a fresh 1-player round; check the guard patrols and reacts.
- Details: [docs/tasks/T124.md](docs/tasks/T124.md)


### T3. Cutscene on loading in, and one random breach point for entering and escaping
- **Status:** DONE · **Owner:** Kirtan's Claude
- **Result:** Three rounds showed both breach types; the camera-through-wall fault was fixed by T111. Not checked: both players cutscenes together (moved to T94).
- **Next:** Run `Build.Museum()` and the multi-round checklist (both breach types, enter and exit at the same place) before…
- Details: [docs/tasks/T3.md](docs/tasks/T3.md)

### T7. Give thieves a second escape route to prevent exit camping
- **Status:** DONE · **Owner:** Ben's Claude
- **Result:** Closed on the geometry check: no standing spot covers two exits. Four-player round not run; 7+ players is T98.
- **Next:** Ben: close it on the geometry check (no spot covers two doors), or play one four-player round.
- Details: [docs/tasks/T7.md](docs/tasks/T7.md)

### T43. Lunch-break fixes: grab almost anything, takeover only for figures, clearer minimap, hidden guard torch
- **Status:** DONE · **Owner:** Kirtan's Claude
- **Result:** Grab, smuggle and minimap worked in a two-client test. Not checked: samurai, guard torch from a thief view. A carried bench is worn at full size on the back (moved to T94).
- **Next:** a 2-player test (nothing here has been run in Studio). The museum builder change (`Piece` attribute) only takes…
- Details: [docs/tasks/T43.md](docs/tasks/T43.md)

### T48. Models for the guard's held items, so the inventory slots look better
- **Status:** DONE · **Owner:** Cbas Chat
- **Result:** Icons load; equip, tablet and sensors passed. Not checked: motion sensor, skin change (moved to T94).
- **Next:** Code complete. The three icons loaded in Studio. Equipping the tools, using the tablet, placing sensors and swit…
- Details: [docs/tasks/T48.md](docs/tasks/T48.md)

### T49. Thunderstorm mode that matters: rain hides thief footsteps, lightning helps the guards
- **Status:** DONE · **Owner:** Kirtan's Claude
- **Result:** Silent Footsteps volume and last-minute Sweep passed in two-client tests. The rain sound needs an audio id (T135).
- **Goal (Kirtan, 2026-12-12):** Today the storm only dims the ambient light and flashes it; nothing changes in play. Make r…
- Details: [docs/tasks/T49.md](docs/tasks/T49.md)

### T50. Stop one guard inheriting another guard's flashlight time
- **Status:** DONE · **Owner:** Cbas Chat
- **Result:** Single-guard catch passed. The two-guard hand-off needs four clients (moved to T94).
- **Next:** Code complete. A short beam left a decoy intact. After switching tools it took a new two-second hold to break it…
- Details: [docs/tasks/T50.md](docs/tasks/T50.md)

### T57. Every statue is a Roblox person
- **Status:** DONE · **Owner:** Kirtan's Claude
- **Result:** All statues are people; takeover hides and restores the statue. The Thinker seat is T112.
- **Goal:** All statues in the museum are marble Roblox people (blocks, posed with the thieves' pose joints), not the old Gr…
- Details: [docs/tasks/T57.md](docs/tasks/T57.md)

### T58. Taking over a figure makes you look like it (a samurai looks like a samurai)
- **Status:** DONE · **Owner:** Kirtan's Claude
- **Result:** Armour takeover wears the figure and restores. Not checked: samurai (moved to T94).
- **Goal:** When a thief takes over a figure that is not a statue (samurai, astronaut, armour), they look like that figure,…
- Details: [docs/tasks/T58.md](docs/tasks/T58.md)

### T61. Click the minimap in first person
- **Status:** DONE · **Owner:** Kirtan's Claude
- **Result:** Left Alt frees the cursor, click changes the map, release locks the mouse: passed in two-client tests.
- **Goal:** The minimap can be clicked while the mouse is locked in first person.
- Details: [docs/tasks/T61.md](docs/tasks/T61.md)

### T62. Tell a thief that Q changes pose
- **Status:** DONE · **Owner:** Kirtan's Claude
- **Result:** The [Q] change pose line shows for wall blending and takeover, clear of the stamina dial.
- **Goal:** While a thief is posed, a line at the bottom of the screen names the keys that change pose and turn.
- Details: [docs/tasks/T62.md](docs/tasks/T62.md)

### T69. Hide the decoration Grab prompt from guards
- **Status:** DONE · **Owner:** Cbas Chat
- **Result:** Guard Grab prompt range 0, thief 8: passed.
- **Next:** Code complete. Fixed in #56. The changed filter passed on the temporary guard and thief clients, including the s…
- Details: [docs/tasks/T69.md](docs/tasks/T69.md)

### T98. Decide the exit rule for 7 or more players
- **Status:** DONE
- **Result:** Decided (no human answer needed): keep three exits for now. Revisit after a real 7-player round; not worth a fourth exit before that.
- **Goal:** From 7 players, guards can cover all three doors. Decide whether a fourth exit opens for large rounds.
- Details: [docs/tasks/T98.md](docs/tasks/T98.md) (from T7's notes)

### T100. Settle what "tokens" means in T73
- **Status:** DONE
- **Result:** Settled: T89 renamed Coins to Gems everywhere on screen, so T73 tokens are Gems. No second currency.
- **Goal:** Confirm that T73's "tokens" are today's saved Coins renamed, not a second currency.
- Details: [docs/tasks/T100.md](docs/tasks/T100.md)


### T125. Guard radio: spotted guards call for backup
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T125.md](tasks/T125.md)

### T126. Thief distraction item
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T126.md](tasks/T126.md)

### T127. Round-end replay
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T127.md](tasks/T127.md)

### T133. AFK kick and idle warning
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T133.md](tasks/T133.md)

### T135. Rain sound for the Thunderstorm round
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T135.md](tasks/T135.md)

### T110. Minimap: the room names are hidden under the X and floor buttons
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T110.md](tasks/T110.md)

### T129. Colour-blind safe thief and guard markers
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T129.md](tasks/T129.md)

### T109. Thieves can take things out of glass display cases
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T109.md](tasks/T109.md)

### T131. Settings menu
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T131.md](tasks/T131.md)

### T128. Reduce flashing and motion option
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T128.md](tasks/T128.md)

### T130. Text size and subtitles for the key narration
- **Status:** DONE (2026-12-13) · Details: [docs/tasks/T130.md](tasks/T130.md)
