Plugin development
==================

Plugins can define new test vocabulary, collect assertions and register
reporters. Reporters configured for the CLI load in the parent process. See the
[configuration guide](CONFIGURATION.md) for complete examples of loading a
local plugin and selecting a custom reporter.

Use `plugins` to make a DSL available to every spec without repeating its
import. For example, configure BDD in `config.art`:

~~~~ arturo
plugins: ["unitt-bdd"]
reporters: ["unitt-bdd/reporter"]
reporter: "bdd"
~~~~

In `unitt.toml`, the same worker setting is `plugins = ["unitt-bdd"]`.
Workers import the entries in order with `import ...!` after loading Unitt
and before executing the spec. An empty list disables plugin imports. A
failed import is reported as a file error and stops that worker before the spec
runs.

Import Unitt before registering extensions. Each worker has its own context.
The parent receives a single ordered report per file in memory. Explicit
scratch directories, snapshots and plugin outputs are independent of that
transport.

~~~~ arturo
import 'unitt!

unitt\registerReporter 'count $[report options][
    join @[report\summary\tests " cases"]
]

report: unitt\run.jobs:2 ["specs/one.art" "specs/two.art"]
print unitt\render 'count report
~~~~

`unitt\run` accepts one path or a block of paths and returns a dictionary
with the same fields as JSON v1. It takes `.binary`, `.jobs`, `.limit`,
`.case`, `.silent`, `.failFast`, `.plugins` and `.onComplete`. It runs the
specified files directly. Discovery and project configuration belong to the
CLI. Check `report\exitCode` for the outcome. Invalid invocation raises
`unittExecutionError`.

Renderers receive the document and a dictionary with `output`, `icons`
and `color`. They return a string. To use a custom renderer from the CLI,
put its registration in a separate file and load it in the parent via
`config.art`.

~~~~ arturo
reporters: ["./reporters/count.art"]
reporter: "count"
~~~~

`unitt\reporters` lists available names. Unknown names raise
`unittExtensionError`. The terminal and JSON renderers register through
the same API. Keep extension dependencies in the plugin's own package.

Inside a case, `unitt\record "has a title" true` records an assertion. Pass
JSON-safe `.details:` with a message or expected and actual strings for a diff.
`unitt\attach 'seed 42` stores a JSON-safe value on the case; `.append`
concatenates text.

`unitt\trial [expects -> n > 0]` collects isolated assertions and attachments.
Read `attempt\passed` and record the final outcome yourself.

Trials share the current fixture. They isolate reporting, so exploratory
failures do not change totals or emit assertion events. A thrown error
propagates. Operations requiring a case raise `unittDeclarationError`
outside one. Each case exposes `id`, `suiteId`, `code`, `attachments`,
`status`, `assertions` and `errors` in the result tree.

See [the extension examples](../tests/extensions.art) for a named BDD step,
an inline snapshot and a reproducible shrinking example. These examples
exercise the API for independently distributed plugins. Run
`arturo example/plugin-demo.art` for an offline event listener and DSL demo.


Lifecycle events
----------------

Unitt publishes suite, case, and assertion notifications through Arturo's
pub-sub system. Subscribe to the shared `unittEvent` event before declaring
tests; handlers receive a dictionary with an `event` name and the fields shown
below. Arturo runs event handlers on its next dispatcher tick.

~~~~ arturo
import {unitt}!

on.with:'notice unittEvent [
    if notice\event = "assertionFinished" [
        print [notice\description notice\passed]
    ]
]

describe "sample" [
    it "passes" [expects -> 1 = 1]
]
~~~~

The event names are `suiteStarted`, `suiteFinished`, `caseStarted`,
`caseFinished`, and `assertionFinished`. Payloads include descriptions,
skip/failure state, assertion counts, and the rendered assertion expression
where applicable. These notifications complement the result objects; they do
not replace them. Each payload carries an `id`. Assertion and case events
also include `suiteId` for correlation within a file.

| Event               | Payload fields                                   |
| ------------------- | ------------------------------------------------ |
| `suiteStarted`      | `description`                                    |
| `suiteFinished`     | `description`, `failed`, `cleanupErrors`         |
| `caseStarted`       | `description`, `skipped`                         |
| `caseFinished`      | `description`, `skipped`, `failed`, `assertions` |
| `assertionFinished` | `description`, `expression`, `passed`            |

CLI commands
------------

Add the command module to `commands` in `config.art`. Register a group,
then register commands in that group. The options block uses the Climax
option grammar. Include `'runner` to expose Unitt's test selection and
reporting options.

~~~~ arturo
unitt\registerCommandGroup 'demo "Example commands"
unitt\registerCommand 'demo 'run "Run selected tests" ['runner] $[options runTests][
    call var 'runTests @[options #[mode: "demo"]]
]
~~~~

Handlers receive parsed options and a runner function, and return an exit
status. The runner takes the options and a JSON-safe settings dictionary.
Worker plugins can read that dictionary through `unitt\pluginSettings`.

Assertion matchers
------------------

~~~~ arturo
unitt\registerMatcher 'below $[actual limit][actual < limit]

it "fits the limit" [
    expects.below: 10 -> 3 + 4
]
~~~~

Load matcher registrations in the workers through `plugins`. A matcher
receives the evaluated expression and the attribute value, and returns
a logical or a dictionary with `passed` and optional `details`.
