#!/usr/bin/env bash
# Needs a TG_TEST executable. Never point the test at an existing project directory.
set -euo pipefail
app=$(realpath "${1:?Supply a TeapotGrid TG_TEST executable}")
test -x "$app"
fixtures=$(cd "$(dirname "$0")" && pwd)
run=$(mktemp -d "$PWD/workspace-run-XXXXXX")
echo "Workspace checks and screenshots in $run"
cd "$run"
mkdir check
cp -R "$fixtures/legacy-v1" check/projects
export XDG_CONFIG_HOME="$run/config" XDG_DATA_HOME="$run/data"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
TG_WORKSPACE=1 "$app" --check 2>&1 | tee check.log
grep -q '^PASS workspace views and canvas size' check.log
