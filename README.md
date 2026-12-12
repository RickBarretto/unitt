<h1 align="center">Unitt</h1>

<p align="center"><i>Unit testing for Arturo.</i></p>

```arturo
import {unitt}!

slug: $[title :string][replace (lower title) " " "-"]

describe "Article slugs" [
    it.tags: 'fast "joins words with hyphens" [
        expects.be: 'equal? @["hello-arturo" slug "Hello Arturo"]
    ]
]
```

<p align="center">
    <img src="./docs/arturo-light-mode.png#gh-light-mode-only" width="20" alt="Arturo logo" />
    <img src="./docs/arturo-dark-mode.png#gh-dark-mode-only" width="20" alt="Arturo logo" />
    <br />
    <a href="https://arturo-lang.io/"><img src="https://img.shields.io/badge/Arturo-0.11-6A156B?style=flat&amp;labelColor=000000" alt="Arturo 0.11" /></a>
    &nbsp;
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-000000?style=flat" alt="MIT License" /></a>
</p>

[Quick start](#quick-start) · [Run tests](#run-tests) · [Write tests](#write-tests) ·
[Use from Arturo](#use-from-arturo) · [Documentation](#documentation)

**See what failed.** Unitt pinpoints changes in text, binary data, and nested values, then prints a command to rerun the failing case.

**Run files in parallel.** Use `.async` for cases that can overlap while waiting on I/O, and `--watch` to rerun your selection as you edit.

**Get results in Arturo or JSON.** Feed results into your own scripts or CI. Plugins can add assertions and reporters.

## Quick start

Install Unitt with Arturo 0.11. Save the example above as `specs/slug.spec.art`, then run `unitt` from your project root.

```sh
arturo -p install unitt
unitt
```

Unitt discovers files ending in `.spec.art` under `specs` by default. `describe` groups related cases, `it` names a case, and `expects` records an assertion. For equality checks, put the expected value first so the report shows a diff in the right direction.

## At a glance

<p align="center">
    <img src="./docs/unitt-terminal.png" width="720" alt="Unitt reporting passing, skipped, and failing cases in a terminal, with a command to rerun the failure." />
</p>

Change the separator in `slug` to `_` and run the example again. The report points to the first difference and includes the command for that case.

```text
specs/slug.spec.art
  Article slugs
    FAIL    joins words with hyphens
      equal? "hello-arturo" "hello_arturo"
        Line 1, column 6
        - "hello-arturo"
        + "hello_arturo"
      unitt --file 'specs/slug.spec.art' --case u29e17ee32ac1

1 tests       0 passed · 1 failed · 0 error · 0 skipped · 0 pending
1 assertions  0 passed · 1 failed
Some tests failed!
```

## Run tests

`--file` runs one file. `--only` selects cases with any of the requested tags or categories, and `--exclude` removes matching cases. Add `--unskip` to run skipped cases in the same selection.

```sh
unitt --file specs/slug.spec.art
unitt --only fast
unitt --only fast,api --exclude slow
unitt --only fast --unskip
unitt --file specs/slug.spec.art --watch
```

Use `--failed-only` to focus on failures and errors. In CI, `--reporter json` writes one report to standard output and preserves the exit status. A passing run returns `0`, test failures and errors return `1`, and runner errors return `2`.

```sh
unitt --reporter json > unitt-report.json
```

## Write tests

Add this case to the example file to check several inputs with one body. Each row gets its own result and can be rerun on its own.

```arturo
it.cases: #[
    args: [title expected]
    rows: [["Release Notes" "release-notes"] ["Arturo" "arturo"]]
] "formats article titles" [
    expects.be: 'equal? @[expected slug title]
]
```

Use `lifetime.each` for setup and cleanup around every case, or `lifetime.each.scratch` when each case needs a temporary directory. Use `.async` on a case that should overlap with others or await a task returned from its body. The `suite`, `test`, and `assert` names are available for projects that use the xUnit style.

## Use from Arturo

Call `unitt\run` with the files you want to run. It returns the same report as the JSON reporter, so your script can inspect the results, decide what to do on failure, or format the report with `unitt\render`.

```arturo
import {unitt}!

report: unitt\run.only: ["fast"] "specs/slug.spec.art"
print unitt\render 'terminal report
```

To make a test file runnable on its own, add `if standalone? [unitt\report 'simple]` at the end. Then run `arturo specs/slug.spec.art` directly.

## Documentation

| Looking for… | Read |
| --- | --- |
| Test selection, watch mode, configuration, and CI output | [CLI guide](docs/CLI.md) |
| Assertions, fixtures, async cases, and standalone scripts | [Test API](docs/API.md) |
| Running files and handling reports from Arturo | [Programmatic use](docs/PROGRAMMATIC.md) |
| Custom assertions, reporters, and lifecycle events | [Plugin API](docs/PLUGINS.md) |
| What changes when upgrading from v2 or v3 | [Migration guide](docs/MIGRATION.md) |
| How Unitt is built and how to contribute | [Contributing](CONTRIBUTING.md) |

[Changelog](CHANGELOG.md) · [MIT License](LICENSE)
