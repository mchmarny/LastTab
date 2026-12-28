#!/bin/bash
# Builds LastTab.app (Apple silicon) next to this script.
# Needs Apple's Command Line Tools (xcode-select --install).
# Downloads nothing and installs nothing.
set -euo pipefail
cd "$(dirname "$0")"

APP=LastTab.app
MIN_MACOS=13.0

plutil -lint -s Info.plist

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"

swiftc -O -swift-version 6 -warnings-as-errors \
  -target "arm64-apple-macos$MIN_MACOS" \
  main.swift -o "$APP/Contents/MacOS/LastTab"

codesign --force --sign - "$APP"   # local (ad hoc) signature, no developer account
codesign --verify --strict "$APP"
echo "Built $PWD/$APP"
