---
name: multi-agent-handoff
description: Start, claim, lock files and hand off work when Kirtan's Claude, Ben's Claude, Ben's Codex or Cbas Chat share this repo. Use at the start of every session that will change files, and again when you stop.
---

# Multi-agent handoff

Several agents push to one `main`. This skill is how they avoid editing the same files and how the next agent learns what changed.
It extends the claim rule in `TASKS.md`; it does not replace it.

## 1. Startup order (always, in this order)

1. `git pull origin main`.
2. Read the last 80 lines of `docs/HANDOFF.md` (`tail -n 80 docs/HANDOFF.md`). The **Handoff log** is at the end of that file.
3. Read `TASKS.md` (the board is kept under 12 KB). Note every `Locks:` line.
4. Only then read `docs/tasks/T<n>.md` for the task you claim. Do not read `docs/TASKS_ARCHIVE.md`.

This overrides the "do not read TASKS.md or HANDOFF.md at session start" policy only for sessions that will change files.
A read-only question session still skips them.

## 2. Claiming and file locks

Claim the task as `TASKS.md` says (Status `IN PROGRESS`, Owner, push `Claim T<n>: <title>` to `main` before any work).
In the same commit add a line to the task's card:

```
- Locks: src/shared/ThiefController.luau, src/client/Minimap.client.luau · since 2026-12-13 14:05 (Ben's Claude)
```

- List every file you expect to edit (directories end in `/`). Use the card's **Files** line as the start.
- Before you edit a file, check no other card's `Locks:` names it. If one does and that lock is fresh, do not edit it: pick other work or ask the humans.
- Need a file later that you did not lock? Add it to your `Locks:` line and push before editing it.
- **Stale lock:** a lock more than **2 hours** old (its `since` time against the current time) whose owner has no newer commit or `docs/HANDOFF.md` entry is stale. Anyone may take it: put `stale lock from <agent> taken` in the Notes of the card you work on and replace the line. A fresh push by the owner refreshes the time.
- Release on finish: delete the `Locks:` line in the commit that sets Status `DONE` or `OPEN`.
- The shared Studio place has one lock too: see "builder lock" in `TASKS.md` Notes and `STATUS.md`.

## 3. Handoff entry (mandatory when you stop or finish)

Append to the end of `docs/HANDOFF.md`, under `## Handoff log`, newest last, using exactly this shape:

```
### 2026-12-13 14:40 · T79 · Ben's Claude
- **Agent:** Ben's Claude
- **Task:** T79 win page (DONE | IN PROGRESS | released)
- **Files Changed:** src/gui/RoundSummary/SummaryController.client.luau, src/server/RoundManager.luau
- **Contract Changes:** none  (or: Remote `X` args changed, attribute `Y` added; see docs/CONTRACTS.md)
- **Studio Sync Needed:** yes: Rojo sync, then re-run `Build.Museum()`  (or: no)
- **Left over:** what is not done or not tested
```

Rules: one entry per stop, no edits to older entries, keep it under 12 lines. `Contract Changes: none` is only true if
`docs/CONTRACTS.md` did not change in your diff (see the `shared-contract-sync` skill).
`Studio Sync Needed: yes` means the shared place is behind `main`; say which of Rojo sync, `Build.Museum()` or re-export.

## 4. Before you push

`scripts/install-hooks.sh` installs a `pre-push` hook (`stylua --check`, `selene`, `rojo build`). Install it once per clone.
Pull again right before pushing; if `TASKS.md` or `docs/HANDOFF.md` conflicts, keep both sides' lines.
