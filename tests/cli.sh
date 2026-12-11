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
version=$(unitt --version)
test -n "$version"

status=0
unitt --unknown-option > report || status=$?
test "$status" -eq 2
grep -q 'Unknown option: unknown-option' report

mkdir cases
cat > cases/example.art <<'ARTURO'
import ./{../src/unitt}!
it "passing fixture" [expects -> true]
it "failing fixture" [expects -> false]
ARTURO

printf '%s\n' 'silent = false' > unitt.toml
printf '%s\n' 'path: "cases"' 'suffix: ".art"' 'silent: true' > config.art
unitt --path cases --jobs 1 --failed-only > report
grep -q 'failing fixture' report
if grep -q 'passing fixture' report; then
    exit 1
fi

status=0
unitt --silent=false > report || status=$?
test "$status" -eq 1
grep -q 'Some tests failed!' report
