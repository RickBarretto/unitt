#!/usr/bin/env python3
"""Benchmark Unitt file workers and async cases with Peregrino."""

import argparse
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import platform
import re
import shutil
import subprocess
import tempfile
from threading import Thread
from time import sleep

ROOT = Path(__file__).resolve().parents[1]
BASELINE = "v3.1.1"
CPU_ITERATIONS = 750_000
CPU_CHECKSUM = (CPU_ITERATIONS * (CPU_ITERATIONS + 1) // 2) % 1009
WORKLOADS = [
    ("single-dense-file", 1, 500, 0),
    ("128-short-files", 128, 1, 0),
    ("256-short-files", 256, 1, 0),
    ("96-dense-files", 96, 20, 0),
    ("64-files-with-waits", 64, 1, 25),
]


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def write_suite(directory, files, cases, delay):
    specs = directory / "specs"
    specs.mkdir(exist_ok=True)
    body = f"pause {delay} " if delay else ""
    fixture = 'import ./"../src/unitt.art"!\n' + "".join(
        f'it "case {case}" [{body}expects -> 1 = 1]\n'
        for case in range(cases)
    )
    for index in range(files):
        (specs / f"{index:03}.spec.art").write_text(fixture, encoding="utf-8")


def check_report(directory, options, expected, baseline):
    result = subprocess.run(
        ["arturo", "--no-color", "src/app.art", *options],
        cwd=directory,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        timeout=120,
    )
    output = result.stdout.decode("utf-8", errors="replace")
    summary = (
        rf"PASSED: {expected} assertions?\b.*FAILED: 0 assertions?\b"
        if baseline else
        rf"^{expected} assertions?\s+{expected} passed\b[^\n]*\b0 failed\b"
    )
    if result.returncode or not re.search(summary, output, re.MULTILINE | re.DOTALL):
        raise SystemExit(f"Unexpected report from {directory.name} {options}:\n{output}")


def benchmark(directory, name, heading, configurations, expected, args):
    commands = []
    for location, options, is_baseline in configurations:
        check_report(location, options, expected, is_baseline)
        command = " ".join(["arturo", "--no-color", "src/app.art", *options])
        commands.append(f"cd {location.name} && {command}")

    print(f"\n{heading}", flush=True)
    subprocess.run(
        ["peregrino", f"--run:{args.runs}", "--warmup:1", "--timeout:120000",
         "--minimal", "--ascii", "--colorless",
         "--json:result", "--markdown:result", *commands],
        cwd=directory, check=True, timeout=600,
    )
    data = directory / "result.json"
    reports = json.loads(data.read_text(encoding="utf-8"))
    if sorted(report["cmd"] for report in reports) != sorted(commands):
        raise SystemExit(f"Incomplete Peregrino results for {name}")
    markdown = (directory / "result.md").read_text(encoding="utf-8")
    if args.output:
        shutil.copyfile(data, args.output / f"{name}.json")
        (args.output / f"{name}.md").write_text(
            f"\n## {heading}\n\n{markdown}\n", encoding="utf-8",
        )


def benchmark_files(scratch, args):
    archive = scratch / "baseline.tar"
    subprocess.run(
        ["git", "archive", "--format=tar", "-o", str(archive), BASELINE, "src"],
        cwd=ROOT, check=True,
    )
    for name, files, cases, delay in WORKLOADS:
        baseline = scratch / name / BASELINE
        candidate = scratch / name / "v4"
        shutil.unpack_archive(archive, baseline)
        shutil.copytree(ROOT / "src", candidate / "src")
        for directory in (baseline, candidate):
            write_suite(directory, files, cases, delay)
            (directory / "config.art").write_text(
                'path: "specs"\nsuffix: ".spec.art"\nbinary: "arturo"\n',
                encoding="utf-8",
            )
        configurations = [
            (baseline, [], True),
            (candidate, ["--jobs", "1"], False),
            (candidate, ["--jobs", "4"], False),
        ]
        heading = f"{name} ({files} files, {files * cases} cases, vs {BASELINE})"
        benchmark(baseline.parent, name, heading, configurations, files * cases, args)


PAGE = b"<!doctype html><title>Unitt benchmark</title>"


class BenchmarkHTTPServer(ThreadingHTTPServer):
    request_queue_size = 32


class PageHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/delayed":
            sleep(0.040)
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.send_header("Content-Length", str(len(PAGE)))
        self.end_headers()
        self.wfile.write(PAGE)

    def log_message(self, *_args):
        pass


@contextmanager
def serve_pages():
    with BenchmarkHTTPServer(("127.0.0.1", 0), PageHandler) as server:
        thread = Thread(target=server.serve_forever)
        thread.start()
        try:
            yield f"http://127.0.0.1:{server.server_port}"
        finally:
            server.shutdown()
            thread.join()


def benchmark_cases(
    scratch, name, heading, cases, body, args, *, payload_size=0, blocking_body=None,
):
    directory = scratch / name
    serial = directory / "serial"
    concurrent = directory / "async"
    variants = [(serial, "it", body), (concurrent, "it.async", body)]
    if blocking_body:
        blocking = directory / "blocking"
        variants.append((blocking, "it", blocking_body))
    for location, declaration, case_body in variants:
        shutil.copytree(ROOT / "src", location / "src")
        specs = location / "specs"
        specs.mkdir()
        fixture = ['import ./"../src/unitt.art"!']
        if payload_size:
            fixture.append(f'payload: repeat "x" {payload_size}')
            (location / "writes").mkdir()
        for case in range(cases):
            path = f"writes/{case:03}.txt"
            code = case_body.replace("@FILE@", path)
            fixture.append(f'{declaration} "case {case}" [\n    {code}\n]')
        (specs / "io.spec.art").write_text("\n".join(fixture) + "\n", encoding="utf-8")
    configurations = [
        (serial, ["--jobs", "1"], False),
        *((concurrent, ["--jobs", "1", "--limit", str(limit)], False)
          for limit in args.limits),
    ]
    if blocking_body:
        configurations.insert(0, (blocking, ["--jobs", "1"], False))
    benchmark(directory, name, heading, configurations, cases, args)


def benchmark_io(scratch, args):
    check_write = ('    expects -> (read.file "@FILE@") = payload\n'
                   '    delete "@FILE@"')
    for size, label in ((4096, "4 KiB"), (1048576, "1 MiB")):
        benchmark_cases(
            scratch, f"io-write-{size}", f"Write and verify 64 files of {label}",
            64, 'task: write.async payload "@FILE@"\n'
                '    discard wait task\n' + check_write,
            args, payload_size=size,
            blocking_body='write payload "@FILE@"\n' + check_write,
        )
    with serve_pages() as url:
        for route, label in (("fast", "no added delay"), ("delayed", "40 ms server delay")):
            benchmark_cases(
                scratch, f"io-http-{route}", f"Fetch 32 HTML pages ({label})",
                32, f'task: request.async "{url}/{route}" null\n'
                    '    response: wait task\n'
                    f'    expects -> and? (response\\status = 200) (response\\body = "{PAGE.decode()}")',
                args,
            )


def benchmark_tasks(scratch, args):
    benchmark_cases(
        scratch, "tasks-trivial", "500 trivial cases in one file", 500,
        "expects -> 1 = 1", args,
    )
    benchmark_cases(
        scratch, "tasks-cpu", f"56 CPU-only cases, {CPU_ITERATIONS:,} iterations each", 56,
        f"checksum: 0 loop 1..{CPU_ITERATIONS} 'n [checksum: (checksum + n) % 1009]\n"
        f"    expects -> checksum = {CPU_CHECKSUM}", args,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runs", type=int, default=7, help="measured runs per configuration")
    parser.add_argument("--output", type=Path, help="save Peregrino JSON and Markdown here")
    parser.add_argument("--suite", choices=("all", "files", "io", "tasks"), default="all")
    parser.add_argument("--limits", type=int, nargs="+", default=[2, 8],
                        help="async case limits for the io and tasks suites (default: 2 8)")
    args = parser.parse_args()
    if args.runs < 1:
        parser.error("--runs must be positive")
    if min(args.limits) < 1 or len(set(args.limits)) != len(args.limits):
        parser.error("--limits requires distinct positive values")

    arturo_version = subprocess.check_output(["arturo", "--version"], text=True).strip()
    dirty = " (working tree changes)" if git("status", "--porcelain", "--", "src", "benchmarks") else ""
    revision = git("rev-parse", "--short", "HEAD") + dirty
    metadata = (
        f"{arturo_version}\n\n"
        f"{platform.system()} {platform.machine()} | Unitt checkout {revision}\n\n"
        f"Measured runs per configuration: {args.runs}. Warmup runs: 1.\n"
    )
    print(metadata, flush=True)
    if args.output:
        args.output.mkdir(parents=True, exist_ok=True)
        (args.output / "environment.md").write_text(metadata, encoding="utf-8")

    with tempfile.TemporaryDirectory(prefix="unitt-bench-") as scratch:
        if args.suite in ("all", "files"):
            benchmark_files(Path(scratch), args)
        if args.suite in ("all", "io"):
            benchmark_io(Path(scratch), args)
        if args.suite in ("all", "tasks"):
            benchmark_tasks(Path(scratch), args)


if __name__ == "__main__":
    main()
