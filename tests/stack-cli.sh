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

cat >> config.art <<'ART'
commands: ["./invalid-command.art"]
ART

reject_registration() {
    local expected=$1
    local command_exit=0
    arturo --no-color "$app" --help > registration.out 2>&1 || command_exit=$?
    test "$command_exit" -eq 2
    grep -Fq "$expected" registration.out
}

cat > invalid-command.art <<'ART'
unitt\registerCommandGroup 'demo "First registration"
unitt\registerCommandGroup "demo" "Duplicate registration"
ART
reject_registration 'Duplicate command group: demo'

cat > invalid-command.art <<'ART'
unitt\registerCommandGroup 'demo "Command group"
unitt\registerCommand 'demo 'run "First" [] $[options runner][0]
unitt\registerCommand "demo" "run" "Duplicate" [] $[options runner][0]
ART
reject_registration 'Duplicate subcommand: run'

cat > invalid-command.art <<'ART'
unitt\registerCommandGroup 'help "Reserved group"
ART
reject_registration 'Invalid or reserved command group: help'

cat > invalid-command.art <<'ART'
unitt\registerCommandGroup 'demo "Command group"
unitt\registerCommand 'demo 'default "Reserved command" [] $[options runner][0]
ART
reject_registration 'Invalid or reserved subcommand: default'

cat > invalid-command.art <<'ART'
unitt\registerCommand 'missing 'run "Missing group" [] $[options runner][0]
ART
reject_registration 'Unknown command group: missing'
