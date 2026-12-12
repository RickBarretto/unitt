<h1 align="center">Unitt</h1>

<div align="center">
  <i>
    A lean unit-test tool for the <a href="https://github.com/arturo-lang/arturo/">Arturo Programming language</a>
  </i>
  <br><br><br>
  <img 
    alt="Arturo logo" 
    width="20" 
    src="./docs/arturo-light-mode.png#gh-light-mode-only"
  />
  <img 
    alt="Arturo logo" 
    width="20" 
    src="./docs/arturo-dark-mode.png#gh-dark-mode-only" 
  />
  <br>
  <b>~ CODE IS ART ~</b>
  <br><br>
</div>

<p align="center">
  <a href="https://github.com/RickBarretto/unitt/blob/master/LICENSE" style="text-decoration: none; display: inline-block;">
    <img src="https://img.shields.io/github/license/RickBarretto/unitt?style=for-the-badge" alt="License"/>
  </a> 
  <a href="https://github.com/arturo-lang/arturo" style="text-decoration: none; display: inline-block;">
    <img src="https://img.shields.io/badge/language-Arturo-6A156B.svg?style=for-the-badge" alt="Language"/>
  </a> 
  <a href="https://github.com/RickBarretto/unitt/actions" style="text-decoration: none; display: inline-block;">
    <img src="https://img.shields.io/github/actions/workflow/status/RickBarretto/unitt/test.yml?branch=master&style=for-the-badge" alt="Build Status"/>
  </a>
</p>

## At a Glance

<p align="center">
<img 
    alt="Running Unitt from terminal (v3)"
    width="720"
    src="./docs/running unitt - v3.png"
/>
</p>

## Trying Unitt

This branch targets Arturo 0.11 and compatible nightlies. Use v3 for Arturo
0.10.0. Until v4 is published, run the CLI from the checkout as shown below.

**Installation**

```
arturo -p install unitt
```

**Setup**

Create a `config.art` file on your project root:

```art
; Configuration for unitt

path: "specs"              ; Path to Tests
suffix: ".spec.art"        ; Test file's suffix
binary: "./bin/arturo"     ; Arturo Binary
```

**Running**

```
unitt
```

Run `unitt --help` for the available options. Pass option values as separate arguments. For example,
`unitt --path tests --suffix .test.art` selects a directory and file suffix.

When running Unitt from a source checkout, install its CLI dependencies first.

```sh
arturo -p install climax 0.1.0
arturo -p install progressive 0.0.3
```

### Running files in parallel

Unitt runs up to four test files at a time and displays their results in path order.
Use `unitt --jobs 1` if files share state or have to run in order. Use
`unitt --fail-fast` to stop scheduling files after the first reported failure.
On Windows, files already running finish before Unitt reports the result.
On other platforms, Unitt cancels active workers.

Set `jobs` or `failFast` in `config.art` or `unitt.toml` to change the defaults.
CLI options take priority over `config.art`, then `unitt.toml`.

Progress appears by default in interactive terminal runs and clears before the
report. To hide it, run `unitt --no-progress` or set `progress: false` in
`config.art`.

### Reproduce a failure

The failure report includes a command you can paste into the terminal.
Run a whole file, add its case ID to isolate one example, or watch that selection.

```sh
unitt --file specs/example.spec.art
unitt --file specs/example.spec.art --case u701487c49789
unitt --file specs/example.spec.art --watch
```

IDs distinguish duplicate descriptions and individual table rows. They are
scoped to a file and can change when declarations change. An unknown ID
returns exit code 2. The file and suite declarations still execute during
selection. Unselected cases skip their bodies and per-case fixtures.

`--watch` runs the terminal reporter, then polls Arturo sources and tests
for changes. It keeps the selection in memory, combines rapid edits, and
runs again after changes settle. Press Ctrl+C to stop.

For equality comparisons, put the expected value first. Unitt shows the
first differing line and column of text, hexadecimal byte offsets for
binary data, and a path for nested blocks and dictionaries. The terminal
shows bounded excerpts. JSON includes the operands of a failed comparison.

### Select tests by tag or category

Add `.tags:` or `.category:` to `it` or `test`. Each accepts one name or a
block of names. Names can be words, literals or strings and matching is
case-sensitive. Both attributes contribute to the same set of labels.

```arturo
describe "payments" [
    it.tags: [fast api] "accepts a payment" [expects -> true]
    it.category: 'integration "talks to the gateway" [expects -> true]
    it.skip.tags: [slow api] "retries a timeout" [expects -> true]
]
```

Use `--only` or `--with` to include cases matching any listed label. The two
options combine their lists. Separate multiple names with commas. Use
`--exclude` to omit matching cases, even if they also match an included
label. `--unskip` runs selected cases marked `.skip`, including conditional
skips. Without it, matching skipped cases remain skipped.

```sh
unitt --only fast,api
unitt --with integration --exclude slow
unitt --only api --unskip
unitt --file specs/payments.spec.art --only api --unskip
```

`--file` runs one specific file. Combine it with `--case` to select a case
ID from a report. Filters and `--unskip` also work with `--path`, parallel
workers, JSON and watch mode. Filtered-out cases and their per-case fixtures
are not run or counted. File and suite declarations, including shared
fixtures, still execute. A filter matching no cases returns exit code 2.
The case IDs remain the same when filters change.

Programmatic callers can pass blocks of strings using `unitt\run.only:`
and `unitt\run.exclude:`, along with `.unskip`:

```arturo
report: unitt\run.only:["api"].exclude:["slow"].unskip "specs/payments.spec.art"
```

### JSON reports

Use `unitt --reporter json` to write one compact JSON report to standard output.
The versioned document includes the command exit code, aggregate and per-file
test/assertion counts, ordered suite trees, process errors, and fail-fast counts.
The `format` field is `unitt` and `version` is `1`. Failures still produce a
nonzero command exit code, so the output can be piped to CI tooling while the
process status remains meaningful. The `reporter` option can also be set in
`config.art` or `unitt.toml`.

Each file entry contains its path, process exit code, runner error (if any),
diagnostics, counts, and an ordered suite tree. Case nodes include their status,
assertion expressions and outcomes, and errors. The top-level summary uses the
same status and assertion counts as the terminal report. `runnerErrors` contains
configuration, discovery, and child-process errors with their stage and path.

The CLI returns `0` for a passing run, `1` for test failures or test errors, and
`2` for runner, configuration, or discovery errors. With `--silent`, assertion
failures still appear in the report but do not change a successful exit code.

```sh
unitt --reporter json > unitt-report.json
```

### Output in CI

A non-interactive run prints the case tree and failure details without the
progress bar. For example, `unitt --file tests/diagnostics.art --no-color`
includes the following excerpt for a failed binary comparison:

```text
tests/diagnostics.art
  FAIL    binary
    equal? 66 6F 6F 66 6F 67
      Byte offset 0x0002  (3 vs 3 bytes)
      - 0x0000  66 6F 6F
      + 0x0000  66 6F 67
                      ^^
    unitt --file 'tests/diagnostics.art' --case u5573125a9ca0
```

The command ends with the full test and assertion totals and returns exit
code 1. Case IDs depend on the declarations in the file. Use the command
printed by your own run when reproducing a failure.

For tools that consume results, choose JSON. Standard output contains a
single compact document. The following is a formatted excerpt from the same
run. Each assertion includes its expression and result. Failed comparisons
can also include typed expected and actual values and a collection path.

```json
{
  "format": "unitt",
  "version": 1,
  "exitCode": 1,
  "summary": {
    "tests": 3,
    "passed": 0,
    "failed": 3,
    "error": 0,
    "skipped": 0,
    "pending": 0,
    "assertionsPassed": 0,
    "assertionsFailed": 9,
    "scopeErrors": 0,
    "fileErrors": 0
  }
}
```

The excerpt omits `files`, `runnerErrors`, `cancelled` and `unstarted`.
To retain the complete report in CI, redirect stdout and let the exit status
indicate the outcome:

```sh
unitt --reporter json > unitt-report.json
```

Assertion failures and test errors return 1. Runner, configuration and
discovery errors return 2. Diagnostic messages may also appear on stderr.
The compatibility fields in `unitt\results` are dictionaries in v4, and
JSON case nodes include IDs, source blocks, attachments and optional
structured assertion details. Consumers should allow these additional fields.

### Asynchronous cases

Use `it.async` or `test.async` for independent cases that wait on I/O. They run
as Arturo cooperative tasks, so I/O-bound cases can overlap within one file;
CPU-bound cases still run serially. Each case keeps its own assertion record
and per-case fixture lifecycle. Results stay in declaration order. A regular
case, suite end, or report waits for earlier async cases to finish.

At most eight async cases run concurrently per file by default. Use
`--limit 2` or `limit: 2` in configuration to change that bound. Only
`.async` cases await a task returned by the body. Setup and cleanup always
await returned tasks. Use an explicit `wait` in a synchronous case when needed.

```arturo
describe "two requests" [
    it.async "loads the first resource" [
        task: request.async "https://example.com/one" #[]
        response: wait task
        expects -> response\status = 200
    ]

    it.async "loads the second resource" [
        task: request.async "https://example.com/two" #[]
        response: wait task
        expects -> response\status = 200
    ]
]
```

Arturo copies the surrounding scope when each task starts. Treat mutable
objects shared between cases as shared state; use distinct values and fixtures
when cases need isolation.

### Testing code

A real example of tests:

```art
import {unitt}!

unix?: true

describe "binary appending" [
    it "should operate integers" [
        b: to :binary 0
        expects.be: 'equal? @[express 2 append b 1]
        expects.be: 'equal? @[express 1 b ++ 1]
    ]

    it "should return a binary" [
        b: to :binary 0
        expects.be: 'binary? @[append b 1]
        expects.be: 'binary? @[b ++ 1]
    ]
]

test.skip: unix? "split should deal with windows's paths" [
    expects.be: 'equal? @[
        ["." "splited" "path"]
        split.path ".\\splited\\path"
    ]
]

test "split should deal with unix path" [
    expects.be: 'equal? @[
        ["." "splited" "path"] 
        split.path "./splited/path"
    ]
]

if standalone? ::
    unitt\report 'full
```

This will show you:

```
======== example\example.spec.art ========

Describe: Module's Global Specs

    ⏩ split should deal with windows's paths

    ✅ split should deal with unix path
        ✅: equal? [. splited path] [. splited path]

Describe: binary appending

    ❌ - should operate integers
        ❌: equal? "2" 00 01
        ❌: equal? "1" 00 01

    ✅ - should return a binary
        ✅: binary? 00 01
        ✅: binary? 00 01


========== Summary ==========

  ⏏️    TOTAL: 5 assertions
  ✅  PASSED: 3 assertion
  ⏩ SKIPPED: 0 assertions
  ❌  FAILED: 2 assertion

========== ======= ==========

Some tests failed!
```

### Fixtures and temporary directories

Use `lifetime [ setup resume cleanup ]` to share a fixture across a suite
or file. Add `.each` for a fresh fixture in each non-skipped case.
`resume` separates the setup and cleanup blocks. Enter fixtures in declaration
order and release them in reverse order, including when setup or a case raises.

Use `lifetime.each.scratch []` for a directory that lasts for the whole case,
or `lifetime.scratch []` to share one. An empty block is equivalent to
`[resume]`. For a directory that only needs to last for a single block,
use `scratch [ ... ]`. Both default to the binding `dir`.
`scratch.with: 'workspace` gives the block a different name.

```arturo
import {unitt}!

describe "report files" [
    lifetime.each.scratch []

    it "writes to the directory owned by the case" [
        report: join.path @[dir "report.txt"]
        write "ready" report
        expects.to: 'equal? @["ready" read.file report]
    ]

    it "can create a second directory for one operation" [
        scratch.with: 'workspace [
            expects -> directory? workspace
            expects -> workspace <> dir
        ]
    ]
]

if standalone? [
    unitt\report 'full
]
```

Temporary directories are removed after cleanup, including on caught errors.
A worker that is forcibly terminated can leave its directories behind.

### Lifecycle events

Unitt publishes suite, case, and assertion notifications through Arturo's
pub-sub system. Subscribe to the shared `unittEvent` event before declaring
tests; handlers receive a dictionary with an `event` name and the fields shown
below. Arturo runs event handlers on its next dispatcher tick.

```arturo
import {unitt}!

on.with:'notice unittEvent [
    if notice\event = "assertionFinished" [
        print [notice\description notice\passed]
    ]
]

describe "sample" [
    it "passes" [expects -> 1 = 1]
]
```

The event names are `suiteStarted`, `suiteFinished`, `caseStarted`,
`caseFinished`, and `assertionFinished`. Payloads include descriptions,
skip/failure state, assertion counts, and the rendered assertion expression
where applicable. These notifications complement the result objects; they do
not replace them. Each payload carries an `id`. Assertion and case events
also include `suiteId` for correlation within a file.

| Event | Payload fields |
| --- | --- |
| `suiteStarted` | `description` |
| `suiteFinished` | `description`, `failed`, `cleanupErrors` |
| `caseStarted` | `description`, `skipped` |
| `caseFinished` | `description`, `skipped`, `failed`, `assertions` |
| `assertionFinished` | `description`, `expression`, `passed` |

### Plugins and programmatic use

Import Unitt before registering extensions. Each worker has its own context.
The parent receives a single ordered report per file in memory. Explicit
scratch directories, snapshots and plugin outputs are independent of that
transport.

```arturo
import 'unitt!

unitt\registerReporter 'count $[report options][
    join @[report\summary\tests " cases"]
]

report: unitt\run.jobs:2 ["specs/one.art" "specs/two.art"]
print unitt\render 'count report
```

`unitt\run` accepts one path or a block of paths and returns a dictionary
with the same fields as JSON v1. It takes `.binary`, `.jobs`, `.limit`,
`.case`, `.silent`, `.failFast` and `.onComplete`. It runs the specified
files directly. Discovery and project configuration belong to the CLI.
Check `report\exitCode` for the outcome. Invalid invocation raises
`unittExecutionError`.

Renderers receive the document and a dictionary with `output`, `icons`
and `color`. They return a string. To use a custom renderer from the CLI,
put its registration in a separate file and load it in the parent via
`config.art`.

```arturo
reporters: ["./reporters/count.art"]
reporter: "count"
```

`unitt\reporters` lists available names. Unknown names raise
`unittExtensionError`. The terminal and JSON renderers register through
the same API. Keep extension dependencies in the plugin's own package.

| Inside a case | Effect |
|---|---|
| `unitt\record "has a title" true` | Record one assertion. Supply JSON-safe `.details:` with a message or expected and actual strings for a diff. |
| `unitt\attach 'seed 42` | Store a JSON-safe value on the case. Use `.append` to concatenate text. |
| `attempt: unitt\trial [expects -> n > 0]` | Collect isolated assertions and attachments. Read `attempt\passed` and record the final outcome yourself. |

Trials share the current fixture. They isolate reporting, so exploratory
failures do not change totals or emit assertion events. A thrown error
propagates. Operations requiring a case raise `unittDeclarationError`
outside one. Each case exposes `id`, `suiteId`, `code`, `attachments`,
`status`, `assertions` and `errors` in the result tree.

See [the extension contracts](tests/extensions.art) for a named BDD step,
an inline snapshot and a reproducible shrinking example. These examples
exercise the API for independently distributed plugins. Run
`arturo example/plugin-demo.art` for an offline event listener and DSL demo.

## Documentation

### *Compatibility*

Unitt supports both: XUnit and RSpec-like syntax:
* The 1st version was heavily influenced by XUnit.
* The 2nd one introduced a RSpec-inspired syntax alternatively, which is now the recommended one.

### *RSpec-ish API*

- `describe: $[description :string tests :block]`:
    Groups tests around some feature.
- `it: $[description :string, testCase :block]`:
    The test case itself, you need to pass a clear description to it,
    And the logic that you're trying to assert.
    - `.skip :logical`:
        Skips tests for some condition. 
        Will just skip if no condition is provided.
- `expects: $[condition :block]`:
    A function that is only available inside the `it`/`test` case,
    makes an assertion given the `condition`.
    - `.to :literal` (or `.be`)
        Uses some function to evaluate the statement.
        This helps to show the function name on display, 
        instead of a `true`/`false`.

### *XUnit-ish API*

- `test: $[description :string, testCase :block]`:
    The same as `it`. 
    - `.skip :logical`
- `assert: $[condition :block]`:
    The same as `expects`
    - `.with`
        The same as `.to` and `.be`
- `suite: $[description :string tests :block]`:
    The same as `describe`.

### Standalone? scripts

You can also run your tests directly, without using `unitt` CLI.
To ensure this will work for both, `unitt` and `arturo` invokation,
put this under a `if standalone? ::` block.

- `unitt\report: $[mode :literal]`:
    Reports the tests on your terminal.
    - `mode`:
        - `'full`: Shows all tests and summary
        - `'minimal`: Shows failed tests and summary
    - options:
        - `.keep`: Keep running the current script. 
            Otherwise, this will exit the current script with the proper exit code.
- `unitt\results: $[] :dictionary`:
    Returns the current state of the test-file. This may be used for debugging purposes or custom handling.

## Migrating to v4

- Keep `describe`, `it`, `expects`, `suite`, `test`, `assert` and existing fixture declarations.
- Use `unitt\results` for a fresh dictionary snapshot. The ordered `tree` and `counts` distinguish pending, skipped and errored cases. The compatibility fields `standalone`, `specs` and `summary` count assertions as before.
- Replace direct references to internal types, result files and rendering helpers with `unitt\run` and `unitt\render`. A normal import exposes the DSL, the namespace, lifecycle event and public errors.
- Use `--reporter json` for machine output. Individual test failures exit with code 1. Runner errors exit with code 2.
- For integration testing, run `ARTCISM_CHECKOUT=/path/to/artcism bash tests/package.sh` with the matching v4 adapter checkout. This stages Unitt in a disposable package cache.

---

> Background photo on ["At a Glance"](#at-a-glance) by [Luca Bravo](https://unsplash.com/@lucabravo?utm_content=creditCopyText&utm_medium=referral&utm_source=unsplash) on [Unsplash](https://unsplash.com/photos/boat-docked-near-house-VowIFDxogG4?utm_content=creditCopyText&utm_medium=referral&utm_source=unsplash)
