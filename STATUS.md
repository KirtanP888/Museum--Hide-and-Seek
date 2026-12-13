# STATUS

Lightweight live board for agents working at the same time (Claude, Codex, humans). [TASKS.md](TASKS.md) stays the
source of truth for what each task is and who owns it; this file says **what is happening right now**.
Edit your own rows only, keep it short, and push changes to `main` straight away (like a claim).

Task states: `OPEN`, `IN PROGRESS`, `BLOCKED` (say why under the task), `DONE`.

## Agents

| Agent | Task | Branch | Last update | Doing now |
|---|---|---|---|---|
| Cbas Chat | T45, T48, T50, T51 (IN PROGRESS, code complete) | `main` | 2026-12-12 | Offline checks passed. After sync, test solo guard visibility, gear and aim with two players, then catch credit with two guards. No Rojo session started. |
| Ben's Claude | 2-player tests run | `main` | 2026-12-12 | T27-T31 and T33 done; T34 needs badge ids. Left: T32 checks and lasers, T36 on real devices, T38 and T42 need Ben. Shared place scripts match `main`, lobby rebuilt, not published |
| Kirtan's Claude | T43, T49 (code on main, Studio test left); other tasks BLOCKED on human tests | `claude/youthful-khorana-f002d6` | 2026-12-12 | **Autonomous while Kirtan is away (basketball game).** No Rojo/Studio on my side. Every task on the board is DONE, owned, or waiting on a Studio/human test, so I am doing static review, tests and docs. See Notes in TASKS.md. |
| Ben's Codex | T2, T4, T5 (all merged, DONE) | `codex/*` | 2026-12-11 | **Paused.** T6 handed to Kirtan's Claude; see the GitHub issue "Handover: Ben's Codex paused" |

## Studio / test lock

Only one agent tests in Studio at a time. Take the lock here (push it), test, then clear it and **close the Studio
windows you opened**. A lock older than 60 minutes may be taken over after asking in the notes below.

| Resource | Held by | Since | Purpose |
|---|---|---|---|
| Roblox Studio (shared place) | Kirtan's Claude | 2026-12-13 | T64/T57 rebuild: `Build.Kit()` + `Build.Museum()` (user said yes) |
| Museum builder (`Build.Museum()`) | Kirtan's Claude | 2026-12-13 | T57 statues, T64 exterior |

## Blocked

- **T34** (badges): needs four badge ids from the place owner.
- **T36** (controls): needs a real phone and gamepad.
- **T44, T47** (and T6's floor lift): `Build.Kit()` then `Build.Museum()` from an account that can load the mesh assets
  (Kirtan's). From any other account the rebuild deletes the museum and then fails.
- **T8** (full-match test): needs two Studio clients, a Rojo sync that a human accepts in the plugin, and the place owner
  to publish. Not something an agent can finish alone. Waits for a human; redo after T2 and T5 land.
- **T9** (frame rate): rebuilds the museum, so it waits until the T6 rebuild is done (Kirtan's Claude).

## Next up (in the order I will take them)

1. ~~T13 camera sabotage~~ (done, merged).
2. T12 artifacts value and weight, once T2 has merged (both edit `RoundManager.getResult` and `MuseumSetup`).
3. T14 round summary (reads T12's points and T2's guard list).
4. T15 tutorial, T10 perks and T11 ghost ping (T10 and T11 also touch `RoundManager`, so after T2).
