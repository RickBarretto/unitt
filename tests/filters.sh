#!/usr/bin/env bash
set -euo pipefail

workspace=$(mktemp -d)
trap 'rm -rf "$workspace"' EXIT
cp -R src "$workspace"
cd "$workspace"
mkdir cases
cat > 'cases/one file.art' <<'ART'
import ./"../src/unitt.art"!
describe "nested" [
    lifetime.each [write "fixture" "fixture-ran" resume discard true]
    it.tags: [fast api] "fast" [expects -> true]
    it.category: 'slow "slow" [expects -> true]
    it.skip.tags: [fast] "skipped" [expects -> true]
    it.async.tags: [api].cases: #[args: [n] rows: [[1] [2]]] "row" [expects -> n > 0]
    it "untagged" [expects -> true]
]
ART
cat > cases/two.art <<'ART'
import ./"../src/unitt.art"!
it.tags: [other] "other file" [expects -> true]
ART
run() { arturo --no-color src/app.art --reporter json "$@"; }
run --file 'cases/one file.art' --only fast > report
arturo --no-color -e 'r: read.json "report"
ensure -> r\summary\tests = 2
ensure -> r\summary\passed = 1
ensure -> r\summary\skipped = 1
ensure -> r\files\0\tree\children\0\children\0\tags = ["fast" "api"]'
run --file 'cases/one file.art' --only fast --with slow --exclude api --unskip > report
arturo --no-color -e 'r: read.json "report"
ensure -> r\summary\tests = 2
ensure -> r\summary\passed = 2
ensure -> r\summary\skipped = 0
ensure -> (map r\files\0\tree\children\0\children '\''n -> n\description) = ["slow" "skipped"]'
run --path cases --suffix .art --only api --exclude fast --jobs 2 > report
arturo --no-color -e 'r: read.json "report"
ensure -> r\summary\tests = 2
ensure -> r\summary\passed = 2
ensure -> (size r\files) = 2
ensure -> empty? r\runnerErrors'
run --file 'cases/one file.art' --unskip > report
arturo --no-color -e 'r: read.json "report"
ensure -> r\summary\tests = 6
ensure -> r\summary\passed = 6'
run --file 'cases/one file.art' > report
case_id=$(arturo --no-color -e 'r: read.json "report" print r\files\0\tree\children\0\children\0\id' | tr -d '\r')
run --file 'cases/one file.art' --case "$case_id" --only fast > report
arturo --no-color -e 'r: read.json "report" ensure -> r\summary\tests = 1'
rm fixture-ran
code=0
run --file 'cases/one file.art' --only missing > report 2>/dev/null || code=$?
test "$code" -eq 2
test ! -e fixture-ran
arturo --no-color -e 'r: read.json "report" ensure -> r\runnerErrors\0\stage = "selection"'
code=0
run --file 'cases/one file.art' --only 'fast,,slow' > report 2>/dev/null || code=$?
test "$code" -eq 2
arturo --no-color -e 'r: read.json "report" ensure -> r\runnerErrors\0\stage = "configuration"'
cat > cases/unicode.art <<'ART'
import ./"../src/unitt.art"!
it.skip.tags: ["rápido"] "fails when unskipped" [expects -> false]
ART
code=0
arturo --no-color src/app.art --file cases/unicode.art --only rápido --unskip > text-report || code=$?
test "$code" -eq 1
grep -Fq -- "--unskip" text-report
code=0
run --file cases/unicode.art --only rápido --unskip > report 2>/dev/null || code=$?
test "$code" -eq 1
arturo --no-color -e 'r: read.json "report" ensure -> r\summary\failed = 1'
cat > programmatic.art <<'ART'
import ./"src/unitt.art"!
r: unitt\run.only:["fast"].exclude:["api"].unskip "cases/one file.art"
ensure -> r\summary\tests = 1
ensure -> r\summary\passed = 1
invalid: try [unitt\run.only:[42] "cases/one file.art"]
ensure -> invalid\kind = unittExecutionError
ART
arturo --no-color programmatic.art
