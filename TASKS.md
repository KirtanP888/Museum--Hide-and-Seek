# TASKS

Shared task board for everyone working on this game: Kirtan's Claude, Ben's Claude and Ben's Codex (and any human).
Read [README.md](README.md), [docs/HANDOFF.md](docs/HANDOFF.md) and [CLAUDE.md](CLAUDE.md) first.

## HARD RULE: claim a task before you start it

Before you write any code for a task:

1. `git pull` (on `main`) so you see the latest claims.
2. In this file, set the task's **Status** to `IN PROGRESS` and **Owner** to your agent name (`Kirtan's Claude`,
   `Ben's Claude`, `Ben's Codex`, ...).
3. Commit just that change and push it to `main` **right now**, before doing the work.
   Message: `Claim T<n>: <short title>`.
4. If the push is rejected, pull again. If someone else claimed that task in the meantime, **do not take it**: pick
   another one.
5. A task whose Owner is someone else is off limits, even if you think they are slow. Ask the humans first.
6. When done, set Status to `DONE` in the same PR/commit as the work and note anything left over under the task.
   If you give a task up, set it back to `OPEN` and clear the Owner.

Other rules that stop agents colliding:
- Work on a branch and keep to the files your task lists. If you must touch a file another task lists, say so in the
  task's Notes first.
- The museum is rebuilt from `studio/museum` and replaces `Workspace.Museum`. **Change the builder scripts, never hand-edit
  the museum in Studio.** Only one agent at a time should run the builder against the shared place; say so in Notes
  before you do.
- Re-export `studio/MuseumHeist.rbxl` (File > Download a Copy) only when you changed things saved in the place, and
  mention it in the PR.
- Test with 2 players (see HANDOFF section 4). Say in the PR what you actually ran and what you did not.

## Priority order

Gameplay first (T1, T2), then the heist flow (T3), then the look (T4), then layout variety (T5).

## Tasks

### T1. Statue imitation and camouflage must work well in a real match
- **Status:** IN PROGRESS
- **Owner:** Ben's Claude
- **Suggested for:** Kirtan's Claude
- **Files:** `src/shared/ThiefController.luau`, `src/shared/Poses.luau`, `src/server/FlashlightService.luau`,
  `src/client/ThiefClient.client.luau`, `src/gui/BlendScore`
- **Goal:** A thief can walk up to a statue or prop, copy its pose and be genuinely hard to spot. A guard who is
  careful can still find a thief that is facing the wrong way, moved, or stands next to nothing.
- **Do:**
  - Play a 2-player round and check the whole loop: find a prop, pose, hold still, get passed by the guard, un-pose.
  - Poses should match the statues in the museum (check `Poses` against the statues in `blender/grand/statues.py`);
    add or fix poses where the thief clearly doesn't look like the statue.
  - Make the plaster/stone look of a posed thief match the statue it stands beside (colour, material), so it
    camouflages instead of just looking grey.
  - Make sure blend props (`BlendProp` tag, `Facing` attribute) exist next to the statues in every room, not only a few.
  - Check the flashlight rules still feel fair (hold time 0.5s, close range 10 studs) and tune them if a posed thief is
    either never or always caught.
- **Done when:** In a 2-player test a posed thief next to a statue survives a guard walking past, and is caught when they
  move, with a short note of what you tuned.
- **Notes (Ben's Claude, 2026-12-11):** Also touching `studio/museum/Assets.luau` (statue meshes get a `Statue` attribute) and
  one line of `FlashlightService.getExposedThieves` (plaster check becomes the character attribute `Plastered`, because
  the posed look changes from Plaster to Marble). Needs one run of `Build.Museum()` on the shared place for the attribute;
  I will say here before I run it.
- **Result (Ben's Claude, 2026-12-11):** Code is in the PR; the task stays IN PROGRESS until the museum is rebuilt.
  Done: one pose per statue (Venus, Muse, Athlete, Warrior, Orator, Victory, Thinker; the bust uses Standing) taken from
  `blender/grand/statues.py`, a thief starts in the pose of the statue beside them (a plinth counts as its statue),
  and posed thieves wear the statue marble. Tested in Studio: a posed thief survived a guard strafing past at 7 studs for 8 s,
  the same pass caught the un-posed thief and the round ended. Flashlight numbers were not changed. Poses checked by eye:
  Thinker, Orator, Victory; Venus, Muse, Athlete and Warrior were not.
  **Left over:** (1) run `Build.Museum()` so statues get the `Statue` attribute; until then every thief starts as Standing.
  `Assets.loadMeshes` calls `LoadAssetAsync` on the uploaded Statues file, which refused a collaborator's account
  ("not authorized"), so the place owner will run it (agreed with Ben; I have not run it). (2) Re-export `studio/MuseumHeist.rbxl` after that.
  (3) Only the atrium statues were tried with a real second player; a full match with two players walking was not played.

### T2. More than one guard when there are more players
- **Status:** IN PROGRESS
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

### T3. Cutscene on loading in, and one random breach point for entering and escaping
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude
- **Suggested for:** Ben's Claude
- **Files:** new `src/server/BreachService.luau` and `src/client/IntroCutscene.client.luau`, plus `src/server/MuseumSetup.luau`,
  `src/server/RoundManager.luau`, `src/server/ArtifactService.luau` (exits). Note any other file here before touching it.
- **Goal:** Each round starts with a short cutscene, and the way the thieves get in is also the only way out.
- **Do:**
  - Each round, pick one **breach** at random:
    - **Helicopter:** a helicopter smashes through the atrium roof, and ropes drop for the thieves to slide down.
      The rope drop is where they enter, and where they escape at the end (the rope is where they smuggle artifacts out).
    - **Wall blast:** a wall of the museum is blown up. Thieves enter through the hole and use the same hole to escape.
  - Play the matching cutscene on every client when the round starts (skippable, a few seconds, camera on a
    short script, no gameplay input while it plays). The guard should not see where the thieves will enter before
    the round starts.
  - The breach point replaces the two random exits in `MuseumSetup`: thieves spawn at it and `ThiefExit` goes there.
    Keep `ARTIFACTS_TO_WIN` logic working.
  - A rope or a blown wall should not be a gap the guard can use to leave the map, and should not block sight rays
    (see `SeeThrough` collision group in `FlashlightService`).
- **Done when:** Several rounds in a row show both breach types at random, thieves enter and exit at the same place,
  and a round can still be won and lost.
- **Notes (Kirtan's Claude, 2026-12-11):** The code is written; **testing is what is left**, for whoever picks it up.
  Branch `claude/magical-kapitsa-cfd897` (merged with `main` at a4d8355). Set **Status** to `DONE` only after the checklist below.

  **What was built**
  - `src/server/BreachService.luau`: `Prepare(exitSpots)` picks Helicopter or WallBlast at random and says where thieves
    start; `Play(breach, folder)` sets the workspace attributes `BreachType`, `BreachCFrame`, `BreachStartsAt`, waits
    `INTRO_TIME`, then builds the ropes or the hole plus one `ThiefExit` (tagged, so `ArtifactService` adds the prompt).
    Nothing is built before `Play`, so the guard cannot see it early. Built parts are non-solid and `CanQuery = false`.
  - `src/client/IntroCutscene.client.luau`: plays on every client when `BreachStartsAt` changes; scripted camera, letterbox,
    glass shards, helicopter, rope unroll (helicopter) or blast, debris and smoke (wall); Space or the button skips;
    movement keys are sunk while it plays. Everything it draws is local and removed afterwards.
  - `src/shared/BreachLayout.luau` (not in the file list above): `INTRO_TIME` (7s) and rope positions, shared by both sides.
  - `src/server/MuseumSetup.luau`: the two random exits are gone; `Round` now has `Breach`, and `Spawns` (the guard's) leaves
    out spots within 50 studs of the breach.
  - `src/server/RoundManager.luau`: `RoleSelection` is 8s + the intro; `assignSpawns` puts thieves at `round.Breach.Spawns`;
    `runRound` calls `BreachService.Play` for the last `INTRO_TIME` seconds of `RoleSelection`. `ArtifactService` is unchanged.

  **Already checked** (one solo Play session in Studio, `BreachService` driven from the server): both cutscenes play and give
  the camera back; the ropes fan from the oculus through the open well, clear of the dome and centrepiece; the hole, rubble
  and `ThiefExit` prompt are built after the cutscene. That found and fixed two bugs (a `PlayerModule` wait that never returned,
  and a white screen for the first 1.4s).

  **Left to do**
  1. Sync this branch into the place (see `DEBUG.md`: port `34876`, check `projectName` says `MuseumHeist`, read the preview).
     The place's `RoundManager` and `MuseumSetup` are the `main` versions, and its `BreachService` has a test-only
     `ForceBreach` workspace attribute (`"Helicopter"` / `"WallBlast"`) that the repo version lacks; syncing removes it.
  2. Play a 2-player round (HANDOFF section 4). Check: thieves start at the breach and the guard well away from it; the
     cutscene starts for both players together and the round clock does not run during it; Space skips; after it both can
     move; `ARTIFACTS_TO_WIN` still ends the round; a round can be won and lost.
  3. Play several rounds in a row and see both breach types come up. Use `ForceBreach` (before syncing) or play enough rounds.
  4. Helicopter: thieves spawn on the floor under the ropes (north of the atrium platform, the atrium's own `Spawn` spot).
     Check they do not land on the centrepiece and that the `ThiefExit` prompt (distance 10, centre of the ropes) can be
     reached from every rope. Move `ROPES_CENTRE` in `BreachService` if not.
  5. Wall blast: check thieves start inside the room and not inside the wall, for all 10 `Exit` spots (the cutscene camera
     is 52 studs outside the wall, so check it is not inside another building or looking at a corner). Some exits sit near
     wall corners; if the shot looks bad, tune the camera offsets in `wallBlastScene`.
  6. The cutscene's timing and camera positions were only seen in a few frames. Watch it all the way through for both breaches
     and tune the numbers in `IntroCutscene` and `BreachLayout` if it feels too long or the shots miss.
  7. Check with a client that joins during the cutscene (it skips it: `LATE` = 1.5s) and a player who leaves during it.
  8. Re-export `studio/MuseumHeist.rbxl` only if something saved in the place changed (a plain sync does not need it).

  **Known limits / ideas**
  - The wall is **not** really opened (it is builder geometry): a charred plate with rubble marks the hole, and the crater
    is on the inside face only. A real opening needs a builder change in `studio/museum` and a `Build.Museum()` run.
  - The glass and dome are not really broken, and the helicopter exists only in the cutscene.
  - No sounds (no audio asset ids were available).
  - The "EXIT" sign on the wall-blast plate was not seen in screenshots; check it faces into the room.

### T4. Darker museum and a night sky
- **Status:** IN PROGRESS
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

### T5. Pick the exhibits in the lobby, and keep them for the whole round
- **Status:** IN PROGRESS
- **Owner:** Ben's Codex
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

### T6. Fix flickering surfaces (z-fighting) where meshes overlap
- **Status:** IN PROGRESS
- **Owner:** Ben's Codex
- **Suggested for:** whoever is free (rebuilds the museum, so not at the same time as another builder task)
- **Files:** `studio/museum/Shell.luau`, `studio/museum/Furnish.luau`, `studio/museum/Kit.luau`, `studio/museum/Styles.luau`.
  Note any other file here before touching it.
- **Goal:** Where two surfaces sit in the exact same plane (wall against wall, floor against a room's floor, a room
  model's wall against the shell wall) the two meshes compete to be drawn in front and flicker. Find these spots and
  remove the flicker.
- **Do:**
  - Walk the whole museum (both floors, halls, every exhibit room) and list every place that flickers or shows a
    shimmering patch, with a screenshot or the position.
  - Fix each one in the builder, not by hand in Studio. Usual fix: move one of the surfaces a hair back (about
    0.05 to 0.1 studs, enough to stop the tie but invisible to players), shrink or grow a part slightly, or delete the hidden
    duplicate face. Check the move doesn't open a visible gap or a hole the guard's sight rays or players can slip through.
  - Check it from far away and close up, and from the second floor looking down: flicker is worst at a distance.
  - Rebuild with the builder (see HANDOFF section 5) and say in Notes that you did, since it replaces `Workspace.Museum`.
- **Done when:** A walk through every room and hall shows no flickering surfaces, with a short list of what was moved.

### T7. Give thieves a second escape route to prevent exit camping
- **Status:** IN PROGRESS
- **Owner:** Ben's Claude
- **Depends on:** T3's breach and T2's guard scaling. Coordinate with the T3 owner before editing shared files.
- **Likely files:** `src/server/BreachService.luau`, `src/server/MuseumSetup.luau`, `src/server/ArtifactService.luau`,
  `src/shared/MuseumPlan.luau`. Note any other file here before touching it.
- **Goal:** A guard can watch one exit, but a thief carrying an artifact has a viable route out elsewhere.
  Guards can still win by intercepting thieves on the way.
- **Suggested first pass:** Keep T3's breach as the entry and primary escape. Open a second escape point across
  the museum, with a separate approach and no shared doorway or flashlight sightline. Make both routes readable
  to thieves during play, and let either count toward the same artifact goal.
- **If camping still works in larger rounds:** Try a third exit when there are multiple guards. If three permanent
  exits make defense too hard, open the third only after a stretch with no successful deliveries and tell thieves
  where it opened. If one guard can see two exits from the same position, add cover or turn one approach around a corner.
- **Done when:** With two players, a guard stays at the breach and a thief can deliver an artifact through the other
  route, with enough travel time for a guard who changes position to intercept. Repeat with four players and two
  guards to check whether they can shut down every route by staying put. Confirm all open exits count artifacts and
  that both teams can still win.
- **Notes (Ben's Claude, 2026-12-11):** Branch `claude/t7-second-exit`, built **on top of T3's branch**
  `claude/magical-kapitsa-cfd897` (merged in, so it must land after T3). Touches `src/server/BreachService.luau`
  (T3's file) and adds `src/client/ExitMarkerClient.client.luau`; `MuseumSetup` and `ArtifactService` are untouched
  (`ArtifactService` already turns every `ThiefExit` tag into an exit that counts toward the same goal).

  **Built (first pass, two routes):** `BreachService.Prepare` also picks `Breach.Escape`, an `Exit` spot at least 150 studs
  from the breach, preferring one with no sightline to it (a ray from 4 studs up at the breach to just inside the exit hits
  museum geometry). `Play` builds a solid green door with an EXIT sign there, tagged `ThiefExit`, at the same moment as the
  breach. `ExitMarkerClient` shows thieves (not the guard) every `ThiefExit` through walls, with its distance.

  **Checked:** in Studio (Edit mode, read-only, on the real museum) every possible breach (helicopter and each of the 10 wall
  spots) has 6 to 9 candidates 150+ studs away and at least 6 of them out of sight. `stylua` and `selene` pass.

  **Not done / not tested:** no 2-player or 4-player round was played, so "a guard at the breach cannot stop a delivery
  through the other door", the travel time to intercept, and both teams still being able to win are **unchecked**. The code
  was not synced into the place. 150 studs and the marker look are guesses to tune. The third exit for several guards
  (needs T2's guard count) is **not built**; try it only if a 4-player test shows camping still works. The door is a solid
  part in the outer wall at the exit spot (as the old exits were), not a hole.

## Notes and follow-ups

Add short notes here (date, agent name, what you found). Move finished tasks' leftovers into new `OPEN` tasks.
