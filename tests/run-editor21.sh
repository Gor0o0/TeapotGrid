#!/usr/bin/env bash
set -euo pipefail
app=$(realpath "${1:?TG_TEST executable}")
export TG_EDITOR21_PHOTO=$(realpath "${2:?Original image}")
work=$(mktemp -d "$PWD/editor21-run-XXXXXX")
echo "$work"
for width in 1366 1024; do
 mkdir "$work/$width"
 (
 cd "$work/$width"
 export TG_EDITOR21=$width XDG_CONFIG_HOME=$PWD/config XDG_DATA_HOME=$PWD/data XDG_CACHE_HOME=$PWD/cache
 "$app" --check 2>&1 | tee check.log
 "$app" --again 2>&1 | tee restart.log
 )
done
