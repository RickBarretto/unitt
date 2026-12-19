Command line
============

Run `unitt` to discover `*.spec.art` files under `specs`. Pass option values as
separate arguments. `unitt --help` lists all options. The runner loads Unitt
before each test file. Use `unitt --version` or `unitt -v` to print its version.

See the [configuration guide](CONFIGURATION.md) for project settings, plugins,
and custom reporters.

Release archives
----------------

Download the archive for your OS and architecture from [GitHub Releases](https://github.com/RickBarretto/unitt/releases).
Extract it and keep the `unitt-runtime` directory next to the executable.
Unitt loads the worker from that directory and runs test files with `arturo`
on PATH by default. To test a newly built interpreter, select it explicitly:

~~~~ sh
unitt --binary /path/to/build/arturo --output failures
~~~~

Install any worker plugins and test dependencies for the selected interpreter.
Use the package-installed CLI if you need to load custom CLI reporters.


Parallel runs
-------------

Unitt runs up to four test files at a time and displays their results in path
order. Use `unitt --jobs 1` if files share state or have to run in order. Use
`unitt --fail-fast` to stop scheduling files after the first reported failure.
On Windows, files already running finish before Unitt reports the result. On
other platforms, Unitt cancels active workers.

Progress updates on one line during interactive terminal runs. The final bar
stays visible below the report. To hide it, run `unitt --no-progress` or set
`progress: false` in `config.art`.


Reproduce a failure
-------------------

The failure report includes a command you can paste into the terminal.
Run a whole file, add its case ID to isolate one example, or watch that
selection.

~~~~ sh
unitt --file specs/example.spec.art
unitt --file specs/example.spec.art --case u701487c49789
unitt --file specs/example.spec.art --watch
~~~~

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


Selecting tests by label
------------------------

Give a test one or more labels with `.tags:` or `.category:`. Both attributes
work on `it` and `test`. A label can be a word, literal or string, and names
are case-sensitive. Categories and tags belong to the same label set, so the
runner can select them with one consistent filter.

~~~~ arturo
describe "payments" [
    it.tags: [fast api] "accepts a payment" [expects -> true]
    it.category: 'integration "talks to the gateway" [expects -> true]
    it.skip.tags: [slow api] "retries a timeout" [expects -> true]
]
~~~~

Run cases with any requested label by passing a comma-separated list to
`--only` or `--with`. These options combine their lists. Add `--exclude` to
remove matching labels from the selection. `--unskip` runs selected cases
that carry `.skip`, including conditional skips.

~~~~ sh
unitt --only fast,api
unitt --with integration --exclude slow
unitt --only api --unskip
~~~~

Filters work with normal discovery, a single file, a specific case ID, JSON
reports, parallel execution and watch mode. For example, to run only API cases
in one file, including skipped cases, use:

~~~~ sh
unitt --file specs/payments.spec.art --only api --unskip
~~~~

A filtered-out case does not run its body or per-case fixtures, and does not
appear in totals. File and suite declarations still run, including shared
fixtures. A selection that matches no cases returns exit code 2. Case IDs are
assigned before filtering, so they remain stable when filter options change.
If a failed case was run with `--unskip`, its printed rerun command includes
that option.

Code using the programmatic runner can pass blocks of label strings:

~~~~ arturo
report: unitt\run.only:["api"].exclude:["slow"].unskip "specs/payments.spec.art"
~~~~


JSON reports
------------

Use `unitt --reporter json` to write one compact JSON report to standard output.
The versioned document includes the command exit code, aggregate and per-file
test/assertion counts, ordered suite trees, process errors, and fail-fast
counts. The `format` field is `unitt` and `version` is `1`. Failures still
produce a nonzero command exit code, so the output can be piped to CI tooling
while the process status remains meaningful. The `reporter` option can also be
set in `config.art` or `unitt.toml`.

Each file entry contains its path, process exit code, runner error (if any),
diagnostics, counts, and an ordered suite tree. Case nodes include their status,
assertion expressions and outcomes, and errors. The top-level summary uses the
same status and assertion counts as the terminal report. `runnerErrors` contains
configuration, discovery, and child-process errors with their stage and path.

The CLI returns `0` for a passing run, `1` for test failures or test errors, and
`2` for runner, configuration, or discovery errors. With `--silent`, assertion
failures still appear in the report but do not change a successful exit code.

~~~~ sh
unitt --reporter json > unitt-report.json
~~~~


Output in CI
------------

A non-interactive run prints the case tree and failure details without the
progress bar. For example, `unitt --file tests/diagnostics.art --no-color`
includes the following excerpt for a failed binary comparison:

~~~~ text
tests/diagnostics.art
  FAIL    binary
    equal? 66 6F 6F 66 6F 67
      Byte offset 0x0002  (3 vs 3 bytes)
      - 0x0000  66 6F 6F
      + 0x0000  66 6F 67
                      ^^
    unitt --file 'tests/diagnostics.art' --case u5573125a9ca0
~~~~

The command ends with the full test and assertion totals and returns exit
code 1. Case IDs depend on the declarations in the file. Use the command
printed by your own run when reproducing a failure.

For tools that consume results, choose JSON. Standard output contains a
single compact document. The following is a formatted excerpt from the same
run. Each assertion includes its expression and result. Failed comparisons
can also include typed expected and actual values and a collection path.

~~~~ json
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
~~~~

The excerpt omits `files`, `runnerErrors`, `cancelled` and `unstarted`.
To retain the complete report in CI, redirect stdout and let the exit status
indicate the outcome:

~~~~ sh
unitt --reporter json > unitt-report.json
~~~~

Assertion failures and test errors return 1. Runner, configuration and
discovery errors return 2. Diagnostic messages may also appear on stderr.
The compatibility fields in `unitt\results` are dictionaries in v4, and
JSON case nodes include IDs, source blocks, attachments and optional
structured assertion details. Consumers should allow these additional fields.
