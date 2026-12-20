#!/usr/bin/env bash
# Usage: tests/run-ocr-regression.sh <path/to/original-reference.jpg>
set -euo pipefail
sample=$(realpath "${1:?original JPEG path required}")
cd "$(dirname "$0")/.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
opencv=$(pkg-config --cflags opencv4 2>/dev/null || echo -I/usr/include/opencv4)
"${CXX:-c++}" -std=c++17 -fPIC -O2 tests/ocrRegression.cpp src/Media.cpp src/Project.cpp \
  $(pkg-config --cflags --libs Qt6Gui Qt6Core) $opencv -lopencv_photo -lopencv_imgproc -lopencv_core \
  -o "$out/ocr-regression"
QT_QPA_PLATFORM=offscreen "$out/ocr-regression" "$sample"
