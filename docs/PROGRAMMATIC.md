Programmatic use
================

Run specific files and consume their report without using the CLI:

~~~~ arturo
import {unitt}!

report: unitt\run.jobs:2 ["specs/one.spec.art" "specs/two.spec.art"]
print unitt\render 'terminal report
print report\exitCode
~~~~

`unitt\run` accepts a path or a block of paths. It runs them in workers and
returns the same versioned document used by the JSON reporter. It does not
discover files or load project configuration. Its attributes are `.binary:`,
`.jobs:`, `.limit:`, `.case:`, `.only:`, `.exclude:`, `.unskip`, `.silent`,
`.failFast`, and `.onComplete:`. Invalid calls raise `unittExecutionError`.

~~~~ arturo
report: unitt\run.only:["api"].exclude:["slow"].unskip "specs/payments.spec.art"
json: unitt\render 'json report
~~~~

`unitt\render` returns a string without printing or exiting. Its `.output:`,
`.icons` and `.color` options control the terminal renderer. Within a test
file, `unitt\results` snapshots the current state and `unitt\finish` waits for
pending work and releases file fixtures.

See [plugin development](PLUGINS.md) for custom reporters and assertion
extensions.
