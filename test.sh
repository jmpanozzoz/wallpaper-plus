#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

temporary=$(mktemp -d)
trap 'rm -r -- "$temporary"' EXIT
xcrun swiftc -swift-version 6 Sources/WallpaperRenderer.swift Sources/AboutWindow.swift Tests/Regression.swift -o "$temporary/regression"
"$temporary/regression"
for strings in Resources/*.lproj/Localizable.strings; do
    plutil -lint "$strings"
done
