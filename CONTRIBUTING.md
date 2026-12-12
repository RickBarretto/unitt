# Contributing

Unitt targets Arturo 0.11. Install its package dependencies before working on the CLI.

```sh
arturo -p install climax 0.1.0
arturo -p install progressive 0.0.3
```

To get experimental `unitt` on terminal for screenshots, use:

```zsh
% alias unitt="arturo src/app.art"
```

The public DSL and `unitt` namespace live in `src/unitt.art`. `src/api` contains case execution, lifecycle management, result construction, worker orchestration, terminal rendering, events, settings and watch support. `src/app.art` connects discovery, configuration, progress and the CLI to those APIs.

Each test file runs in a worker. The parent collects its structured result in memory and renders the ordered report. Async cases cooperate within a file; file workers run concurrently. Plugin reporters receive the assembled document in the parent. See [plugin development](docs/PLUGINS.md) for the extension contract.

The `tests` directory covers the public API and runner behavior. Shell scripts exercise the CLI and worker integration; Arturo files exercise the DSL and result model. The CI workflow describes the supported platform matrix.
