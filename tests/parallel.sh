#!/usr/bin/env bash
set -euo pipefail

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cp -R src "$scratch/"
cd "$scratch"
mkdir cases

cat > 'cases/a slow.art' <<'ARTURO'
import ./{../src/unitt}!
write "started" "a.started"
pause 3000
write "finished" "a.finished"
it "slow pass" [expects -> true]
ARTURO

cat > cases/b.art <<'ARTURO'
import ./{../src/unitt}!
loop 1..200 'attempt [
    if exists? "a.started" -> break
    pause 25
]
ensure -> exists? "a.started"
if exists? "requireOverlap" [
    ensure -> not? exists? "a.finished"
]
ensure -> not? exists? "c.started"
it "fast failure" [expects -> false]
ARTURO

cat > cases/c.art <<'ARTURO'
import ./{../src/unitt}!
write "started" "c.started"
loop 1..20000 'n -> print "0123456789"
it "verbose pass" [expects -> true]
ARTURO

run() {
    status=0
    arturo --no-color src/app.art --path cases --suffix .art "$@" > report 2>&1 || status=$?
    if [ "$status" -ne 1 ] || ! grep -q 'Some tests failed!' report; then
        cat report
        return 1
    fi
}

touch requireOverlap
run --jobs 2
order=$(tr -d '\r' < report |
    sed -n -e 's/.*PASS  *slow pass$/a/p' -e 's/.*FAIL  *fast failure$/b/p' -e 's/.*PASS  *verbose pass$/c/p')
test "$order" = "$(printf 'a\nb\nc')"
test -e c.started
test ! -e .unitt

rm a.started a.finished c.started
run --jobs 2 --fail-fast
test ! -e c.started
if [ "$(arturo --no-color -e 'prints sys\os')" = windows ]; then
    grep -q '0 cancelled, 1 not started' report
    test -e a.finished
else
    grep -q '1 cancelled, 1 not started' report
    test ! -e a.finished
fi

rm requireOverlap
run --jobs 1 --fail-fast
grep -q '0 cancelled, 1 not started' report
test -e a.finished
test ! -e c.started

mkdir errors
printf '%s\n' 'panic.unstyled "worker crashed"' > errors/a.art
cat > errors/b.art <<'ARTURO'
import ./{../src/unitt}!
it "runs after a crash" [expects -> true]
ARTURO
status=0
arturo --no-color src/app.art --path errors --suffix .art --jobs 1 --silent > report 2>&1 || status=$?
test "$status" -eq 2
grep -q 'worker crashed' report
grep -q 'runs after a crash' report

status=0
arturo --no-color src/app.art --path errors --suffix .art --jobs 1 --silent --reporter json > json-report 2> json-error || status=$?
test "$status" -eq 2
arturo --no-color -e 'report: read.json "json-report"
ensure -> report\exitCode = 2
ensure -> report\runnerErrors\0\stage = "file"
ensure -> report\summary\fileErrors = 1'

mkdir fixtures
cat > fixtures/a.art <<'ARTURO'
import ./{../src/unitt}!
lifetime.scratch []
write dir "fixture-a"
loop 1..200 'attempt [
    if exists? "fixture-b" -> break
    pause 25
]
it "owns a distinct file fixture" [
    expects -> dir <> read.file "fixture-b"
]
ARTURO
cat > fixtures/b.art <<'ARTURO'
import ./{../src/unitt}!
lifetime.each.scratch []
it "owns a distinct case fixture" [
    write dir "fixture-b"
    loop 1..200 'attempt [
        if exists? "fixture-a" -> break
        pause 25
    ]
    expects -> dir <> read.file "fixture-a"
]
ARTURO
if ! arturo --no-color src/app.art --path fixtures --suffix .art --jobs 2 > report 2>&1; then
    cat report
    exit 1
fi
arturo --no-color -e "ensure -> every? [\"fixture-a\" \"fixture-b\"] 'marker -> not? exists? read.file marker"
