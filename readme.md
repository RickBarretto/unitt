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

Interactive terminal runs show progress as test files finish. The bar clears
before the report. Use `--progress=false` or set `progress: false` in `config.art`
to hide it. JSON and redirected output contain only the report.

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

### Asynchronous cases

Use `it.async` or `test.async` for independent cases that wait on I/O. They run
as Arturo cooperative tasks, so I/O-bound cases can overlap within one file;
CPU-bound cases still run serially. Each case keeps its own assertion record
and per-case fixture lifecycle. Results stay in declaration order. A regular
case, suite end, or report waits for earlier async cases to finish.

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
not replace them.

| Event | Payload fields |
| --- | --- |
| `suiteStarted` | `description` |
| `suiteFinished` | `description`, `failed`, `cleanupErrors` |
| `caseStarted` | `description`, `skipped` |
| `caseFinished` | `description`, `skipped`, `failed`, `assertions` |
| `assertionFinished` | `description`, `expression`, `passed` |

### Small plugins

Plugins can be ordinary Arturo files imported before the test declarations.
The progress reporter below adds its own output from lifecycle events. Run the
standalone example with `arturo example/plugin-demo.art` to see it alongside
Unitt's regular report.

```arturo
import ./{../src/unitt}!
import ./{plugins/progress}!
```

The `example/plugins/bdd.art` file shows a small BDD vocabulary: `scenario`
delegates to `it`, while `given` and `act` run setup/action blocks and `then`
records an assertion through `expects`. BDD syntax is an adapter over the
existing test API; it doesn't need to reimplement result collection or
fixture handling.

The current event interface is observational. A plugin can add progress or
custom output, but it cannot yet replace Unitt's built-in final report or
change the test result.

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
- `unitt\results: $[] :FileResult`:
    Returns the current state of the test-file. This may be used for debugging purposes or custom handling.

## Breaking Changes

There are some breaking changes from the latest major version, so make sure you've some time to change it before update.

1. Script Runner: now, you don't need to setup a script runner anymore. Just delete it. Arturo's package manager has included the feature of script entries for packages, so you can run it such as a common CLI application out-of the box, such like pipx and npx.
2. `test.prop`/`it.prop`: I've added this for property-based tests, but honestly this does absolutely nothing. This attribute just replaces `-` by a `~`. Your test description should be semantic enough to know if this is use-case based or property based. This also reduces a lot the complexity of the library, making it less error-prone.
3. `assert.static`/`expected.static`: This was added when I had no idea how well my evaluator would be. Now, I think this is mature enough to just don't use it at all. Static assertions are not that useful when debugging tests, either. If you need something similar, transform your expression into a `:string`.
4. `fatal`: This was very useful since then, but the way our architecture works now, I think this is kind-of useless. In summary: If some test has an uncaught exception, this stops unitt and shows you the error. For failing tests, you can use the `--clean` flag to show only failing specs.


> [!WARNING]
> Never import this lib as `.lean`, or this will break the current code. This happens due to the nature of Arturo (being concatenative),  and the way we importings are working right now. This may change in future.

---

> Background photo on ["At a Glance"](#at-a-glance) by [Luca Bravo](https://unsplash.com/@lucabravo?utm_content=creditCopyText&utm_medium=referral&utm_source=unsplash) on [Unsplash](https://unsplash.com/photos/boat-docked-near-house-VowIFDxogG4?utm_content=creditCopyText&utm_medium=referral&utm_source=unsplash)






