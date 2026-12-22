Configuration
=============

Configure test discovery
------------------------

Put `config.art` in the directory where you run `unitt`, typically your
project root. Use top-level Arturo assignments and include only the settings
you want to change. For example, this configuration discovers `*.test.art`
files under `tests` and runs up to two files at a time.

~~~~ arturo
path: "tests"
suffix: ".test.art"
jobs: 2
~~~~

Unitt starts with its built-in defaults, then applies `unitt.toml`,
`config.art`, and explicit CLI options in that order. Each source overrides
individual settings. The TOML file takes the same keys, using TOML syntax
such as `jobs = 2`.

`--file` bypasses discovery, so `path` and `suffix` have no effect on
that run.


Load a plugin in every test file
--------------------------------

Use `plugins` when several specs need the same helpers or DSL. Each worker
loads Unitt, imports the listed modules in order, then loads its spec. A
failed plugin import stops that worker before it runs the spec.

Save this helper as `support/smoke.art`.

~~~~ arturo
smokeTest: $[name body][
    it.tags: 'smoke name [do body]
]
~~~~

Add the following assignment to `config.art`. Run the example from the
directory containing `config.art` and `support`.

~~~~ arturo
plugins: ["./support/smoke.art"]
~~~~

With the default discovery settings, save this spec as `specs/status.spec.art`
and run `unitt --only smoke`.

~~~~ arturo
smokeTest "service status is ready" [
    expects -> "ready" = lower "READY"
]
~~~~

For an installed package, use its import name as the string in `plugins`.
Use `plugins: []` to clear a list inherited from `unitt.toml`.


Load and select a custom reporter
---------------------------------

Use `reporters` to import modules in the CLI process. Set `reporter` to the
name the module registers. Save this example as `reporters/count.art`.

~~~~ arturo
unitt\registerReporter 'count $[report options][
    join @["Cases run " report\summary\tests]
]
~~~~

Add both assignments to `config.art` and run `unitt`. With the smoke spec
above as the only test, the reporter prints `Cases run 1`.

~~~~ arturo
reporters: ["./reporters/count.art"]
reporter: "count"
~~~~

Use `unitt --reporter json` to select the built-in JSON reporter for a single
run. See [Plugin development](PLUGINS.md) for the extension API.


Settings reference
------------------

| Setting     | Default       | Effect                                                                                                           |
| ----------- | ------------- | ---------------------------------------------------------------------------------------------------------------- |
| `path`      | `"specs"`     | Directory to search recursively.                                                                                 |
| `suffix`    | `".spec.art"` | Filename suffix to match during discovery.                                                                       |
| `binary`    | `"arturo"`    | Arturo executable used to run test files.                                                                        |
| `jobs`      | `4`           | Maximum concurrent test files. Use a positive integer.                                                           |
| `limit`     | `8`           | Maximum concurrent async cases per file. Use a positive integer.                                                 |
| `failFast`  | `false`       | Stop scheduling files after the first reported failure.                                                          |
| `clean`     | `false`       | Show only failures and errors in the terminal report.                                                            |
| `silent`    | `false`       | Keep assertion failures in the report while ignoring them for the exit status.                                   |
| `progress`  | `true`        | Show progress when the interactive terminal has enough room.                                                     |
| `reporter`  | `"terminal"`  | Report format. Use `"terminal"`, `"json"`, or a registered reporter name. Watch mode uses the terminal reporter. |
| `reporters` | `[]`          | Block of reporter modules to import in the CLI process.                                                          |
| `plugins`   | `[]`          | Block of plugin module strings to import in each worker before running its spec.                                 |

Command plugins and regression references
-----------------------------------------

~~~~ arturo
commands: ["./plugins/commands.art"]
regression: #[provider: "github" repository: "owner/repo" lookup: true]
~~~~

Command plugins run in the CLI process before argument parsing. Configure
worker extensions in `plugins`. Set `lookup: false` to keep regression links
without requesting titles and states from the hosting platform.
