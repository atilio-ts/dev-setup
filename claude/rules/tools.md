# Tools

- File you are about to Edit → native Read right before. File you only explore → native Read; over 16 KB use `offset`/`limit` or `ctx_execute` with `file=`, because context-mode blocks a full Read past that size.
- Large output (logs, builds, test runs, JSON, anything you would count, filter or summarize) → context-mode `ctx_execute`, printing only the answer. Run builds (`gradlew`, `mvn`, `npm run`) there from the start.
- Symbols, callers, imports or change impact in a repo with a code-review-graph database (the SessionStart hook says so) → `semantic_search_nodes_tool`, `query_graph_tool`, `get_impact_radius_tool`, and `detect_changes_tool` for a diff. For a plain text search go straight to `rg`. Never rebuild the graph unless the user asks.
- Files by name → `rtk find <path> -name` or `rg --files | rg <name>`; avoid `fd`, which `rtk` does not compact.
- Fuzzy search with no clear location → Explore agent.
- Library, framework, SDK, API or CLI question → Context7 before the web or memory: `resolve-library-id`, then `query-docs`, one query per concept; WebSearch asks for approval in the main session.
- Subagents without a model of their own run on sonnet (`CLAUDE_CODE_SUBAGENT_MODEL`). The built-in Explore and Plan ignore that: pass `model: "sonnet"`. Use `haiku` only for pure lookups and `opus` only for architecture decisions.
