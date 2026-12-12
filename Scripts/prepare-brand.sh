#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
ICON=Loglet/Assets.xcassets/AppIcon.appiconset/Icon.png
/usr/bin/sips -s format png -z 1024 1024 Brand/icon.jpg --out "$ICON" >/dev/null
