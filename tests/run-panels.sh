#!/bin/bash
set -euo pipefail
app=$(realpath "${1:?Supply a TG_TEST executable}")
run=$(mktemp -d "$PWD/panels-run-XXXXXX")
echo "Panels results in $run"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
for width in 1366 1024; do
 mkdir "$run/$width"
 (
  cd "$run/$width"
  export TG_PANELS=$width XDG_CONFIG_HOME=$PWD/config XDG_DATA_HOME=$PWD/data
  "$app" --check 2>&1 | tee check.log
  grep -q '^PASS saved CAB' check.log
  "$app" --again 2>&1 | tee again.log
  grep -q '^PASS restart matches project' again.log
 )
done
