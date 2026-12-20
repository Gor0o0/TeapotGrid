#!/bin/bash
set -euo pipefail
app=$(realpath "${1:?Supply a TG_TEST executable}")
run=$(mktemp -d "$PWD/explicit-slides-run-XXXXXX")
echo "Slide results in $run"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software TG_EXPLICIT_SLIDES=1
cd "$run"
export XDG_CONFIG_HOME=$PWD/config XDG_DATA_HOME=$PWD/data
"$app" --check 2>&1 | tee check.log
"$app" --again 2>&1 | tee restart.log
grep -q '^PASS PNG excludes unpublished edits' check.log
grep -q '^PASS working revision recovered across restart' restart.log
