---
name: playtest-triage
description: Turn Studio Output logs, console errors and playtest notes into a short list of deduplicated, file-locked tasks on the TASKS.md board. Use after a 2-player test or when someone pastes Studio output.
---

# Playtest triage

Input: Studio Output text (from `get_console_output`, the Output window, or pasted by a human) and any notes from the test.
Output: new or updated cards on `TASKS.md`, never a long report.

## Steps

1. **Pull first** (`git pull origin main`) and read `TASKS.md`, so you dedupe against the live board.
2. **Clean the log.** Drop Studio noise (plugin messages, asset-loading chatter, `Rojo` connect lines). Keep errors, warnings with a script path, and `print`/`warn` lines the game itself writes.
3. **Group by cause, not by line.** Collapse repeats (same message, same script:line, or a stack that differs only by player or time) into one item with a count. A client and a server error with one cause is one item.
4. **Find the file.** Take the top script frame (`Workspace.…`, `ReplicatedStorage.…`, `ServerScriptService.…`) and map it to a source file with `graphify def NAME` or `Grep`. Map the rest of the stack to extra files only if the fix may touch them. If it comes from builder output, the file is in `studio/museum/`, not the place: never hand-edit the museum.
5. **Dedupe against the board.** If an `IN PROGRESS` or `BLOCKED` card already names that file and symptom, add a line to that card's **Notes** (date, agent, count, first message) instead of a new card. If a `DONE` task covered it, it is a regression: new card, say which task.
6. **Create a card per remaining item**, next free `T<n>`, Status `OPEN`, Owner empty, in the board's short format:
   - title: the symptom in plain words
   - `Files:` the files from step 4
   - `Locks:` the same files (`multi-agent-handoff` explains locks); if a fresh lock from another card already covers a file, write `blocked by T<m>` instead of a second lock
   - `Goal:` one sentence; `Repro:` the message, count, and the test that showed it
   - full detail goes in `docs/tasks/T<n>.md`
7. **Rank:** crashes and broken rounds first, then wrong behaviour, then visual issues. Max 5 new cards per triage; list the rest in one Notes line.
8. Add a `docs/HANDOFF.md` log entry (`Files Changed: TASKS.md, docs/tasks/…`). Do not start fixing in the same session unless you claim the card first.

## Do not

- Do not paste raw logs into `TASKS.md`; keep only the key line in the task file.
- Do not open duplicate cards for one cause, and do not touch cards another agent owns beyond a Notes line.
- Do not mark something fixed because it did not repeat; say what you ran.
