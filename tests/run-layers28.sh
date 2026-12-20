#!/usr/bin/env bash
set -euo pipefail
app=$(realpath "$1")
work=$(mktemp -d "$PWD/layers28-run-XXXXXX")
echo "$work"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
for width in 1366 1024; do
 mkdir "$work/$width"
 (
 cd "$work/$width"
 export TG_LAYERS28=$width XDG_CONFIG_HOME=$PWD/config XDG_DATA_HOME=$PWD/data XDG_CACHE_HOME=$PWD/cache
 "$app" --check 2>&1 | tee check.log
 )
done
