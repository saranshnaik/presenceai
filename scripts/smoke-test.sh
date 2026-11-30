#!/bin/sh
# Smoke test: build the debug APK in Docker and check it. Unit tests are a separate Docker target.
set -eu

OUT="${OUT:-build-out}"
rm -rf "$OUT"
docker build --target apk --output "type=local,dest=$OUT" .

apk="$OUT/presenceai-debug.apk"
[ -f "$apk" ] || { echo "FAIL: no APK produced"; exit 1; }
size="$(wc -c < "$apk")"
[ "$size" -gt 1000000 ] || { echo "FAIL: APK suspiciously small ($size bytes)"; exit 1; }
[ "$(head -c 2 "$apk")" = "PK" ] || { echo "FAIL: APK is not a zip archive"; exit 1; }

echo "PASS: smoke test (APK $size bytes)"
