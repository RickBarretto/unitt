Writing tests
=============

The runner loads Unitt for you. Group related cases with `describe`. Each `it`
body records assertions with `expects`. `suite`, `test`, and `assert` are
equivalent names.

~~~~ arturo
describe "addition" [
    it "adds two numbers" [
        expects.be: 'equal? @[4 2 + 2]
    ]
]
~~~~

`expects` evaluates a block. Use `.be:`, `.to:` or `.with:` with a predicate
and its arguments to show the expression in the report. The expected value
comes first for equality diffs.

Use `it.skip` or `it.skip: condition` to skip a case. Add `.tags:` or
`.category:` with a label or block of labels to select cases from the CLI.
Parameterize a case with `.cases: #[args: [left right] rows: [[1 2] [3 4]]]`;
each row becomes a separate case.


Async cases
-----------

Use `it.async` or `test.async` for independent cases that wait on I/O. They run
as Arturo cooperative tasks, so I/O-bound cases can overlap within one file;
CPU-bound cases still run serially. Each case keeps its own assertion record
and per-case fixture lifecycle. Results stay in declaration order. A regular
case, suite end, or report waits for earlier async cases to finish.

At most eight async cases run concurrently per file by default. Use
`--limit 2` or `limit: 2` in configuration to change that bound. Only
`.async` cases await a task returned by the body. Setup and cleanup always
await returned tasks. Use an explicit `wait` in a synchronous case when needed.

~~~~ arturo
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
~~~~

Arturo copies the surrounding scope when each task starts. Treat mutable
objects shared between cases as shared state; use distinct values and fixtures
when cases need isolation.


Fixtures
--------

Use `lifetime [ setup resume cleanup ]` to share a fixture across a suite
or file. Add `.each` for a fresh fixture in each non-skipped case.
`resume` separates the setup and cleanup blocks. Enter fixtures in declaration
order and release them in reverse order, including when setup or a case raises.

Use `lifetime.each.scratch []` for a directory that lasts for the whole case,
or `lifetime.scratch []` to share one. An empty block is equivalent to
`[resume]`. For a directory that only needs to last for a single block,
use `scratch [ ... ]`. Both default to the binding `dir`.
`scratch.with: 'workspace` gives the block a different name.

~~~~ arturo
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
~~~~

Temporary directories are removed after cleanup, including on caught errors.
A worker that is forcibly terminated can leave its directories behind.


Standalone scripts
------------------

A test file can also run directly with Arturo. Add `import {unitt}!` at the top
when running it this way. Put the report inside `standalone?` so the CLI can
import the same file:

~~~~ arturo
if standalone? [
    unitt\report 'full
]
~~~~

Run `arturo specs/example.spec.art`. `unitt\report` finishes fixtures and exits
with the result. Use `.keep` to print a snapshot and continue; it leaves file
fixtures open. The modes are `'simple`, `'full`, and `'failures`; `'minimal` is
an alias for `'failures`. `unitt\results` returns a snapshot without printing.

Expression examples
-------------------

Use a standalone `examples` declaration at file scope or inside a suite.

~~~~ arturo
examples "arithmetic" [
    [1 + 2] ~> [3]
    [to :complex [3 3]] ~> [add 1+2i 2+1i]
    [div 1 0] ~> throws?
]
~~~~

Each row has its own case, fixtures, and rerun ID. Unitt reads `~>` at the
row separator position before scheduling cases. Expressions on either side
can use their own Arturo aliases. A bare `throws?` expects an Arturo error.
Use `.cases:` to bind rows of arguments to a shared test body.

`describe.async` makes cases in the suite asynchronous by default. Use
`it.sync` or `describe.sync` to override it and wait for earlier async cases.
`describe.skip` discovers cases and marks them skipped. Use `--unskip` to run
the cases and their fixtures. Suite tags and categories carry into nested cases.

Regression references
---------------------

~~~~ arturo
regression.pr: 18 "preserves the original result" [
    expects -> 1 + 1 = 2
]
~~~~

Use `.issue:` for an issue reference and `.github` or `.gitlab` to override
the configured provider. A GitLab `.pr:` points to a merge request.
