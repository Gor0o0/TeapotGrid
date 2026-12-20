#!/usr/bin/env bash
# Synthetic, no service credentials and no live requests.
set -euo pipefail
app=$(realpath "${1:?Pass the path of a TeapotGrid TG_TEST executable}")
test -x "$app"
run=$(mktemp -d "$PWD/x-run-XXXXXX")
echo "Synthetic X results in $run"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
for width in 1366 1024; do
    mkdir "$run/$width"
    (
        cd "$run/$width"
        export TG_X=$width XDG_CONFIG_HOME="$PWD/config" XDG_DATA_HOME="$PWD/data"
        "$app" --check 2>&1 | tee check.log
        grep -q '^PASS offline X complete' check.log
        "$app" --again 2>&1 | tee again.log
        grep -q '^PASS restart project' again.log
    )
done
cmp "$run/1366/requests.txt" "$run/1024/requests.txt"
echo 'PASS same normalized request sequence at both sizes'
