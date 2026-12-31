# Coding Style

- Functions under ~50 lines, files under ~800, nesting no deeper than 4 levels
- Handle errors explicitly at every level; never swallow an exception
- Validate input at system boundaries (APIs, files, external data); fail fast with a clear message
- No hardcoded values that belong in constants or config
- Before writing something new, reuse in this order: a helper already in the repo, the standard library or platform, an installed dependency. No new dependency for a few lines
- Bug fix: find every caller of the function first, then fix the cause once in the shared code, not in one caller
- New non-trivial logic (branch, parser, money, security) leaves at least one test that fails when it breaks
- Skip options and flexibility nobody asked for; say in one line what was left out or not checked
- Before committing: no secrets in code, parameterized SQL, error messages that don't leak sensitive data
- Before a large refactor, run `/compact` or `/clear` instead of starting it with the context nearly full
