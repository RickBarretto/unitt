#!/usr/bin/env bash
set -euo pipefail

work=$(mktemp -d)
watch_pid=
cleanup() {
    if [ -n "$watch_pid" ]; then
        kill "$watch_pid" 2>/dev/null || true
        wait "$watch_pid" 2>/dev/null || true
    fi
    rm -rf "$work"
}
trap cleanup EXIT
cp -R src "$work"
cd "$work"
mkdir cases
cat > 'cases/a file.art' <<'ART'
import ./"../src/unitt.art"!
describe "same" [
    it "duplicate" [expects -> true]
    it "duplicate" [expects -> false]
    it.async.cases: #[args: [n] rows: [[2] [2]]] "row" [
        unitt\attach 'source n
        expects -> n = 2
    ]
]
ART
cat > reporter.art <<'ART'
unitt\registerReporter 'tiny $[report options][
    join @["ran " report\summary\tests " in " options\output]
]
ART
printf '%s\n' 'reporters: ["./reporter.art"]' > config.art

run() {
    arturo --no-color src/app.art --file 'cases/a file.art' "$@"
}

run --silent --reporter tiny --output full > report
grep -Fx 'ran 4 in full' report
run --silent --reporter json > report
arturo --no-color -e 'report: read.json "report"
nodes: report\files\0\tree\children\0\children
ensure -> 4 = size unique map nodes => [get & "id"]
ensure -> nodes\2\attachments\source = 2
print nodes\1\id
print nodes\3\id' > ids
first=$(head -n1 ids | tr -d '\r')
last=$(tail -n1 ids | tr -d '\r')
status=0
run --case "$first" > report || status=$?
test "$status" -eq 1
grep -F "unitt --file" report
grep -F -- "--case $first" report
grep -F '1 tests' report
run --limit 1 --case "$last" > report
grep -F '1 tests' report
status=0
run --case u000000000000 > report || status=$?
test "$status" -eq 2
grep -F 'No case matched' report
test ! -e .unitt

cat > cases/bounded.art <<'ART'
import ./"../src/unitt.art"!
state: #[active: 0 peak: 0]
it.async.cases: #[args: [n] rows: [[1] [2] [3] [4] [5]]] "bounded" [
    inc 'state\active
    state\peak: max @[state\peak state\active]
    pause 15
    dec 'state\active
    expects -> n > 0
]
it "joins previous cases" [
    expects -> state\active = 0
    expects -> state\peak = 2
]
ART
arturo --no-color src/app.art --file cases/bounded.art --limit 2 --no-color > report
grep -Fq '6 passed' report

if [ "$(arturo --no-color -e 'prints sys\os')" = linux ]; then
    stdbuf -oL arturo --no-color src/app.art --file 'cases/a file.art' --watch > output 2>&1 &
    watch_pid=$!
    for i in $(seq 1 80); do
        if grep -q 'Watching for changes' output; then break; fi
        sleep 0.1
    done
    grep -q 'Watching for changes' output || { cat output; exit 1; }
    printf '%s\n' 'it "added while watching" [expects -> true]' >> 'cases/a file.art'
    for i in $(seq 1 80); do
        if grep -q 'added while watching' output; then break; fi
        sleep 0.1
    done
    grep -q 'added while watching' output || { cat output; exit 1; }
fi
