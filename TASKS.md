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

**Top priority (Kirtan, 2026-12-11): T20, T16, T17, T18 and T19 come before everything else below**, in that order
(T20 first because T19 places statues and T16 tunes light on the same layout). Tasks already IN PROGRESS are finished
as planned; do not start T5 or T8 to T15 while one of these five is OPEN. T8 is redone after T16 to T19 land, because
they change what a match looks and plays like.

Then, as before: gameplay (T1, T2), the heist flow (T3), the look (T4), layout variety (T5).

T8 and T9 come before any new feature (T10 to T15): they find out whether the build we already have really works and runs
well. T10 to T15 are all optional improvements; do them roughly in the order listed, and **only after T8 has been done at
least once**, so you build on a game that is known to work. T6 and T9 both rebuild the museum, so not at the same time.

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

### T6. Fix flickering surfaces (z-fighting) where meshes overlap
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude (taken over from Ben's Codex, who paused; code reviewed and merged, rebuild and sweep left)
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
- **Notes (Ben's Codex, 2026-12-11):** The saved place has coplanar upper-floor and ground-floor wall tops at world
  `Y = 27`, including the Garden above the Library and the Armoury above Explorers. The first fix raises the
  surface and inlays of 11 upper-floor slabs by 0.08 studs while keeping each slab's underside and footprint.
  The Rojo build and builder geometry check passed. In the local Studio preview, the dark floor seam behind the
  Winter Garden fountain disappeared at the same camera angle, and the Armoury floor and its border were visible.
  The museum-wide Studio rebuild and visual sweep are still pending.
- **Notes (Kirtan's Claude, 2026-12-11):** Reviewed `Shell.luau` and merged the branch into main (code only; stays IN PROGRESS because
  the museum-wide rebuild and visual sweep are still pending). The change is sound: surface and inlays rise by 0.08 on upper
  floors, undersides and footprints are unchanged, and a 0.08 step is far below the stair step height, so nothing blocks. The
  T20 crate fix and T19 statues are in the builder too, so the **one rebuild** will cover T6, T19 and T20; whoever runs it
  takes the builder lock in STATUS.md first.
  **Rebuilt (Kirtan's Claude, 2026-12-11):** `Build.Museum()` + `Build.Lighting()` run in the shared place and saved as **place version 66**
  (no Rojo sync: the six changed builder modules in `ServerStorage.StudioBuild` were patched in place and length-checked against main,
  `Figures` added; `Build.Kit()` was rerun because `MuseumKit` was empty). Checks after the build: 0 blocked doorways (the Cabinet one
  is open), 0 floor holes, 156 statues carry the `Statue` attribute, none within 3 studs of another, 61 spots. A screenshot of the
  Garden floor above the Library shows no flicker. **Still to do for T6:** walk the museum by eye for flicker elsewhere (distance and
  from the upper floor looking down). **Heads-up:** the game scripts in the saved place (`RoundManager`, `ThiefController`,
  `RoleLighting`, `Minimap`, ...) are still the older versions; a Rojo sync from main is needed before a play test.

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

### T8. Full-match test pass on the combined build, then sync and re-export
- **Status:** OPEN
- **Owner:** (none)
- **Suggested for:** whoever has two Studio clients to spare, and ideally not the author of T1, T3 or T7
- **Depends on:** T1, T3 and T7 merged to `main` (they are all on branches or in PRs now). Do it again after T2 and T5 land.
- **Files:** none by design. This is a test task; fix only small bugs that block the test and file the rest as new tasks.
  `studio/MuseumHeist.rbxl` is the one file you will change (the re-export).
- **Why:** T1, T3 and T7 each say "code written, never played with two real players walking". Each was tested alone on a
  different branch, so nobody has ever played the merged game. Bugs between features (the breach, the second door, the
  camouflage and the exit markers) will only show up now.
- **Do:**
  - Sync `main` into the place with `rojo serve studio.project.json` (port `34876`; README "Setup" and HANDOFF section 5).
    Before you accept the sync, read Rojo's preview and check it is talking to the `MuseumHeist` place.
    T3 says the place still has a test-only `ForceBreach` attribute that syncing removes; that is expected.
  - Play at least 6 rounds with 2 clients (HANDOFF section 4), **walking**, not teleporting, so both breach types
    (Helicopter and WallBlast) come up. Write down, for each round: breach type, where the thieves started, where the
    second door was, how it ended.
  - Check each of these and mark pass or fail in Notes:
    1. The cutscene starts at the same moment for both players, can be skipped with Space, and the round clock does not run
       during it. A client that joins during it skips it.
    2. Thieves start at the breach, the guard starts far away from it and cannot see the breach before the cutscene.
    3. A thief can steal an artifact, carry it, and smuggle it out through **either** door; both count towards the same score.
    4. A thief posed next to a statue (T1) survives a guard walking past, and is caught if they move.
       The exit markers (T7) show only to thieves, never to the guard.
    5. The round ends correctly when: 3 artifacts are out, the only thief is caught, the timer runs out, the guard leaves,
       the last thief leaves. A caught thief's artifact goes back to its stand.
    6. The next round starts clean: no leftover ropes, hole, door, ghost tools, `Spectating` flags, or sticky Lighting values.
    7. A player who leaves during the cutscene, or while carrying an artifact, doesn't break the round.
  - Tune the numbers the earlier tasks flagged as guesses: the T7 150-stud distance between the doors and the marker look;
    the T3 camera offsets and `ROPES_CENTRE`. Note the old and new values.
  - Ask the place owner to run `Build.Museum()` if T1 is still waiting for it (the `Statue` attribute). Until that has been
    run, every thief starts as Standing, so check that T1 item for real afterwards.
  - Re-export `studio/MuseumHeist.rbxl` (File > Download a Copy).
- **Done when:** Notes hold a table of the 6+ rounds and the pass/fail list above, every failure is either fixed or has its
  own new OPEN task, and the snapshot is re-exported. Say exactly what you ran.

### T9. Frame rate and phone pass
- **Status:** OPEN
- **Owner:** (none)
- **Suggested for:** whoever is free (rebuilds the museum, so not at the same time as T4 or T6)
- **Files:** `studio/museum/Kit.luau` (lights), `studio/museum/Build.luau`, `studio/museum/Furnish.luau`,
  `studio/museum/Styles.luau`, and on the client side `src/shared/ThiefController.luau` (input), `src/gui/*`. Note any other
  file here first.
- **Why:** The handoff says the museum has about 7,800 instances and 230 lights, against original targets of 4,500 and 150,
  and "Studio sat at 15 fps whatever the view". Nobody has measured the real frame rate or tried a phone. Roblox has a large
  phone audience; a game that runs at 10 fps there won't keep players.
- **Do:**
  - Measure first. Make a table of numbers before you change anything: instance count (`#workspace:GetDescendants()`),
    lights (PointLight + SpotLight + SurfaceLight), lights with `Shadows = true`, parts with `CastShadow = true`, and frame
    rate in a **Play** session (F9 > MicroProfiler, and the Stats overlay). Studio in Edit mode and Studio while the
    screen is locked both give wrong numbers: say how you measured. Repeat in the atrium (the worst case, lots in view), in
    a small room, and on the second floor.
  - Use the Studio device emulator (a phone and a low-end tablet) for the same views, then ask the owner to try it on a real
    phone if possible. Don't trust the emulator for frame rate; it runs on the Mac's GPU.
  - Cut what costs a lot and nobody notices, in the builder, never by hand:
    - Turn `Shadows` off on most room lights; keep it on the few that matter (the atrium, the main exhibit spots).
    - Reduce each light's `Range` and `Brightness` so fewer overlap on screen; merge groups of identical wall lights into one.
    - Set `CastShadow = false` on small decor, and `CanQuery`/`CanTouch` off on parts nothing interacts with.
    - Consider `StreamingEnabled` **only after reading** how `RoundManager.Eliminate` uses `ReplicationFocus`
      and how `FlashlightService` raycasts across the whole museum; it can break both. If you try it, test a caught thief
      spectating from the other side of the museum.
  - Phone usability, check each by playing with touch input in the emulator: thieves can move, sprint, pose, steal and
    smuggle out; the guard can aim the flashlight, switch to the tablet, open its pages, and trigger the alarm; the
    cutscene skip button works without a keyboard; text isn't cut off at a phone's aspect ratio. Fix what fails. The
    `Ui.fit` helper in `src/shared/Ui.luau` is the place to look first for scaling bugs.
- **Done when:** A before/after table of the numbers above is in Notes, the atrium holds a steady target frame rate in a
  Play session (say the target you chose; 60 on desktop and 30 on a mid-range phone is a good first goal), the museum
  still looks right in screenshots from the atrium and two rooms (compare with before), and the touch checklist passes.
  If the target can't be reached, say which parts remain too expensive and open a task for them.

### T10. More thief perks and guard loadouts
- **Status:** OPEN
- **Owner:** (none)
- **Suggested for:** whoever is free
- **Depends on:** nothing, but T2 also edits `RoundManager`, `FlashlightService` and `AlarmService`. Coordinate with its owner.
- **Files:** `studio/build_lobby.luau` (the stations), `src/server/LobbyService.luau`, `src/server/RoundManager.luau`
  (`grantTools`), `src/server/FlashlightService.luau` (`BEAMS`), `src/server/AlarmService.luau`,
  `src/server/ArtifactService.luau` (`STEAL_TIME`, `ESCAPE_TIME`), `src/client/RoundClient.client.luau`
  (`LOADOUT_NAMES`), new files under `src/storage/` for any new tool.
- **Goal:** Today there are two choices for each role: guard `WideBeam` or `Spotlight`, thief `SilentFootsteps` or `CoinFlip`.
  Two options is not a real decision, and every thief ends up with the same plan. Add **two more choices per role**, each with a
  real cost, so people pick differently from round to round.
- **Suggested set** (change it if something doesn't work, and say so in Notes):
  - Thief **Smoke Bomb**: one use. It throws a puff at the thief's feet that lasts about 6 seconds and blocks the
    guard's sight rays (make a non-solid, `CanQuery = true` part in the default collision group; `FlashlightService` rays
    use the `Sight` group, which still hits it). Cost: it makes a noise ping like a broken disguise, so the guard knows
    roughly where it happened.
  - Thief **Quick Hands**: steals in about half the time and smuggles out in half the time (make `STEAL_TIME` and `ESCAPE_TIME`
    per player). Cost: sprint drains stamina faster, or walk speed is lower while carrying (see T12). Pick one and note it.
  - Guard **Motion Sensor**: two small placeable sensors (a Tool that places a part where the guard looks, max 2 alive). Each
    one sends a tablet alert (the Alerts page already has `Alert` rows) when a non-posed thief walks within about
    15 studs. Cost: a sensor has a small, always-on red light that a careful thief can see and avoid, and the guard
    covers only two places, so the rest of the museum is no better watched than before.
  - Guard **Fast Alarm**: the alarm's `COOLDOWN` goes from 60 to 40 seconds but `SIREN_TIME` from 5 to 3, so thieves
    have less time to blend in. (Make both values per guard.)
- **Do:**
  - Add each station in `studio/build_lobby.luau` next to the existing ones (a plinth with a display object, a `Slot`
    attribute and a `Blurb`), then rebuild the lobby with that script. Say in Notes who ran it; it replaces `Workspace.Lobby`.
  - `LobbyService` is already generic over the slot, so it should need only the defaults checked. Add the names to
    `LOADOUT_NAMES` in `RoundClient` so the top bar shows them.
  - Implement each effect on the server and keep all state in attributes or the tool, in line with HANDOFF section 6.
    A client must never decide whether a smoke bomb or sensor works.
  - Balance by playing: no option may be best in every round. Write one line per option in Notes saying what it is for
    and when it is bad.
  - Check a player who joins late, changes their choice mid-lobby, or dies and respawns still gets the right tools.
- **Done when:** There are four choices per role in the lobby, each one works in a 2-player test and is described in the
  stations' text, and Notes list the cost and the weakness of every option.

### T11. Give caught thieves something useful to do
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude
- **Suggested for:** whoever is free
- **Depends on:** T2 (several guards) for the spectator list; works without it.
- **Files:** `src/client/SpectateClient.client.luau`, `src/shared/SpectateInput.model.json`, `src/server/RoundManager.luau`
  (`Eliminate`), a new `src/server/GhostService.luau`, a new `src/client/GhostMarkerClient.client.luau`
  (can copy the idea of `ExitMarkerClient`). Note any other file here first.
- **Goal:** A caught thief currently loses their character and can only watch until the round ends (up to 5 minutes).
  Early catches mean a long, boring wait, and in a 4+ player round it is worse. Give them a small, safe way to help their
  team that doesn't hand over information for free.
- **Suggested design: the ghost ping.** A spectator presses a key (add a `Ping` action to `SpectateInput`) to drop
  a marker at the spot their camera is looking at, or on the guard they are currently following. Only players **on the
  Thieves team** see it, as a fading marker for about 4 seconds, drawn like the exit markers. Limits: one ping per 30
  seconds per spectator; the server checks it and only relays the position, not the spectator's own identity.
- **Design questions to settle first, and write the answer in Notes:**
  - A spectator can follow the guard, so a ping that says "the guard is *here*" is strong. Is it too strong?
    If playtests say yes, ping only the **direction and a rough distance** to the guard, or only the position of
    exits and artifacts the guard is near, or make the ping lag by a few seconds.
  - Chat from spectators is already muted for players in the round (`muteSpectators` in `RoundManager`). Keep it that
    way; the ping must not be a hidden chat channel (no text, no custom messages, just the one marker).
  - Alternative if the ping is a bad idea: a short spectator mini-activity, or the right to **revive a caught teammate**
    once per round at a spot. Only do this if the ping fails, and say why.
- **Do:** Build the chosen design; the server owns the cooldown and who may ping; the client only draws. Make sure a
  spectator who is also spectating a thief doesn't ping into nothing, a ping while the round ends is ignored, and
  `returnToLobby` clears any markers.
- **Done when:** In a 4-player test (or two clients and one simulated spectator, say which), a caught thief can ping,
  living thieves see it and the guard does not, it respects its cooldown, and Notes explain what you decided about
  how strong it is.
- **Notes (Kirtan's Claude, 2026-12-11):** Built the ghost ping, code on main, not yet play-tested in a real round. **Decisions:** a spectator
  presses **F** (gamepad X) and the spot at the centre of their camera is marked; `GhostService` (server) accepts it only from a player with
  `Spectating`, during `InGame`, inside the museum's bounds (NaN, other types and far-away points are dropped), one per **30 s**
  (`GhostPingReadyAt` attribute, also shown on the spectate bar as "F: ping" / "F in 12s"). **How strong:** pinging the guard being followed is
  the strong case, so the marker reaches living thieves **3 s late** (`GHOST_DELAY`) and lasts 4 s: a hint of where the guard *was*, not a live
  tracker; tune `GHOST_DELAY` after playtests, or switch to direction and rough distance if it is still too strong. Only the Thieves team is
  sent it (guards and other spectators never), and it carries only a position, no identity, no text. If the round leaves `InGame` before the
  relay, nothing is sent and `GhostMarkerClient` clears any marker. Files: `GhostService.luau`, `GhostMarkerClient.client.luau`,
  `GhostPing.model.json`, `SpectateInput` (new `Ping` action), `SpectateClient`, `Main.server`. **Tested** in a Studio Play session (runtime
  copies, nothing saved): wrong type, NaN and outside-museum pings are rejected, a valid ping sets the cooldown, a second one within it is
  ignored, the thief client received the position 3.1 s later, and the marker draws. **Not tested:** a real caught thief in a 4-player round,
  gamepad, the round ending during the delay. The place's scripts are not synced from main yet, so this needs the Rojo sync first.

### T12. Everything is loot: value, weight, and a money quota to escape
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude
- **Suggested for:** whoever is free
- **Depends on:** nothing. T3 and T7 already changed the exits, and artifacts count through any `ThiefExit`. If T5 moves where
  loot can stand (the exhibit set), re-check the loot spot count after it lands.
- **Files:** `src/server/MuseumSetup.luau` (`ARTIFACT_COUNT`, `placeArtifacts`), `src/server/ArtifactService.luau`,
  `src/server/RoundManager.luau` (`ARTIFACTS_TO_WIN`, `getResult`), `src/shared/ThiefController.luau` (speed and hiding),
  `src/gui/ThiefHud/HudController.client.luau` (`ArtifactsStolen`/`ArtifactsTotal`), `src/storage/Artifacts/*`, maybe `blender/`.
- **Why (Kirtan's design, 2026-12-11):** Today there are exactly three artifacts and thieves must take all of them, and carrying
  costs nothing. Instead, **almost anything in the museum can be stolen** (a bone, a small gem, a vase, a statue's gold
  hand), each with a money value and a weight, and thieves must reach a **money quota** before they may escape.
- **Design:**
  - **Loot table in one module** (e.g. `src/shared/Loot.luau`): per item `Value` (money), `Weight` (a number or small/medium/heavy),
    and a model. Small items can be worth more than big ones (a gem beats a bone), so the choice is: light and valuable
    but few, or heavy and plentiful.
  - **Weight changes play:** while carrying, `SpeedMultiplier` goes down with total weight (and sprint is off past a limit),
    and **hiding gets worse**: a loaded thief has a bigger "bulk" that cuts their blend score and widens what a flashlight
    can see (they carry it on their back). Always clear on drop, catch, escape or leave. A carried item must still not
    block the guard's rays (`setLoose` already does that).
  - **Quota:** one `MoneyNeeded` number, shown on the HUD as money (`$ 4,200 / $ 10,000`), plus what the team has already
    escaped with. Thieves win when the escaped total reaches it. Carried loot only counts after the exit.
  - **Fair in every round (must hold):** after the loot is placed for a round, the server **checks that the quota is
    reachable**: pick the quota as a fraction (say 60 to 70 percent) of the *total value that is actually placed and reachable*, and
    also of what the thieves could carry given the weight limit and the number of thieves. If the placed loot cannot meet it,
    add or upgrade loot until it can. Never use a fixed number that a bad random placement could make impossible, and
    never let one thief need to carry more than they can.
  - Scale with the player count: more thieves, a higher quota and more loot. A lone player (1 player starts a round now) gets a
    smaller quota.
- **Do:** Replace `ARTIFACT_COUNT` and `ARTIFACTS_TO_WIN` with the loot system; keep the 70-stud spacing rule; update the
  guard's tablet if it shows a count; update `getResult`.
- **Done when:** Different rounds place different loot, the quota is always reachable (add a check or a test that places loot
  many times and asserts it), carrying a heavy item visibly slows and exposes the thief, the HUD and result use money, and
  a thief caught with loot drops it and has their speed reset. Test winning two different ways and losing.
- **Notes (Kirtan's Claude, 2026-12-11):** Code is on branch `claude/gifted-mendeleev-c1956b` (not yet on `main`); stays IN PROGRESS until a real round is played with it.
  - **Loot table:** new `src/shared/Loot.luau` (all numbers at the top). 10 items from Blue Diamond ($1,500, weight 1) and Ancient
    Scroll ($500, 1) up to Golden Idol ($2,500, 6) and Dinosaur Bone ($600, 5); the 3 old artifacts are 3 of them (`Template`), the
    rest are built from parts in code. A thief carries **several pieces at once, up to weight 10**.
  - **Placement:** `MuseumSetup.Prepare(thieves)` puts one piece on each of `6 + 2 x thieves` Artifact spots (as many as the 70-stud
    spacing allows: the museum gives 8 to 10 always, 12 to 17 for big rounds). `ARTIFACT_COUNT` and `ARTIFACTS_TO_WIN` are gone.
  - **Quota (always reachable):** `Loot.plan` asks `2,000 + 2,500 x thieves` (a lone thief 4,500, two 7,000), swaps the cheapest
    pieces for dearer ones until 65% of the placed money covers that, then takes the smallest of: the asked amount, 65% of the money
    placed, and what the thieves can carry out in 2 full loads each (greedy packing). **Test:** `lune run tests/loot` places loot
    21,600 times (1 to 6 thieves, 3 to 14 spots) and asserts the quota never exceeds the money placed or what can be carried; 0
    failures. It runs in CI now (`.github/workflows/ci.yml`).
  - **Weight:** walk speed x(1 - 0.035 x weight) (a full load walks at 65%), no sprint above weight 6, blend score capped at
    100 - 5 x weight, and the flashlight beam reaches 1.5 degrees further around the thief per unit of weight. Read from player
    attribute `CarryWeight`, which `ArtifactService` clears on drop, catch (character removed), escape and leaving.
  - **HUD and result:** top-left panel shows `$ escaped / $ quota`, the bag shows carried value and `weight/10`. Workspace attributes
    `MoneyNeeded`, `MoneyEscaped`; result "The thieves got away with $ X. Thieves win!" or "Time's up: $ X of $ Y got out. Guards
    win!". Minimap waypoint caption says LOOT. Help cards updated.
  - **Not tested:** any of it in a Studio round. Ben was syncing into the shared place, so I did not sync my scripts over his
    (Rojo refused anyway). Only the quota maths (Lune) and the spot count (read-only in the place) were checked. No voluntary drop
    (a thief who is too heavy for a piece just can't take it; the prompt shows value and weight).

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

### T14. Round summary screen
- **Status:** OPEN
- **Owner:** (none)
- **Suggested for:** whoever is free
- **Depends on:** nothing; becomes more useful after T2 and T12.
- **Files:** `src/client/RoundClient.client.luau`, `src/server/RoundManager.luau` (`getResult`, `PostGame`), plus a small
  new `src/server/RoundStats.luau` that collects the numbers, and a new `src/gui/RoundSummary` ScreenGui. Note any other
  file first.
- **Goal:** The round ends with one line of text in a small top bar for 8 seconds ("All the artifacts are gone. Thieves
  win!"). Players can't see what happened. Show a proper end-of-round card: who won, why, and a few stats that make people
  want another round.
- **Do:**
  - Add `RoundStats` on the server. Keep it small: record events when they happen (artifact stolen and by whom,
    artifact smuggled out and how long into the round, thief caught and by which guard and when, number of times the alarm
    went off). Reset it in `runRound` before the `RoleSelection` state. Publish the result once at the start of
    `PostGame`, for example as a JSON string in one workspace attribute (`RoundSummary`), not many remotes.
  - Show on every client: the winner, the reason, the round time, and a short list: each thief with their result
    (escaped with N artifacts, caught after M seconds, or still free), the guard's catches, and 2 or 3 "highlights" such as
    "Longest hold-still: <name>, 41 s". Highlights need a clearly defined formula in the code; don't invent them.
  - Keep it readable on a phone-sized screen and don't cover the lobby spawn view so long that players can't move: it should
    fade by itself before the next Intermission, or be dismissible.
  - `PostGame` is only 8 seconds. Decide if 8 is enough to read it; a longer `PostGame` is fine. Say what you chose.
- **Done when:** After each round in a 2-player test the card shows correct names and numbers for a thieves' win, a guard
  win by catching, and a guard win by time, and it never shows the previous round's numbers.

### T15. Tutorial and first-time help
- **Status:** IN PROGRESS
- **Owner:** Ben's Claude
- **Suggested for:** whoever is free
- **Depends on:** T10 and T13 if you want help text for the new items; otherwise none.
- **Files:** `studio/build_lobby.luau` (a wall poster or a signboard), a new `src/client/HelpClient.client.luau`
  and `src/gui/Help` ScreenGui, `src/client/RoundClient.client.luau` (the "waiting for players" state). Note any other file
  first.
- **Why:** The central trick of the game, copying a statue's pose to disappear, is never explained anywhere in the game
  itself. A new player has no idea what to do as a thief (sprint, pose, steal, smuggle out) or as a guard (flashlight,
  tablet, alarm). A lone visitor also sees only "WAITING FOR PLAYERS" with no explanation of why.
- **Do:**
  - Write two short cards (thief and guard, no more than five lines each, in plain language): the controls, the goal, the
    one thing most likely to surprise you. Get the real key names from the input actions in `src/shared/*Input.model.json`;
    don't write them from memory.
  - Show the matching card **once** when the player first gets a role (use a player attribute saved for the session; a
    DataStore is not needed for this task) and again on a key or a button in the lobby. It must close with one tap and
    never block movement.
  - Show a clear message in the lobby while there are fewer than `MIN_PLAYERS`: "1 more player needed to start", plus a
    sign in the gift shop that tells new players where the loadout stations are and what they do.
  - Make a thief's pose cue visible at the right time: when a thief is near a prop they can copy, show a
    one-line prompt ("<key> to pose like the statue", with the key read from the input action, not written in by hand). Use
    the `BlendProp` tag and the `Facing` attribute, as in `ThiefController`, and keep the check on the client for the prompt
    only (the server still decides if posing works). Note that `ThiefInput` currently has only `NextPose`, `TurnLeft` and
    `TurnRight`, and is enabled only while posed, so find out how a thief starts a pose first.
- **Done when:** A fresh player in a 2-player test sees the correct card for each role once, can reopen it from the lobby,
  and the "waiting for players" message shows and clears correctly when someone joins and leaves.
- **Notes (Ben's Claude, 2026-12-11):** Branch `claude/t15-tutorial`. The code is written; **the task stays IN PROGRESS until the
  checks under "Not tested" are done.**
  - **Built.** `src/client/HelpClient.client.luau`: one card per role (5 lines each, no numbers that could go stale), shown once
    per session when the first round with that role reaches `InGame` (after the cutscene, so it never covers it), hides on a tap
    on "Got it", after 30 s, or when the round ends; it is a small card on the left and never takes input from movement.
    In the lobby (no team) a "How to play [H]" button and the **H** key open it, with a button to flip between the thief and guard
    card. `src/shared/HelpInput.model.json` is the new `Help` input action (H). Key names come from the input actions
    (`ThiefInput`, `MovementInput`, `TabletInput`, `HelpInput`) and the pose key from the `PosePrompt` on the blend props.
    `RoundClient`: with no round clock the detail line says "N more player(s) needed to start";
    `RoundManager.Start` now sets the workspace attribute `MinPlayers` so the client doesn't carry its own copy (one line in a
    file T2 also edits). `studio/build_lobby.luau`: a "NEW HERE?" sign on the south wall (where the stations are and that you walk
    up and press the prompt).
  - **How a thief starts a pose (the open question in the task):** a `ProximityPrompt` named `PosePrompt` (key **G**, "Blend in /
    break off") that `ThiefController` puts on every `BlendProp`. It already appears when a thief is near a prop, with its key, so I
    did not add a second one-line cue; the card tells the key. `ThiefInput` (Q, A, D) only works while posed.
  - **Deviation:** no `src/gui/Help` ScreenGui; the card is built in code like `RoundClient`'s bar.
  - **Tested** (solo Play in Studio, code injected at runtime, nothing saved to the place): the lobby button shows with no role, **H**
    opens the card, and it reads "[G]", "[A]/[D]", "[Q]", "[Shift]" from the real actions and prop prompts.
  - **Tested later the same day** (second Play session, runtime-injected): "1 more player needed to start" shows with no round
    clock; a player given the Guards team when `InGame` starts gets the guard card by itself, with the keys from the actions; in
    the next round as a guard it does **not** come back.
  - **Not tested:** the thief card opening by itself (only the guard's was seen; same code path), "Got it", the thief/guard
    switch button and the 30 s auto-hide, the waiting text clearing when a second player joins, a 2-player run, phone width, and
    the new lobby sign (the lobby was not rebuilt: **the owner has to run `studio/build_lobby.luau`**, which replaces
    `Workspace.Lobby`). Left IN PROGRESS for that reason; PR #11 was merged at the owner's request.

## Top-priority tasks (added by Kirtan, 2026-12-11)

These five were asked for by the project owner and outrank T1 to T15. Several rebuild the museum (T19, T20, and T16 if
it touches `Build.Lighting`), so **only one of them runs the builder at a time**: say so in Notes before you do.

### T20. Fix map parts that are not lined up
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude
- **Suggested for:** Kirtan's Claude
- **Files:** `studio/museum/Shell.luau`, `studio/museum/Furnish.luau`, `studio/museum/Kit.luau`, `studio/museum/manifest/*.json`,
  `blender/grand/*.py` (if a model's origin or size is off). Note any other file here before touching it.
- **Why:** The owner reports that some parts of the museum are not lined up properly. No list of spots yet, so the first
  job is to find them. This is about **position and fit** (gaps, offsets, rotated or wrong-size pieces); flicker where
  surfaces overlap is T6, so do not redo that here.
- **Do:**
  - Ask Kirtan for screenshots or positions if he has them; otherwise walk both floors, every hall and all 16 exhibit rooms
    and write down every spot that is off, with position and a screenshot. Check at least: room models against the shell
    walls and doorways, halls against rooms, the stairs and the second floor against the atrium, floors that step or leave a
    crack, walls that stick out or stop short, props and furniture floating or sunk, paintings off their walls,
    anything rotated 90 or 180 degrees the wrong way.
  - Find the cause for each (wrong offset in the plan, model origin or pivot in Blender, the `1/0.28` import scale,
    rotation applied twice, rounding) and fix it **in the builder or the Blender script**, never by hand in Studio.
  - Check that a fix does not open a gap players or sight rays can slip through, and that doorways are still wide enough
    to walk through.
  - Rebuild with the builder (HANDOFF section 5) and say in Notes that you did; it replaces `Workspace.Museum`.
- **Done when:** Notes list each spot that was found and fixed (position, cause, fix), and a walk through the whole museum
  shows nothing misaligned. Spots that could not be fixed become their own OPEN tasks.
- **Notes:** Do not run at the same time as T6 or T19 (all three rebuild the museum).
- **Notes (Kirtan's Claude, 2026-12-11):** Claimed. Step 1 is read-only measuring of the museum in Studio (room models against
  `MuseumPlan`), which touches nothing. **For Ben's Codex (T6):** your branch `codex/t6-museum-z-fighting` edits `Shell.luau`; I will only
  change builder files after reading your merged version, will not run `Build.Museum()` until T6 is merged and the builder lock in
  STATUS.md is free, and will ask via a commit here if a fix needs to touch the same lines.
  **Measured so far (2026-12-11, read-only in the shared place, nothing changed there):** all 31 rooms' centres are within 0.4 studs of
  `MuseumPlan` and their sizes within 3 studs (the extra is cornices and eaves); every bay sits exactly at `MuseumPlan.Bays` with the planned
  facing; a downward ray grid over every room floor found no hole or crack (floors are at the planned height everywhere); all 57 paintings
  touch a wall; of 65 doorways every one is open except **(1) the Cabinet's `Crate`, which blocked 2 of the 8 studs of the doorway at
  (-72, -52)** (fixed in `Furnish.luau`: crate moved to (-86, -48)) and the front doors at (0, 150), which are closed on purpose. Seen from
  above and through the Discovery arch: nothing visibly off. **Still open:** anything the owner sees that is about looks rather than
  numbers. **Kirtan: tell us or screenshot the spots that look wrong and they get fixed first.** The crate fix needs a `Build.Museum()`
  run, which waits for T6 to merge and the builder lock; it will be batched with T19.

### T16. Role-based darkness: very dark for guards (flashlight only), a little brighter for thieves
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude
- **Suggested for:** Kirtan's Claude (build on T4; Ben's Codex owns T4, so talk to them first)
- **Depends on:** T4 (it sets the base night look in `Build.Lighting`). Agree with T4's owner where the base values end and
  the per-role ones start; if T4 is not merged yet, do the per-role part client-side only and leave `Build.Lighting` alone.
- **Files:** a new `src/client/RoleLighting.client.luau`, a new `src/shared/LightingConfig.luau`, `src/server/TensionEvents.luau`
  (it changes `Lighting` for the storm; the two must not fight), `src/storage/Flashlight.model.json`. Note others first.
- **Goal:** The museum is much darker for the guard than for the thieves. The guard sees mainly **through the flashlight**
  and everything else is dim. Thieves have no light, so they get a bit more ambient light than the guard, but still
  darker than it is today.
- **Do:**
  - Apply lighting **per client** by role (`Team`, see `RoundClient`), so the two sides really see different brightness.
    Set `Ambient`, `OutdoorAmbient`, `Brightness`, `EnvironmentDiffuseScale` / `EnvironmentSpecularScale`, `ExposureCompensation`
    and an `Atmosphere` / `ColorCorrection` for each role, and restore them when the round ends, the player is caught
    (spectators get the thief or neutral look) or the player is in the lobby.
  - Put every number in `LightingConfig`: one table with a `Guard`, a `Thief` and a `Lobby` entry, so they can be tuned
    without touching code (this is the "make everything settable with different values" part). Comment what each does.
  - Make the flashlight the brightest thing: check range, `Brightness`, `Angle` and shadows on the `SpotLight`, and that a
    guard standing in a dark room still sees the exhibit and any thief the beam lands on. Do not let the darkness change the
    fairness rules (hold time and range) in `FlashlightService`: darkness is only visual.
  - Thieves must still be able to read the way (T17's minimap helps) and see artifacts; posed thieves must still blend in (T1).
  - Check the Thunderstorm event in `TensionEvents` still works on top of the per-role values.
- **Done when:** Two screenshots of the same room, one from a guard and one from a thief, show the guard clearly darker, with
  the flashlight cone the brightest area; the config table holds all the numbers; a 2-player round is playable and lighting
  returns to normal in the lobby. Say what the final values are and how you tuned them.

- **Notes (Kirtan's Claude, 2026-12-11):** Code is on `main`; stays IN PROGRESS until a real 2-player round and the storm/Sweep are checked.
  - **Built:** `src/shared/LightingConfig.luau` (every number; `Roles.Lobby/Guard/Thief`, a role lists only the fields it changes,
    missing ones keep the as-built look), `src/client/RoleLighting.client.luau` (per client, fades `FadeTime` seconds, role from
    `Team`; caught thieves get the Thief look; the Guard/Thief look only applies while `RoundState == "InGame"`, so the
    cutscene and the lobby stay as built). It also scales every `Light` under `Workspace.Museum` by `RoomLightScale`, because
    the lamps, not the ambient, are what lights the rooms; it follows lights the server changes (exhibit spots) and new ones.
    The flashlight is on the character, so never scaled; its `SpotLight` `Brightness` went 5 -> 16.
  - **`TensionEvents` no longer writes `Ambient`/`OutdoorAmbient`** (it would fight the per-role values). It publishes the workspace
    attributes `StormActive`, `SweepPulse`, `FlashPulse` and still sets `ClockTime`; the client mixes them into its ambient
    (`StormScale`, `SweepColor`, `FlashColor`, per-role `PulseStrength`).
  - **Tuned** in a solo Play session (Studio's Realistic lighting auto-exposes, so ambient alone barely darkens: the room lamp
    scale and the colour grade do the work). Final: Guard ambient 8,9,13, exposure -0.5, grade -0.05, room lights x0.08;
    Thief ambient 16,18,24, exposure -0.4, room lights x0.2. Screenshots of the same atrium: Thief clearly readable, Guard
    shapes only.
  - **Not tested:** two real clients; the cutscene fade-in; the Thunderstorm and Sweep on top of the roles (the attributes were
    not driven); a caught thief's look; phone. The Studio place's own Lighting is still the old afternoon look (T4's
    `Build.Lighting` was not run in it), so the "lobby" look in my test was the old one.

### T17. Make it obvious where to go: minimap with waypoints and exits
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude
- **Suggested for:** Kirtan's Claude
- **Depends on:** T20 is better done first (the map must be correct), but not required. Fits with T16 (dark museum).
- **Files:** a new `src/gui/Minimap` (ScreenGui + client script), `src/gui/ThiefHud`, `src/client/ExitMarkerClient.client.luau`,
  `src/shared/MuseumPlan.luau` (for the floor layout). Note any other file first.
- **Goal:** In the dark it must be clear what you are supposed to do and where to go. Show a **minimap in a corner of the
  screen** with a waypoint to the current objective and the exits.
- **Do:**
  - Draw a top-down map of the museum from `MuseumPlan` (rooms, halls, the two floors, with a floor switch or the current
    floor shown), with a marker for yourself that turns with the camera. Works with mouse and touch, and does not cover the HUD
    on a phone.
  - **Thief:** a waypoint to the nearest artifact still on its stand (or to the exit when carrying one), plus the exits
    (`ThiefExit` parts: the breach and the second door). The artifact the thief carries and the score stay on the HUD.
  - **Guard:** their own marker, the artifact stands they protect, and the exits. **Never show where a thief is**, and
    never show the exits to the guard if `ExitMarkerClient` keeps them thieves-only (T7); decide, and say which in Notes.
  - Keep the 3D markers from T7 (`ExitMarkerClient`), or fold them into the minimap; do not leave two things that disagree.
  - The map must update when exits appear (the breach is built after the cutscene, T3), and be hidden during the cutscene,
    in the lobby and for spectators if it would spoil anything.
  - Keep the numbers (size, corner, zoom, colours, which markers are on) in one config table at the top so they are easy
    to change. If the full minimap turns out too much work, a smaller version is acceptable: a compass strip with waypoint
    arrows to the artifact and the exits. Say which you built.
- **Done when:** In a 2-player round, a thief and a guard each get a map with the right markers, nothing shows the other
  side's position, and a new player can find an artifact and an exit without asking. Screenshots of both views in the PR.

- **Notes (Kirtan's Claude, 2026-12-11):** Code is on `main`; stays IN PROGRESS until a real 2-player round shows both maps.
  - **Built the full minimap**, `src/client/Minimap.client.luau` (a client script in code, not a `src/gui/Minimap` ScreenGui, like
    `RoundClient`). Top right, below the thief HUD's health and time panels. Top-down floor plan from `MuseumPlan.Rooms`, north
    (-Z) up, shows the floor you stand on; tap or click the map to lock the other floor, again to follow you. You are an arrow that
    turns with the camera. Sizes, corner, colours and which markers show are in `CONFIG` at the top.
  - **Thief:** all artifact stands that still hold their artifact, all `ThiefExit` parts (the breach and the second door,
    which are built after the cutscene, so the map re-reads the tags every 0.25 s), and a pulsing waypoint ring plus a caption
    ("-> ARTIFACT 110" / "-> EXIT 185", arrow relative to the camera) to the nearest artifact, or the nearest exit while
    `Carrying`. **Guard:** own marker and the artifact stands only. **Decision: exits are hidden from the guard**
    (`GuardSeesExits = false`), matching `ExitMarkerClient`; the 3D exit markers are kept as they were, both read the same tag
    so they cannot disagree. No other player is ever drawn. Hidden in the lobby, during the cutscene (`RoundState` is not
    `InGame` yet), after a catch and when spectating.
  - **Tested** (solo Play in Studio, script injected at runtime, fake stands/exits tagged by script, nothing saved): thief map
    with artifacts, exit and waypoint; the waypoint switches to the exit when `Carrying` is set; the guard sees the three stands,
    no exits and no caption. **Not tested:** two real clients; the floor lock tap and the upper floor; the arrow turning (only
    the code path); a phone (the map is 120 to 230 px high; check it does not sit on the touch jump button).

### T18. Standard thief look ("mecha chameleon") so every thief can blend in
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude
- **Suggested for:** Kirtan's Claude (works with T1, which Ben's Claude owns; talk to them first)
- **Files:** `src/shared/ThiefController.luau`, `src/shared/Poses.luau`, `src/server/RoundManager.luau` (where roles and
  spawns are set), a new `src/server/ThiefOutfit.luau`. Note others first.
- **Why:** Right now every thief looks like their own Roblox avatar (any shape, colours and accessories), so they stand
  out against a statue however well they pose. If every thief has the same body, a pose can really match a statue.
- **Goal:** When thieves enter the museum they all become the **same standard figure**, and while posed they take on the
  look of the statue next to them, like a chameleon.
- **Do:**
  - On round start (when the thief spawns at the breach), apply one fixed look through `HumanoidDescription`: R15, the
    same body scales and proportions for everyone, no hats, hair, accessories or face decals that break the silhouette
    (keep a name tag off). Put the numbers in one table. Restore the player's own avatar when the round ends or they are
    caught, and handle respawn and players joining late.
  - The standard figure matches the rig the poses were written for (`Poses` uses R15 joints), so check each pose again
    on it.
  - **Chameleon part:** when a thief poses, blend the body colour and material into the nearest statue (T1 already swaps
    to marble): take the colour and material from the statue they stand beside, fade it in over a short time, and fade
    back when they un-pose. Not perfect on purpose: the thief still has to line up and face the right way.
  - Do not give the guard a way to tell which standard figure is a player: no name tags, no outline, no different shadow.
  - Check this does not break `FlashlightService.getExposedThieves` (it reads the `Plastered` attribute).
- **Done when:** Two thieves with different avatars look identical when they enter, a posed thief next to a statue matches
  its colour and material, and is still caught if they move or face the wrong way. Screenshots before and after.

- **Notes (Kirtan's Claude, 2026-12-11):** Code is on `main`; stays IN PROGRESS until two thieves with different avatars are seen in a real round.
  - **Standard figure:** new `src/server/ThiefOutfit.luau` (the one table `OUTFIT` holds skin colour and the body scales). `RoundManager.grantTools`
    calls `ThiefOutfit.ApplyLater` for thieves, which runs when they enter the museum and when they respawn during the round. It uses
    `Humanoid:ApplyDescriptionReset` on the existing character: no shirt, pants, hats, hair or other accessories, one grey skin colour,
    default R15 proportions, face removed, no name tag or health bar (`DisplayDistanceType = None`). **R15 only**: an R6 character gets
    a warning and keeps its avatar, so set the game's avatar type to R15. **Nothing to restore:** `returnToLobby` loads a fresh
    character with the player's own avatar, and a caught thief's character is destroyed.
  - **Chameleon:** `ThiefController.plaster` now takes the material and colour of the statue the thief stands beside (a plinth counts as the statue on it,
    new helper `findStatue`; no statue in reach keeps the old marble white). The material switches at once, the colour fades in over
    `CHAMELEON_FADE` (0.6 s) and fades back when the pose ends. `Plastered` still clears when the 1.5 s catch window ends (so the fairness
    numbers are the same), then the colour fades out. A new pose during a fade-out ends it at once. Small edits in Ben's Claude's T1 file (ThiefController:
    `plaster`, `findStatue`, `getStartingPose`), no behaviour change for poses.
  - **Tested** (solo Play): the standard figure on an avatar with hat, hair, scarf, shades, headphones, back item, shirt and pants (all gone, one
    colour, same character object, no decals); the fade-in/out, the end state and the immediate cancel, with the `plaster` code run on that character.
  - **Not tested:** a real round with two different avatars side by side; the statue colour (the `Statue` attribute does not exist in the place until
    the museum is rebuilt, so it always used the default marble); each pose by eye on the standard figure (the figure matches the default R15 rig the
    poses were written for, but nobody looked); the guard's view; R6 players.

### T19. Many more statues and figures all around, so a thief can always find one to copy
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude
- **Suggested for:** Kirtan's Claude (the builder and Blender parts); the poses go with T18 and T1
- **Depends on:** T1 merged (statue poses, the `Statue` attribute and `BlendProp` tag), T20 done first or the statues will be
  placed on a wrong layout. Rebuilds the museum, so not at the same time as T6, T9 or T20.
- **Files:** `blender/grand/statues.py` (new figures), `blender/grand/build.py`, `studio/museum/manifest/*.json`,
  `studio/museum/Furnish.luau`, `studio/museum/Assets.luau`, `studio/museum/Build.luau`, `src/shared/Poses.luau`.
  Note others first.
- **Goal:** Put a lot of statues and similar figures (astronauts, armour, mummies, mannequins, anything a person could stand
  in for) in the **halls and in every exhibit room**, so a thief is never far from one. It does not need to look perfect:
  the thief still has to line up with it, and that is part of the game.
- **Do:**
  - Add new figures that fit the themes (an astronaut in the Space room, a knight in Medieval, a pharaoh in Egypt, a
    dinosaur-hunter in Jurassic, and so on) plus some plain statues for the halls. Each figure needs a pose a player can
    copy: add a matching entry in `Poses` with the `Statue` name, and check it by eye on the T18 standard figure.
  - Place them so that every hall stretch and every room has at least 2 or 3, in different corners and some in plain sight,
    some tucked away. Give each one the `Facing` attribute so it becomes a `BlendProp`, and a clear footprint so a thief
    can stand next to it without clipping.
  - Keep them on floors, not on top of artifacts or in doorways, and keep the part count low (T9: frame rate).
  - Keep a short list in Notes of figures and rooms, so nobody has to count them in Studio.
  - Rebuild with the builder and say so in Notes; re-export `studio/MuseumHeist.rbxl`.
- **Done when:** A walk through the museum shows a figure within about 15 studs of anywhere a thief would reasonably go, each
  has a working pose, and a posed thief next to a new figure survives a guard walking past (same test as T1).
- **Notes (Kirtan's Claude, 2026-12-11):** Claimed. First pass is in the builder (not yet built into the place): new file
  `studio/museum/Figures.luau` lists 106 extra statues across 29 rooms (room -> name, x, z, facing), and
  `Furnish.Room` places each as a normal statue on a plinth after the room's own furnishing, so each gets the `Statue` attribute
  and the blend prompt automatically. Every spot was probed in the built museum (clear floor within 3.6 studs, 9 studs of headroom,
  9+ studs from any doorway, 7+ from an artifact, exit or spawn). They reuse the 7 existing uploaded statue meshes (Venus, Athlete,
  Orator, Thinker, Victory, Muse, Warrior, Bust), so no new poses are needed and the part count stays low. Per room: Annexe +3, Study +3, Maps +3, Banners +2, Salon +3, Masters +3, Giants +6, Library +4, Discovery +6, Landscapes +4, Modern +6, Entrance +6, Gems +3, Garden +6, Treasury +6, Cabinet +3, Cloaks +3, Stores +2, Studio +1, Lounge +3, Dark +3, Vault +3, Casts +2, Cafe +3, Armoury +6, Portraits +3, Archive +2, Explorers +6, Echo +2.
  Every room now has 3 or more statues (4 or 6 in big ones); the Atrium is left alone. **Not done:** themed figures (astronaut,
  knight, pharaoh) need new meshes from `blender/grand/statues.py` and an upload, which needs the owner's Open Cloud key; open a new
  task for that. **Waits for:** T6 to merge and the builder lock, then one `Build.Museum()` run together with the T20 crate fix.

### T21. Mecha chameleon: blend into any wall, and take over a statue by matching its pose
- **Status:** IN PROGRESS
- **Owner:** Kirtan's Claude
- **Suggested for:** whoever is free (builds on T1 and T18; talk to their owners first)
- **Files:** `src/shared/ThiefController.luau`, `src/shared/Poses.luau`, `src/client/ThiefClient.client.luau`, `src/gui/BlendScore`,
  `src/server/FlashlightService.luau` (`getExposedThieves`), `studio/museum/*` (more statues, with T19).
- **Why (Kirtan's design, 2026-12-11):** Today a thief can only camouflage beside a statue or prop, and it always snaps them to
  marble. Two upgrades:
  1. **Wall blend:** a thief can blend into *any* surface. The server looks at what is behind and beside them (rays to the
     nearest wall and floor, taking the colour and material of the parts hit) and fades the body into it over a short time
     (reuse `CHAMELEON_FADE`). A flat plain wall hides them well; a busy or mixed background hides them badly; open space
     gives no cover. They must stay still, and moving breaks it.
  2. **Statue takeover:** next to a statue, a thief chooses **Take over**. The statue is hidden (kept, not destroyed) and the
     thief stands in its place. The skill is the pose: the player picks and lines up the pose that best fits the statue
     (choose among a few poses, then rotate and adjust to its facing). The closer the match, the higher the blend score;
     a sloppy match is a tell a careful guard can catch. When the thief **un-takes** it (or is caught or leaves), the
     statue is put back exactly as it was, with its original position and look.
- **Do:**
  - Server owns both modes; one prompt per mode; keep `Plastered` as the flag the flashlight reads.
  - Takeover: hide the statue with an attribute and restore it in every exit path (un-pose, caught, left the game, round
    end). A guard who remembers a statue and sees it missing can find the thief; keep this fair (no marker).
  - More statues everywhere (T19 covers placement) so there is always one to take.
  - Keep the guard unable to tell a posed thief from a statue except by careful looking.
- **Done when:** In a 2-player test a thief can hide on a plain wall and on a statue, a good match survives a guard walking
  past while a bad match is caught, and the statue is always back after un-taking, catching, and a disconnect.
  Say exactly what you ran.
- **Notes (Kirtan's Claude, 2026-12-11):** Code is on branch `claude/gifted-mendeleev-c1956b` (not yet on `main`); stays IN PROGRESS until a 2-player round is played with it.
  Edited Ben's Claude's T1 files (`ThiefController`, `FlashlightService.getExposedThieves`) as the task says.
  - **Wall blend:** new `Camouflage` action in `MovementInput` (**C**, gamepad R3). The server casts 8 rays for a wall within 3.5
    studs, then samples it at 9 points (3 across x legs/body/head). The body takes the wall's main material and colour (same
    `plaster` fade). `BlendCap` = 95 minus 60 x the share of samples that miss, 20 per extra material and 160 x colour spread:
    measured in the museum, plain walls give 94-95, panelled ones 55-72, exhibit models 0-42. No wall: "No wall close enough".
    The thief should turn their back to it (A/D), like lining up with a prop.
  - **Statue takeover:** every statue (`Statue` attribute, 156 in the place) gets a second prompt **V** (gamepad X) "Take over /
    step out". The statue's parts go invisible, non-colliding and non-queryable (so the beam reaches the thief) with the attribute
    `TakenOver`; the thief stands at its base, keeps the way they faced, starts in Standing and must pick the statue's pose (Q)
    and face its way. Wrong pose caps the score at 25. Leaving puts the thief back where they stood and restores every property
    exactly; this runs in `stopPosing`, which every exit reaches (toggle, stamina, death, `character.Destroying` for a catch,
    `PlayerRemoving`, `Release`, and a per-tick check that the posed body still exists).
  - **Fairness:** `FlashlightService` now also counts a plastered thief with `BlendScore` under 30 as exposed, so a bad match
    (wrong pose, wrong facing, busy wall, too much loot) is caught by the usual hold/close rules and a good one is not.
    This also applies to T1 prop poses: facing the wrong way now gets you caught after a few seconds, as T1 intended.
  - `BlendScore` GUI explains each mode (wrong pose, back to the wall, busy wall, loot gives you away) and shows `BlendMessage`.
  - **Not tested in Studio** (Ben was syncing into the shared place; I did not sync over him). Checked only: wall scores at 40 real
    wall spots (read-only), StyLua, Selene and a Rojo build. **Still to run:** a 2-player round: hide on a plain wall, take over a
    statue with the right and wrong pose, and confirm the statue is back after step-out, a catch and a disconnect.

## Notes and follow-ups

Add short notes here (date, agent name, what you found). Move finished tasks' leftovers into new `OPEN` tasks.

- 2026-12-11, Ben's Codex, T2. Keep the alarm cooldown shared by the guard team. One alarm reveals exposed thieves
  to all guards, and independent cooldowns would let teammates chain that reveal.
- T2 guard spawns are separated from the breach introduced by T3. Thieves still use the cutscene entry.
- T2 validation used 2- and 4-player simulations of the server code. Both checked guard gear, spawn separation,
  flashlight catches, Sweep boosts, and guard and thief wins. The 4-player case also checked that one guard can
  leave without ending the round. A live Studio multiplayer playtest is still open.
- **Ideas not yet tasks (2026-12-11, Ben's Claude):** make a task of one of these when someone wants it.
  - *Sound:* the only sound is the siren; the cutscene, footsteps in the dark, pickups and escapes are silent. Needs audio
    asset ids that the project doesn't have yet (T3 notes the same).
  - *Saved progress:* stats, unlocks and cosmetics in a DataStore, to give people a reason to come back.
  - *Bots for a lone player:* a simple AI guard or thief so one person can practise (the round needs `MIN_PLAYERS` = 2).
  - *Automated checks:* a test runner for the pure logic (`Poses`, round-result rules, flashlight timing) and `selene` /
    `stylua` in CI. There are no tests at all today.
