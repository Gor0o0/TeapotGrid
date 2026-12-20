#!/bin/bash
set -euo pipefail
app=$(realpath "${1:?Supply a TG_TEST executable}")
fixtures=$(cd "$(dirname "$0")" && pwd)
run=$(mktemp -d "$PWD/split-run-XXXXXX")
echo "Qt local split results in $run"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
for width in 1366 1024;do
 mkdir "$run/$width"
 (
    cd "$run/$width"
    mkdir check
    cp -R "$fixtures/legacy-v1" check/projects
    export TG_SEPARATE=$width XDG_CONFIG_HOME=$PWD/config XDG_DATA_HOME=$PWD/data
    "$app" --check 2>&1 | tee check.log
    grep -q '^PASS file unchanged and saved' check.log
    "$app" --again 2>&1 | tee again.log
    grep -q '^PASS override stays local to batch' again.log
 )
done
