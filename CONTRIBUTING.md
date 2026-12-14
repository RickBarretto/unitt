Contributing
============

Unitt targets Arturo 0.11. Install its package dependencies before working on
the CLI.

~~~~ sh
arturo -p install climax 0.1.0
arturo -p install progressive 0.0.3
~~~~

To get experimental `unitt` on terminal for screenshots, use:

~~~~ zsh
% alias unitt="arturo src/app.art"
~~~~

The public DSL and `unitt` namespace live in `src/unitt.art`. `src/api`
contains case execution, lifecycle management, result construction, worker
orchestration, terminal rendering, events, settings and watch support.
`src/app.art` connects discovery, configuration, progress and the CLI to those
APIs.

Each test file runs in a worker. The parent collects its structured result in
memory and renders the ordered report. Async cases cooperate within a file;
file workers run concurrently. Plugin reporters receive the assembled document
in the parent. See [plugin development](docs/PLUGINS.md) for the extension
contract.

The `tests` directory covers the public API and runner behavior. Shell scripts
exercise the CLI and worker integration; Arturo files exercise the DSL and
result model. The CI workflow describes the supported platform matrix.


Benchmarks
----------

Install [Peregrino] with
`arturo -p install peregrino 0.2.0` and make sure its executable is on your
`PATH`. With Python 3, Arturo, and Unitt's CLI dependencies installed, run:

~~~~ sh
python3 benchmarks/compare.py --output /tmp/unitt-benchmarks
~~~~

The benchmark uses the local `v3.1.1` tag and your checkout with the same Arturo
executable and generated test cases. It checks passing assertion counts before
timing the full CLI for v3, v4 with one worker, and v4 with four workers.
Peregrino runs one warmup and seven measurements per configuration by default.
Use `--runs` to change the sample count.

The workloads cover one file with 500 cases, 128 and 256 short files, 96 files
with 20 cases each, and 64 files with an independent 25 ms wait each. The Linux
CI benchmark publishes Markdown in the job summary and saves Markdown and JSON
as an artifact. Timings are informational.

Use `--suite io` to run just the async benchmarks or `--suite files` for the
v3 comparison. The I/O trials use one test file and one worker to isolate
case scheduling. They compare serial cases awaiting the same I/O tasks with
`it.async` at limits of two and eight. The disk trials write and read back 64
distinct files of 4 KiB or 1 MiB each. They also time ordinary blocking
`write` and use buffered writes without forcing a flush to storage. The HTTP
trials fetch 32 HTML responses from a local server, with zero or 40 ms of
added server delay per response.

Use `--suite tasks` to compare synchronous and asynchronous cases without I/O
in the case bodies. One workload runs 500 trivial assertions to show
scheduling overhead. The other runs 56 cases that each compute and verify a
checksum over 750,000 iterations. The CLI uses one file worker throughout.

~~~~ sh
python3 benchmarks/compare.py --suite tasks --limits 2 8 14 \
  --output /tmp/unitt-tasks
~~~~

`--limits` sets the concurrency bounds for cases inside one test file.

[Peregrino]: https://github.com/drkameleon/peregrino
