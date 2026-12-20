#!/bin/bash
set -euo pipefail
app=$(realpath "${1:?Supply a TG_TEST executable}")
run=$(mktemp -d "$PWD/fonts-run-XXXXXX")
echo "Fonts results in $run"
cd "$run"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
export TG_FONTS=1 XDG_CONFIG_HOME=$PWD/config XDG_DATA_HOME=$PWD/data XDG_CACHE_HOME=$PWD/cache
if [ "$#" -gt 1 ]; then
 mkdir -p "$XDG_CACHE_HOME/TeapotGrid/font-downloads-v1"
 cp -- "$2" "$XDG_CACHE_HOME/TeapotGrid/font-downloads-v1/caveat.ttf"
fi
"$app" --check 2>&1 | tee check.log
"$app" --again 2>&1 | tee again.log
