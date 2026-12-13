#!/usr/bin/env bash
set -euo pipefail

# Stage this checkout in a disposable package cache without downloading a release.
home=$(mktemp -d)
trap 'rm -rf "$home"' EXIT
packages="$home/.arturo/packages"
mkdir -p "$packages/cache/unitt/4.0.0" "$packages/specs/unitt"
cp -R src info.art "$packages/cache/unitt/4.0.0/"
cat > "$packages/specs/unitt/4.0.0.art" <<'ART'
name: "unitt"
version: 4.0.0
entry: "src/unitt.art"
executable: "src/app.art"
depends: []
ART
export HOME="$home"
arturo --no-color -e "import 'unitt!" > "$home/import.log" 2>&1
if [ -s "$home/import.log" ]; then cat "$home/import.log"; exit 1; fi
cat > "$home/usage.art" <<'ART'
import 'unitt!
describe "installed" [
    it "works" [expects -> 1 = 1]
]
result: unitt\results
ensure -> result\counts\passed = 1
ensure -> not? set? 'scheduleCase
ART
arturo --no-color "$home/usage.art"

mkdir "$home/project"
cat > "$home/project/worker-test.art" <<'ART'
it "runs outside the package directory" [expects -> true]
ART
(
    cd "$home/project"
    arturo --no-color -e 'import '\''unitt!
    report: unitt\run "worker-test.art"
    ensure -> report\summary\passed = 1'
)

if [ -n "${ARTCISM_CHECKOUT:-}" ]; then
    (cd "$ARTCISM_CHECKOUT" && bash tests/runner.sh)
fi
