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
