#!/usr/bin/env bash
# Builds the Android and Windows games into game/build/.
# Needs Godot 4.8 with its export templates, and the Android paths set in Godot's editor settings.
# Signing: GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD.
set -euo pipefail
cd "$(dirname "$0")"
godot="${GODOT_PATH:-godot}"
python3 ../tools/sync_loc.py
mkdir -p build
"$godot" --headless --import
"$godot" --headless --export-release Android build/partners-lost-signal.apk
"$godot" --headless --export-release Windows build/partners-lost-signal.exe
