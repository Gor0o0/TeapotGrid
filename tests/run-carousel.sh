#!/bin/bash
set -euo pipefail
app=$(realpath "${1:?Supply a TG_TEST executable}")
run=$(mktemp -d "$PWD/carousel-run-XXXXXX")
echo "Carousel results in $run"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
for width in 1366 1024; do
 mkdir "$run/$width"
 (
  cd "$run/$width"
  export TG_CAROUSEL=$width XDG_CONFIG_HOME=$PWD/config XDG_DATA_HOME=$PWD/data
  "$app" --check 2>&1 | tee check.log
  grep -q '^PASS saved after cancellation' check.log
  "$app" --again 2>&1 | tee again.log
  grep -q '^PASS restart matches project' again.log
 )
done
