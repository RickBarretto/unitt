#!/usr/bin/env bash
set -euo pipefail

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cp -R src "$scratch/"
cd "$scratch"

unitt() {
    arturo --no-color src/app.art "$@"
}

help=$(unitt --help)
printf '%s\n' "$help" | grep -q -- '--fail-fast'
printf '%s\n' "$help" | grep -q -- '--no-progress'
printf '%s\n' "$help" | grep -Fq -- '-v, --version'
version=$(unitt --version 2> version-errors)
test -n "$version"
test ! -s version-errors
test "$(unitt -v)" = "$version"

status=0
unitt --unknown-option > report || status=$?
test "$status" -eq 2
grep -q 'Unknown option: unknown-option' report

mkdir cases
printf '%s\n' 'helperValue: 42' > helper.art
cat > cases/example.art <<'ARTURO'
import ./"../helper.art"!
it "passing fixture" [expects -> helperValue = 42]
it "failing fixture" [expects -> false]
ARTURO

printf '%s\n' 'silent = false' > unitt.toml
printf '%s\n' 'path: "cases"' 'suffix: ".art"' 'silent: true' > config.art
unitt --file cases/example.art > report
grep -Fq 'PASS    passing fixture' report
unitt --path cases --jobs 1 --failed-only > report
grep -q 'failing fixture' report
if grep -Eq 'passing fixture|Test files' report; then
    exit 1
fi

status=0
unitt --silent=false > report || status=$?
test "$status" -eq 1
grep -q 'Some tests failed!' report

if [ "$(arturo --no-color -e 'prints sys\os')" = linux ] && command -v script >/dev/null; then
    cp cases/example.art cases/later.art
    status=0
    TERM=xterm script -qec 'stty cols 80 && arturo --no-color src/app.art --jobs 1 --fail-fast --silent=false' /dev/null > report || status=$?
    test "$status" -eq 1
    grep -Fq 'Test files' report
    grep -Fq '0 running  1 failed' report
    if grep -q ' ignores ' report; then exit 1; fi
    grep -Fq "$(printf '\033[?25h')" report
    grep -Fq '0 cancelled, 1 not started' report
    tail -n 1 report | grep -Fq 'Test files 1/2  0 running  1 failed'

    TERM=xterm script -qec 'stty cols 80 && arturo --no-color src/app.art --file cases/example.art' /dev/null > report
    tail -n 1 report | grep -Eq 'Test files 1/1 .*100\.0%'

    TERM=xterm script -qec 'stty cols 80 && arturo --no-color src/app.art --no-progress' /dev/null > report
    grep -Fq 'failing fixture' report
    if grep -Fq 'Test files' report; then
        exit 1
    fi
fi
