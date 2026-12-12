# Unitt

Lean testing for Arturo. Write a test, run it, and get a report you can act on.

```arturo
import {unitt}!

describe "addition" [
    it "adds two numbers" [
        expects.be: 'equal? @[4 2 + 2]
    ]
]
```

Save this as `specs/math.spec.art`, then install Unitt and run it:

```sh
arturo -p install unitt
unitt
```

<img alt="Unitt running a test file in an Ubuntu terminal" src="./docs/unitt-terminal.png" width="720" />

Unitt runs files in parallel, overlaps async cases, and reports failures with useful diffs and a copyable command to rerun the case. Select tests by tag, run skipped cases on demand, or keep a selection running with watch mode. Results can also be consumed as JSON or through the Arturo API.

```sh
unitt --file specs/math.spec.art
unitt --only fast,api --exclude slow
unitt --only api --unskip
unitt --watch
unitt --reporter json > report.json
```

Use `it.async` for asynchronous cases, `.cases:` for tables of inputs, and `lifetime` for setup and cleanup. The familiar `suite`, `test`, and `assert` names are also available.

Explore the [test API](docs/API.md), [CLI and configuration](docs/CLI.md), [programmatic runner](docs/PROGRAMMATIC.md), and [plugin API](docs/PLUGINS.md). Upgrading? Read the [v2 and v3 migration guide](docs/MIGRATION.md). Contributors can find the architecture in [CONTRIBUTING.md](CONTRIBUTING.md).

[Changelog](CHANGELOG.md) · [License](LICENSE)
