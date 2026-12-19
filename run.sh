#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
device="${SIMULATOR_ID:-$(xcrun simctl list devices available | awk -F '[()]' '/iPhone/ && !id {id=$2} /iPhone.*Booted/ {id=$2} END {print id}')}"
if [[ -z "$device" ]]; then
    echo "Install an iPhone simulator in Xcode first." >&2
    exit 1
fi
xcrun simctl bootstatus "$device" -b
open -b com.apple.iphonesimulator --args -CurrentDeviceUDID "$device" || echo "Open Simulator from Xcode to view the app."
xcodebuild -quiet -project IB8NXT.xcodeproj -scheme IB8NXT -configuration Debug \
    -destination "platform=iOS Simulator,id=$device" -derivedDataPath .build build
xcrun simctl install "$device" .build/Build/Products/Debug-iphonesimulator/IB8NXT.app
xcrun simctl launch --terminate-running-process "$device" hssn.IB8NXT
