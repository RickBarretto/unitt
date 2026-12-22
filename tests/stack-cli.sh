#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
project=$(mktemp -d)
trap 'rm -rf "$project"' EXIT
cd "$project"

cat > config.art <<'ART'
commands: ["./commands.art"]
regression: #[provider: "github" repository: "owner/repo" lookup: false]
ART

cat > commands.art <<'ART'
unitt\registerCommandGroup 'demo "Example commands"
unitt\registerCommand 'demo 'run "Run selected tests" ['runner] $[options runTests][
    call var 'runTests @[options #[mode: "demo"]]
]
ART

cat > one.spec.art <<'ART'
regression.pr: 18 "worker settings" [
    settings: unitt\pluginSettings
    expects -> and? (key? settings 'mode) [settings\mode = "demo"]
]
ART

app="$root/src/app.art"
help=$(arturo --no-color "$app" demo run --help)
grep -F -- '--case=VALUE' <<< "$help"
arturo --no-color "$app" demo run --file one.spec.art --reporter json > report.json
arturo --no-color -e '
    report: read.json "report.json"
    ensure -> report\exitCode = 0
    reference: report\files\0\tree\children\0\regression
    ensure -> reference\url = "https://github.com/owner/repo/pull/18"
'
status=0
arturo --no-color "$app" --file one.spec.art > plain.out 2>&1 || status=$?
test "$status" -eq 1
