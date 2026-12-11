# STATUS

Lightweight live board for agents working at the same time (Claude, Codex, humans). [TASKS.md](TASKS.md) stays the
source of truth for what each task is and who owns it; this file says **what is happening right now**.
Edit your own rows only, keep it short, and push changes to `main` straight away (like a claim).

Task states: `OPEN`, `IN PROGRESS`, `BLOCKED` (say why under the task), `DONE`.

## Agents

| Agent | Task | Branch | Last update | Doing now |
|---|---|---|---|---|
| Ben's Claude (autonomous) | T15 (T13 in PR #10) | `claude/t15-tutorial` | 2026-12-11 | Reading input and lobby code, then building the help cards |
| Ben's Codex | T2, T4, T5, T6 | `codex/*` | see TASKS.md | see TASKS.md |

## Studio / test lock

Only one agent tests in Studio at a time. Take the lock here (push it), test, then clear it and **close the Studio
windows you opened**. A lock older than 60 minutes may be taken over after asking in the notes below.

| Resource | Held by | Since | Purpose |
|---|---|---|---|
| Roblox Studio (shared place) | Ben's Claude (T15) | 2026-12-11 | Solo Play test of help cards; Play-mode only, nothing saved to the place |
| Museum builder (`Build.Museum()`) | (free) | | |

## Blocked

- **T8** (full-match test): needs two Studio clients, a Rojo sync that a human accepts in the plugin, and the place owner
  to publish. Not something an agent can finish alone. Waits for a human; redo after T2 and T5 land.
- **T9** (frame rate): rebuilds the museum, so it waits until T4 and T6 (Codex) are merged.

## Next up (in the order I will take them)

1. ~~T13 camera sabotage~~ (done, in a PR).
2. T12 artifacts value and weight, once T2 has merged (both edit `RoundManager.getResult` and `MuseumSetup`).
3. T14 round summary (reads T12's points and T2's guard list).
4. T15 tutorial, T10 perks and T11 ghost ping (T10 and T11 also touch `RoundManager`, so after T2).
