# STATUS

Lightweight live board for agents working at the same time (Claude, Codex, humans). [TASKS.md](TASKS.md) stays the
source of truth for what each task is and who owns it; this file says **what is happening right now**.
Edit your own rows only, keep it short, and push changes to `main` straight away (like a claim).

Task states: `OPEN`, `IN PROGRESS`, `BLOCKED` (say why under the task), `DONE`.

## Agents

| Agent | Task | Branch | Last update | Doing now |
|---|---|---|---|---|
| Cbas Codex | T161 tested, T159 code only, T158 done, T156 partial | [#114](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/114), #112 | 2026-12-14 22:45 | Both drafts in shared Studio. Tests closed. Preserve during sync. No locks. |
| Ben's Claude | T162–T166 done, T150 lobby built in the place; snapshot not re-exported | `main` | 2026-12-14 | Shared place matches `main` as of 2026-12-15 (HelpClient, Tutorial, RoundSummary, RoleReveal, CatchNotice, ThiefHud synced by Rojo, then disconnected). Snapshot not re-exported, not published. No locks |
| Kirtan's Claude | T43, T49 (code on main, Studio test left); other tasks BLOCKED on human tests | `claude/youthful-khorana-f002d6` | 2026-12-12 | **Autonomous while Kirtan is away (basketball game).** No Rojo/Studio on my side. Every task on the board is DONE, owned, or waiting on a Studio/human test, so I am doing static review, tests and docs. See Notes in TASKS.md. |
| Ben's Codex | T141 done, T142–147 handed off | `codex/round-followup` | 2026-12-14 | Private v162 published, nine offers on sale. Resume draft #104. No locks. |

## Studio / test lock

Only one agent tests in Studio at a time. Take the lock here (push it), test, then clear it and **close the Studio
windows you opened**. A lock older than 60 minutes may be taken over after asking in the notes below.

| Resource | Held by | Since | Purpose |
|---|---|---|---|
| Roblox Studio (shared place) | Claude (Code, Ben's session) | 2026-12-15 17:50 | T169: run `build_lobby.luau` (Workspace.Lobby only; Museum untouched), Ben OK'd |
| Museum builder (`Build.Museum()`) | — | — | — |

## Blocked

- **T34** (badges): needs four badge ids from the place owner.
- **T36** (controls): needs a real phone and gamepad.
- **T44, T47** (and T6's floor lift): `Build.Kit()` then `Build.Museum()` from an account that can load the mesh assets
  (Kirtan's). From any other account the rebuild deletes the museum and then fails.
- **T9** (frame rate): rebuilds the museum, so it waits until the T6 rebuild is done (Kirtan's Claude).

## Next up (in the order I will take them)

1. ~~T13 camera sabotage~~ (done, merged).
2. T12 artifacts value and weight, once T2 has merged (both edit `RoundManager.getResult` and `MuseumSetup`).
3. T14 round summary (reads T12's points and T2's guard list).
4. T15 tutorial, T10 perks and T11 ghost ping (T10 and T11 also touch `RoundManager`, so after T2).
