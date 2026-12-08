# Tools

## Which tool for each job

Pick by job; do not re-derive this per call.

- File you are about to Edit → native Read right before the Edit (Edit requires it).
- File you only explore → `mcp__filestash__read_file` / `read_files` (cached across sessions). A native Read used for exploration gets a one-time reminder, never a block.
- Large output (logs, builds, test runs, JSON, anything you would count, filter or summarize) → context-mode `ctx_execute` / `ctx_batch_execute`, printing only the answer. Run builds (`gradlew`, `mvn`, `npm run`) there from the start: context-mode redirects them anyway.
- File over 16 KB → `ctx_execute` with `file=`, or Read with `offset`/`limit`; context-mode blocks a full Read past that size.
- Structure, symbols, callers, imports or change impact in a repo with a code-review-graph database (the SessionStart hook says so; no manual check) → `semantic_search_nodes_tool`, `query_graph_tool`, `get_impact_radius_tool`, and `detect_changes_tool` for a diff. Bash `rg`/`grep`/`find` stay blocked there until one graph tool has been used, except searches limited to prose or config (`rg -t md`, `-g '*.yml'`, `--include='*.json'`). Never rebuild the graph unless the user asks (`code-review-graph build`).
- Text in files, config or non-code → `rg` or `grep`; `rtk` rewrites both to the same compact output. Files by name → `find <path> -name` or `rg --files | rg <name>`; `rtk` compacts `find` but not `fd`, so avoid `fd`.
- Fuzzy search with no clear location → Explore agent.
- Library, framework, SDK, API or CLI question → Context7 `resolve-library-id`, then `query-docs` (one query per concept), before answering from memory. `context7-reminder.sh` flags these prompts.
- Web → WebSearch asks for approval in the main session; prefer Context7 for library docs.

## Model routing

`CLAUDE_CODE_SUBAGENT_MODEL=sonnet` covers every agent without a `model` of its own. The built-in Explore and Plan agents ignore it, so pass `model: "sonnet"` when spawning them. Use `haiku` only for pure lookups and `opus` only for architecture decisions.
