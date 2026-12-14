<h1 align="center"><i>describe ❛<b>unitt</b>❜</i></h1>

<p align="center">
    <i>Get what you <b>expects</b>.</i>
    <br><br><br>
    <img src="./docs/arturo-light-mode.png#gh-light-mode-only" alt="Arturo logo" width="20" />
    <img src="./docs/arturo-dark-mode.png#gh-dark-mode-only" alt="Arturo logo" width="20" />
    <br>
    <b>~ CODE IS ART ~</b>
    <br><br>
</p>

<p align="center">
    <a href="https://arturo-lang.io/"><img src="https://img.shields.io/badge/language-Arturo-000000?style=flat&amp;colorA=000000&amp;colorB=000000" alt="Language: Arturo" /></a>
    &nbsp;
    <a href="LICENSE"><img src="https://img.shields.io/github/license/RickBarretto/unitt?style=flat&amp;colorA=000000&amp;colorB=000000" alt="MIT License" /></a>
    &nbsp;
    <a href="https://github.com/RickBarretto/unitt/actions"><img src="https://img.shields.io/github/actions/workflow/status/RickBarretto/unitt/test.yml?style=flat&amp;colorA=000000&amp;colorB=000000" alt="CI status" /></a>
</p>

Write unit tests with Arturo blocks. Unitt runs test files in parallel and
gives you a diff and a rerun command when a case fails.

~~~~ arturo
slug: $[title :string][replace (lower title) " " "-"]

describe "Article slugs" [
    it.tags: 'fast "joins words with hyphens" [
        expects.be: 'equal? @["hello-arturo" slug "Hello Arturo"]
    ]
]
~~~~

> [!IMPORTANT]
> Requires **Arturo 0.11**. By default, Unitt discovers files ending in
> `.spec.art` under `specs`.

[At a glance](#at-a-glance) · [Installation](#installation) ·
[Quick start](#quick-start) · [Run tests](#run-tests) ·
[Write tests](#write-tests) · [Use from Arturo](#use-from-arturo) ·
[Documentation](#documentation)


At a glance
-----------

<p align="center">
    <img src="./docs/unitt-terminal.png" width="720" alt="Unitt reporting passing, skipped, and failing cases in a terminal, with a command to rerun the failure." />
</p>

The terminal report shows each case and gives you a command to rerun a failure.


Installation
------------

~~~~ sh
arturo -p install unitt
~~~~


Quick start
-----------

Save the opening example as `specs/slug.spec.art` and run `unitt` from your
project root. `describe` groups cases, `it` names a case, and `expects` records
an assertion. For equality checks, put the expected value first so the diff
shows the expected value before the actual one.

Change the separator in `slug` to `_` and run the example again. The report
points to the first difference and includes the command for that case.

~~~~ text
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
~~~~


Run tests
---------

`--file` runs one file. `--only` selects cases with any of the requested tags
or categories, and `--exclude` removes matching cases. Add `--unskip` to run
skipped cases in the same selection.

~~~~ sh
unitt --file specs/slug.spec.art
unitt --only fast
unitt --only fast,api --exclude slow
unitt --only fast --unskip
unitt --file specs/slug.spec.art --watch
~~~~

Use `--failed-only` to focus on failures and errors. In CI, `--reporter json`
writes one report to standard output and preserves the exit status. A passing
run returns `0`, test failures and errors return `1`, and runner errors return
`2`.

~~~~ sh
unitt --reporter json > unitt-report.json
~~~~


Write tests
-----------

Add this case to the example file to check several inputs with one body. Each
row gets its own result and can be rerun on its own.

~~~~ arturo
it.cases: #[
    args: [title expected]
    rows: [["Release Notes" "release-notes"] ["Arturo" "arturo"]]
] "formats article titles" [
    expects.be: 'equal? @[expected slug title]
]
~~~~

Use `lifetime.each` for setup and cleanup around every case, or
`lifetime.each.scratch` when each case needs a temporary directory. Use
`.async` on a case that should overlap with others or await a task returned
from its body. The `suite`, `test`, and `assert` names are available for
projects that use the xUnit style.


Use from Arturo
---------------

Call `unitt\run` with the files you want to run. It returns the same report as
the JSON reporter, so your script can inspect the results, decide what to do on
failure, or format the report with `unitt\render`.

~~~~ arturo
import {unitt}!

report: unitt\run.only: ["fast"] "specs/slug.spec.art"
print unitt\render 'terminal report
~~~~

To make a test file runnable on its own, start it with `import {unitt}!` and
add `if standalone? [unitt\report 'simple]` at the end. Then run
`arturo specs/slug.spec.art` directly.


Documentation
-------------

| Looking for…                                              | Read                                         |
| --------------------------------------------------------- | -------------------------------------------- |
| Test selection, watch mode, and CI output                 | [CLI guide](docs/CLI.md)                     |
| Project settings, plugin imports, and reporter setup      | [Configuration guide](docs/CONFIGURATION.md) |
| Assertions, fixtures, async cases, and standalone scripts | [Test API](docs/API.md)                      |
| Running files and handling reports from Arturo            | [Programmatic use](docs/PROGRAMMATIC.md)     |
| Custom assertions, reporters, and lifecycle events        | [Plugin API](docs/PLUGINS.md)                |
| What changes when upgrading from v2 or v3                 | [Migration guide](docs/MIGRATION.md)         |
| How Unitt is built and how to contribute                  | [Contributing](CONTRIBUTING.md)              |

[Changelog](CHANGELOG.md) · [MIT License](LICENSE)
