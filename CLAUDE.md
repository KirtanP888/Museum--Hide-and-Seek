# CLAUDE.md

Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

Rules:
- When graphify-out/graph.json exists, use the graph before your first grep, search or source-file read for a codebase question, and put this rule in every subagent prompt that explores code. For a precise structural lookup, run a terse `file:line` command — `graphify def NAME`, `graphify callers NAME` / `graphify callees NAME` (add `--depth 3` for callers of callers), `graphify chain FROM TO`, `graphify importers FILE`, `graphify tests NAME`, or `graphify outline FILE`; `callers` already cross-checks with rg, so do not grep again to confirm. Use `graphify query "<question>"` for a broad question about how a feature spans files. Read raw files only for the lines these commands point to. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. When the answer is under a Markdown heading, `graphify section "<heading>"` prints that section's text, so the .md need not be opened. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
- A committed graphify-out/graph.json is rewritten whole on every build, so a large diff to it in a pull request is expected. Do not flag it as churn or suggest skipping the graph rebuild or its hooks.

## On-Demand Context Policy

- **Do NOT read `TASKS.md`, `docs/tasks/*`, `docs/TASKS_ARCHIVE.md`, or `docs/HANDOFF.md` at session start.**
- **Task board (`TASKS.md`):** Open `TASKS.md` only when the user explicitly asks to view, claim, pick, or update a task. Once you claim `T<n>`, read only `docs/tasks/T<n>.md` (plus any file listed in its `Depends on`).
- **Handoff & Studio procedures (`docs/HANDOFF.md`):** Open `docs/HANDOFF.md` only when running a Rojo sync, executing `Build.Museum()`, re-exporting `.rbxl`, or running a 2-player Studio test.
- **Archive (`docs/TASKS_ARCHIVE.md`):** Never open unless explicitly asked about historical completed work.
- **Large files:** use `Grep` to find the line, then `Read` with `offset`/`limit` (a line range), never the whole file, for `Furnish.luau`, `ThiefController.luau`, `IntroCutscene.client.luau`, `CameraController.client.luau` and `build_lobby.luau`.

## Multi-agent coordination

- **Skills (`.agents/skills/`, mirrored in `.claude/skills/`):** `multi-agent-handoff` (startup order, `Locks:` lines with a 2-hour stale rule, the `docs/HANDOFF.md` handoff log), `shared-contract-sync` (Remotes, attributes and saved-data keys), `playtest-triage` (Studio logs to deduplicated tasks). Use them when the task changes files.
- **Contracts:** `docs/CONTRACTS.md` lists every Remote, attribute and saved key. Read the row before you use one; update it in the same commit as any change to one.
- Run `scripts/install-hooks.sh` once per clone for a `pre-push` check (`stylua --check`, `selene`, `rojo build`).
- These skills override "do not read `TASKS.md` or `docs/HANDOFF.md` at session start" for sessions that will change files; read-only sessions still skip them.
