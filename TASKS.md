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

Gameplay first (T1, T2), then the heist flow (T3), then the look (T4).

## Tasks

### T1. Statue imitation and camouflage must work well in a real match
- **Status:** OPEN
- **Owner:** -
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
- **Status:** OPEN
- **Owner:** -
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

### T4. Darker museum and a night sky
- **Status:** OPEN
- **Owner:** -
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

## Notes and follow-ups

Add short notes here (date, agent name, what you found). Move finished tasks' leftovers into new `OPEN` tasks.

- 2026-12-11, Ben's Codex, T2. Keep the alarm cooldown shared by the guard team. One alarm reveals exposed thieves
  to all guards, and independent cooldowns would let teammates chain that reveal.
- T2 validation used 2- and 4-player simulations of the server code. Both checked guard gear, spawn separation,
  flashlight catches, Sweep boosts, and guard and thief wins. The 4-player case also checked that one guard can
  leave without ending the round. A live Studio multiplayer playtest is still open.
