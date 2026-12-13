## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

Rules:
- When graphify-out/graph.json exists, use the graph before your first grep, search or source-file read for a codebase question, and put this rule in every subagent prompt that explores code. For a precise structural lookup, run a terse `file:line` command — `graphify def NAME`, `graphify callers NAME` / `graphify callees NAME` (add `--depth 3` for callers of callers), `graphify chain FROM TO`, `graphify importers FILE`, `graphify tests NAME`, or `graphify outline FILE`; `callers` already cross-checks with rg, so do not grep again to confirm. Use `graphify query "<question>"` for a broad question about how a feature spans files. Read raw files only for the lines these commands point to. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. When the answer is under a Markdown heading, `graphify section "<heading>"` prints that section's text, so the .md need not be opened. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- Dirty graphify-out/ files are expected after hooks or incremental updates; dirty graph files are not a reason to skip graphify. Only skip graphify if the task is about stale or incorrect graph output, or the user explicitly says not to use it.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
- A committed graphify-out/graph.json is rewritten whole on every build, so a large diff to it in a pull request is expected. Do not flag it as churn or suggest skipping the graph rebuild or its hooks.

## On-Demand Context Policy

- **Do NOT read `TASKS.md`, `docs/tasks/*`, `docs/TASKS_ARCHIVE.md`, or `docs/HANDOFF.md` at session start.**
- **Task board (`TASKS.md`):** Open `TASKS.md` only when the user explicitly asks to view, claim, pick, or update a task. Once you claim `T<n>`, read only `docs/tasks/T<n>.md` (plus any file listed in its `Depends on`).
- **Handoff & Studio procedures (`docs/HANDOFF.md`):** Open `docs/HANDOFF.md` only when running a Rojo sync, executing `Build.Museum()`, re-exporting `.rbxl`, or running a 2-player Studio test.
- **Archive (`docs/TASKS_ARCHIVE.md`):** Never open unless explicitly asked about historical completed work.

## Multi-agent coordination

- **Skills (`.agents/skills/`, mirrored in `.claude/skills/`):** `multi-agent-handoff` (startup order, `Locks:` lines with a 2-hour stale rule, the `docs/HANDOFF.md` handoff log), `shared-contract-sync` (Remotes, attributes and saved-data keys), `playtest-triage` (Studio logs to deduplicated tasks). Use them when the task changes files.
- **Contracts:** `docs/CONTRACTS.md` lists every Remote, attribute and saved key. Read the row before you use one; update it in the same commit as any change to one.
- Run `scripts/install-hooks.sh` once per clone for a `pre-push` check (`stylua --check`, `selene`, `rojo build`).
- These skills override "do not read `TASKS.md` or `docs/HANDOFF.md` at session start" for sessions that will change files; read-only sessions still skip them.
