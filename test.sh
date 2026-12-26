#!/bin/bash
# Runs the tests.  bash test.sh          history and shortcut logic
#                  bash test.sh --panel  also drives the real panel, which flashes on screen
set -euo pipefail
cd "$(dirname "$0")"
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
TARGET="$(uname -m)-apple-macos14.0"

xcrun swiftc -swift-version 5 -target "$TARGET" Sources/Core/*.swift Tests/Core/main.swift -o "$OUT/clack-core-tests"
"$OUT/clack-core-tests"

if [ "${1:-}" = "--panel" ]; then
    APP=()
    for file in Sources/App/*.swift; do
        [ "$file" = "Sources/App/main.swift" ] || APP+=("$file")
    done
    xcrun swiftc -swift-version 5 -target "$TARGET" Sources/Core/*.swift "${APP[@]}" Tests/Panel/main.swift -o "$OUT/clack-panel-tests"
    STATUS=0
    "$OUT/clack-panel-tests" || STATUS=$?
    defaults delete clack-panel-tests 2>/dev/null || true
    find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'clack-h-*.json' -delete
    exit "$STATUS"
fi
