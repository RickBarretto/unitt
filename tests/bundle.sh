#!/usr/bin/env bash
set -euo pipefail

bundle_dir="$(cd "$1" && pwd)"
expected_version="$2"
launcher="$bundle_dir/unitt"
interpreter="$(command -v arturo)"
if [[ -f "$launcher.exe" ]]; then
    launcher="$launcher.exe"
    interpreter="$(cygpath -aw "$interpreter")"
fi

scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
cd "$scratch"

test "$("$launcher" --version)" = "$expected_version"
cat > pass.spec.art <<'ARTURO'
it "runs in the selected Arturo interpreter" [
    expects -> "arturo" = extract.filename sys\binary
]
ARTURO
cat > fail.spec.art <<'ARTURO'
it "reports a failing assertion" [
    expects -> false
]
ARTURO

"$launcher" --binary "$interpreter" --file pass.spec.art --reporter json > pass.json
status=0
"$launcher" --binary "$interpreter" --file fail.spec.art --reporter json > fail.json || status=$?
test "$status" -eq 1

arturo -e '
    passed: read.json "pass.json"
    failed: read.json "fail.json"
    ensure -> 1 = passed\summary\passed
    ensure -> 1 = failed\summary\failed
    ensure -> 0 = failed\summary\fileErrors
'
