# Unitt v4

Unitt should make it easy to run the whole suite and see what needs fixing. Today, a single crashing file can stop the run before you learn whether the rest of the suite passes. The runner can even print an uncaught error and exit successfully. That makes the terminal output and the CI result tell different stories. It also makes debugging needlessly iterative for developers and coding agents, who have to fix one error and rerun the suite to find the next.

## What v3 makes harder than it needs to be

- **Every file waits for the previous one.** Independent files run serially, even when they could run at the same time. The CLI also recreates `.unitt/`, tests repeatedly update JSON on disk, and the CLI reads it back to build the report. Two runs in the same checkout share that directory.
- **Some basic test behavior is surprising.** A skipped case still runs its body and can produce side effects. An early read of `unitt\results` can cache a snapshot that misses later cases. Those are easy mistakes to make even when the tests look right.
- **Tests have to manage their own resource cleanup.** If every case opens a connection or creates files, it also has to remember to release them. Separate setup and cleanup declarations would still let someone add one and forget the other. Pairing them at the point of declaration makes the resource’s lifetime visible in review.
- **The runner is hard to extend in pieces.** The DSL tracks the active suite and case as shared mutable state, result objects also format output, and the CLI depends on the layout of the result files. A new way to describe tests, such as BDD, should be able to reuse assertions and fixtures without inheriting those dependencies.

## What a v4 run should feel like

Run `unitt` and get one complete report, with failed assertions and file errors tied to the files that produced them. Run up to four files in parallel by default and keep the final report in a stable order. Use `--jobs 1` for suites that deliberately share external state. Use `--fail-fast` when a CI job should stop early to save time and compute. A file that crashes must make the command fail, even if the other files pass.

Within a file, ordinary cases keep their declaration order. Use `it.async` when independent cases spend time waiting on I/O and can overlap. (`test.async` remains an alias.) Each case gets its own assertion collector and fixture lifecycle. Unitt joins outstanding cases at suite boundaries and before synchronous cases or reporting. File-level subprocesses provide parallel execution. Async cases use Arturo’s cooperative tasks within a file. [Arturo Tasks documentation](https://arturo-lang.io/latest/documentation/library/tasks)

## Keep resource ownership in the test

`lifetime.each` puts setup and cleanup in a single block, with `resume` marking where the case runs. Plain `lifetime` shares a fixture across a suite or file. Unitt checks that both halves are present when the fixture is declared and unwinds entered fixtures in reverse order, including after a test error. Fixtures that can fail partway through setup can initialize their resource bindings and guard cleanup, as in this example.

```arturo
describe "a connection" [
    lifetime.each [
        connection: null
        connection: openConnection
        resume
        unless null? connection [closeConnection connection]
    ]

    it "can answer a request" [
        expects -> requestSucceeded? connection
    ]
]
```

For a test that just needs somewhere to write, `scratch [ ... ]` provides a unique temporary directory as `dir` and removes it when the block finishes, including after a caught error. Use `lifetime.each.scratch []` when the directory should last for the whole case. Both leave the working directory alone so parallel cases can each use their own files. Cleanup runs while the worker can still execute, so a forcefully cancelled worker can leave resources behind.

- [x] Verify that an async case creates and cleans up its scratch directory on Linux with the patched Arturo build. [Arturo PR #2819](https://github.com/arturo-lang/arturo/pull/2819)
- [ ] Exercise async scratch in Arturo's own Unitt suite once CI uses a build with the fix.

Data-driven cases compose with `it`/`test` through an attribute, preserving the existing two positional arguments. Each row is reported as an independent test result:

```arturo
it.cases: #[
    args: [word part]
    rows: [
        ["Arturo" "Art"]
        ["arturo" "t"]
        ["Ⅹ century" "Ⅹ"]
        ["friendship" "ship"]
    ]
] "string contains substrings" [
    expects -> contains? word part
]
```

Bind row values to the words in `args` before each case's fixtures run. Each row must have exactly one value per argument. Unitt checks the whole table before starting a row. `.cases` composes with `.async` and `.skip`.

## What changes underneath

Move to Arturo 0.11 for v4 and keep v3 available for Arturo 0.10. `describe`/`it`/`expects` are the canonical RSpec-style API. `suite`/`test`/`assert` remain aliases with the same behavior and attribute support, so existing tests keep working. New examples, internal code, and downstream integrations use the canonical names. Standalone reports and programmatic results remain available.

## Internal organization

Organize the library around cohesive Arturo objects and small, focused modules: the public DSL, run and scope handling, assertions and results, execution, reporters, CLI, lifecycle, and events. Keep `src/unitt.art` as the public entry point and avoid growing it into a monolith. Follow Progressive's practice of using a clear entry point, separating cohesive objects, grouping implementation helpers inside their owning module, and consuming attributes at the start of public calls. Unitt may use more files because its execution and reporting domains are broader. Remove global active-case/suite pointers and duplicate cached state; pass or own the minimum necessary run state explicitly. Avoid underscore-prefixed pseudo-private functions and accidental helper exports. [Progressive source organization](https://github.com/drkameleon/progressive.art/tree/main/src)

Give each file one execution context. The file and each suite own their fixtures, pending tasks, and completed cases. A suite waits for its tasks before releasing its fixtures, even if its body throws. Each async case collects its own assertions. Keep results in memory and send one final result from each child process to the CLI. Keep execution, aggregation, and terminal formatting separate. Publish suite, case, and assertion events through Arturo’s pub-sub so listeners and future plugins can observe execution without owning its outcome. A future BDD plugin can then map a scenario onto the same case, fixture, and assertion operations. BDD follows once that core is in place. [Arturo Events documentation](https://arturo-lang.io/latest/documentation/library/events)

## Terminal reports

The default `--output simple` lists each case and expands failures. Use `--output full` for every assertion and `--output failures` (also `--failed-only` or `--clean`) for problems and their containing suites. These views share the same totals. Cases that finish without assertions are pending. Use `--icons` for emoji labels and `--no-color` to disable ANSI color.
