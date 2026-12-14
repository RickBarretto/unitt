Migrating to v4
===============

Unitt v4 targets Arturo 0.11. The familiar `describe`, `it`, `expects`,
`suite`, `test`, and `assert` names remain available. Existing standalone
scripts can still call `unitt\report`.


From v2
-------

Keep the XUnit style (`suite`, `test`, `assert`) or adopt `describe`, `it`, and
`expects` incrementally. Check custom integrations and report parsing as
described below.


From v3
-------

Reports now describe tests and assertions separately, with ordered suite trees,
case IDs, and distinct skipped, pending, and error states. Do not parse the old
terminal output. Use `unitt --reporter json` or `unitt\run` for structured
results. `unitt\results` returns a fresh dictionary snapshot; its `standalone`,
`specs`, and `summary` compatibility fields retain assertion counts.

Replace references to internal types, result files, and rendering helpers with
`unitt\run` and `unitt\render`. Unitt no longer creates `.unitt` result files.
Integrations that require output files should write them explicitly. Exit codes
are 0 for success, 1 for test failures or errors, and 2 for runner errors.

Regular `it` remains synchronous. Use `it.async` when the body must await a
returned task or overlap with other async cases. See [the test API](API.md) and
[programmatic use](PROGRAMMATIC.md).
