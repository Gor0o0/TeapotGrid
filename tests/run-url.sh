#!/usr/bin/env bash
set -euo pipefail
app=$(realpath "${1:?Pass TG_TEST executable}")
run=$(mktemp -d "$PWD/direct-run-XXXXXX")
echo "Offline direct import results in $run"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
for width in 1366 1024; do
    mkdir "$run/$width"
    (
        cd "$run/$width"
        export TG_URL=$width XDG_CONFIG_HOME="$PWD/config" XDG_DATA_HOME="$PWD/data"
        "$app" --check 2>&1 | tee check.log
        grep -q '^PASS close after direct import' check.log
        "$app" --again 2>&1 | tee again.log
        grep -q '^PASS two PNG exported' again.log
    )
done
cmp "$run/1366/direct.log" "$run/1024/direct.log"
for f in 001 002; do cmp "$run/1366"/out/*/"$f.png" "$run/1024"/out/*/"$f.png"; done
echo "PASS same requests and PNGs at both sizes"
