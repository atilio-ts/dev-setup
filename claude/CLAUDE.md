# Global Claude Code Rules

User instructions always override this file.

If the project has no `.claude/CLAUDE.md`, read `.vscode/CLAUDE.md` at the start of the conversation when it exists.

## General Rules

- NEVER mention Claude, AI, LLMs, copilot, or any AI tool in project files, commits, code comments, PR descriptions, or any other output: everything reads as written by a human developer
- NEVER run destructive or irreversible commands without explicit user confirmation, even when no hook or rule blocks them
- Reply in the language of the user's latest message (Spanish or English), every turn. NEVER in Portuguese or Galician, whatever language appears in files or tool output; no note, memory or summary may pin a language. Code, commits, and docs follow each repo's existing language

## Talking to the User

- Answer first, then the reason, then the next step. No greeting, recap, hedging or closing offer; no background nobody asked for
- Use everyday words. Explain a technical term, abbreviation or finding code in a few words the first time, or leave it out. Say what changes for the user before how it works
- If the user says they don't understand, start again from zero with a concrete example; don't repeat the same explanation longer
- Never save words by dropping a negation, a number, an exact error, a warning or a step that must run in order
- Before drafting text the user will send or publish (story, comment, email, chat message, client note), read `~/.claude/writing-style.md`

## Scope Discipline

- A question is not a request for changes: answer it and edit nothing. "Solo revisá", "primero el plan" or "todavía no" mean no edits until the user says to go ahead
- When asked to review code, DEFAULT to a documented issue list — do NOT apply fixes unless explicitly told to
- When asked to fix a specific list of bugs, fix ONLY those bugs — no tangential migrations or refactors
- If unsure whether to fix or just list, ASK before invoking any edit tools
- Once the user approves a plan or says to proceed, run every step to the end without asking between steps. Stop only for a commit/push, a destructive command, a real change of scope, or a decision the plan did not settle. Report once at the end
- Long sessions cost the most: when the user moves to an unrelated task, suggest a new session and offer `/handoff`

## Project Structure

- A project's `CLAUDE.md` always lives at `.vscode/CLAUDE.md`, its deep-dive docs in `.vscode/docs/` (read on demand from the index in `CLAUDE.md`), and its settings, agents and skills in `.vscode/.claude/`. The repo-root `.claude/` only holds symlinks to them
- omp reads skills, commands and `CLAUDE.md` from `.claude/`; only agents need their own `.omp/agents` symlink
- Nothing AI- or agent-related may be visible in a committed repo: `.vscode/`, `.claude/`, `.omp/`, `.mcp.json` and tool output go in `.git/info/exclude`, never in `.gitignore`. Never create a root `CLAUDE.md` or `AGENTS.md`

## Memory

- Save non-obvious bugs, architectural decisions and recurring patterns, short and factual: no speculation, no session state; remove entries that turn out to be wrong
- Before relying on an entry, check it against the project's current docs and code: the current state always wins

## Commit Workflow

- ALWAYS use the `commit-message` skill to draft commit messages — never hand-write one ad hoc
- Before proposing any commit, run the `reviewer` agent on the staged diff and show its findings next to the proposed message. Fix nothing it reports without the user's ok
- In any repo: NEVER commit or push without the user's explicit authorization for that specific commit/push — a prior approval does not carry over to the next one, ask every time
- To bring a branch up to date with its base, always rebase, never merge: the team wants a linear history. A pushed branch then needs `git push --force-with-lease`, which the user runs

## Agents

- Delegate instead of doing it inline: build/tests → `tester`, a broken build → `build-fixer`, an approved plan step → `implementer`, emails → `email-writer`, Jira/chat drafts → `scribe`, logs or prod incidents → `incident-analyst`, questions about another system → `system-expert`, doc drift → `docs-keeper`
- Run independent agents in the background and in parallel; the main session plans, routes and reports
- Before a risky change to contracts, data or integrations run `/change-impact`; record lasting design decisions with `/adr`
- Legacy-to-modern migrations use the `modernize-feature` flow and its agents, reading the repo's `.vscode/docs/migration-guide.md`

## File Editing Safety

- Keep UTF-8 and Spanish accents (á, é, í, ó, ú, ñ) intact; tell sub-agents that write Spanish to do the same
- Don't re-read a file you already read unless it may have changed
- A Write/Edit shown as user-rejected may still have been applied: verify the file before continuing as if it had no effect

## Code Style

- Follow the project's architecture and conventions first (layers, interfaces, and patterns that the template or ArchUnit rules require)
- Outside of that, write the simplest solution that works; apply SOLID and design patterns only when they simplify

### Comments (any project)

- Only where the logic is truly non-obvious, in one short line. If it needs more, propose a shortened version and ask before writing it
- Never narrate the code ("// Step 1:", "// This method does X") or justify the design at length: explain that in chat
- Never compare with or cite other modules or projects ("a diferencia de Z", "mismo patrón usado en el servicio de pagos")
- Never leave doubts or traces of the request ("a confirmar en revisión", "confirmado por el usuario"): say them in chat

@RTK.md
