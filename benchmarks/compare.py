#!/usr/bin/env python3
"""Compare Unitt's end-to-end CLI time against the last stable v3 release."""

import argparse
import json
from pathlib import Path
import platform
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BASELINE = "v3.1.1"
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runs", type=int, default=7, help="measured runs per configuration")
    parser.add_argument("--output", type=Path, help="save Peregrino JSON and Markdown here")
    args = parser.parse_args()
    if args.runs < 1:
        parser.error("--runs must be positive")

    arturo_version = subprocess.check_output(["arturo", "--version"], text=True).strip()
    dirty = " (modified sources)" if git("status", "--porcelain", "--", "src") else ""
    revision = git("rev-parse", "--short", "HEAD") + dirty
    metadata = (
        f"{arturo_version}\n\n"
        f"{platform.system()} {platform.machine()} | {BASELINE} vs {revision}\n\n"
        f"Measured runs per configuration: {args.runs}. Warmup runs: 1.\n"
    )
    print(metadata, flush=True)
    if args.output:
        args.output.mkdir(parents=True, exist_ok=True)
        (args.output / "environment.md").write_text(metadata, encoding="utf-8")

    with tempfile.TemporaryDirectory(prefix="unitt-bench-") as scratch:
        scratch = Path(scratch)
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
            commands = []
            for directory, options, is_baseline in configurations:
                check_report(directory, options, files * cases, is_baseline)
                command = " ".join(["arturo", "--no-color", "src/app.art", *options])
                commands.append(f"cd {directory.name} && {command}")

            heading = f"{name} ({files} test files, {files * cases} cases)"
            print(f"\n{heading}", flush=True)
            subprocess.run(
                ["peregrino", f"--run:{args.runs}", "--warmup:1", "--timeout:120000",
                 "--minimal", "--ascii", "--colorless",
                 "--json:result", "--markdown:result", *commands],
                cwd=baseline.parent, check=True, timeout=600,
            )
            data = baseline.parent / "result.json"
            reports = json.loads(data.read_text(encoding="utf-8"))
            if sorted(report["cmd"] for report in reports) != sorted(commands):
                raise SystemExit(f"Incomplete Peregrino results for {name}")
            markdown = (baseline.parent / "result.md").read_text(encoding="utf-8")
            if args.output:
                shutil.copyfile(data, args.output / f"{name}.json")
                (args.output / f"{name}.md").write_text(
                    f"\n## {heading}\n\n{markdown}\n", encoding="utf-8",
                )


if __name__ == "__main__":
    main()
