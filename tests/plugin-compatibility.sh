#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
envy=$1
project=$(mktemp -d)
trap 'rm -rf "$project"' EXIT
cd "$project"

mkdir -p specs/snapshots
printf '%s' 'expected text' > specs/snapshots/expected.txt

cat > specs/behavior.spec.art <<'ART'
feature "Behavior" [
    outline "uses rows" [
        then "compares the inputs" -> left < right
        examples [[left right] [1 2] [2 3]]
    ]
]
ART
cat > specs/snapshot.spec.art <<'ART'
it "checks expected output" [snapshot "expected.txt" "expected text"]
ART
cat > specs/envy.spec.art <<'ART'
it "executes in the scratch workspace" [
    scratch [
        write {print "from envy"} join.path @[dir "command.art"]
        runResult: isolate.in: dir "command.art"
        expects -> runResult\exitCode = 0
        expects -> (strip runResult\stdout) = "from envy"
    ]
]
ART

printf 'plugins: ["bdd" "snapshot" "%s"]\nreporters: ["bdd/reporter"]\n' "$envy" > config.art
if ! arturo --no-color "$root/src/app.art" --reporter json > report.json; then
    cat report.json
    exit 1
fi
arturo --no-color -e '
    report: read.json "report.json"
    ensure -> report\exitCode = 0
    ensure -> report\summary\passed = 4
'
arturo --no-color "$root/src/app.art" --file specs/behavior.spec.art --reporter bdd > behavior.txt
grep -F 'uses rows' behavior.txt
test "$(cat specs/snapshots/expected.txt)" = 'expected text'

mkdir exercism
cat > exercise.art <<'ART'
describe "exercise" [it "passes" [expects -> (2 + 2) = 4]]
ART
artcism exercise.art exercism
arturo --no-color -e '
    report: read.json "exercism/results.json"
    ensure -> report\version = 3
    ensure.that: (read "exercism/results.json") -> report\status = "pass"
    ensure -> report\tests\0\name = "passes"
'
