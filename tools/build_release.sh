#!/usr/bin/env bash
# Builds the signed Play Store bundle: build/android/chain_escape_release.aab
# The upload key and its password stay outside the project (~/keystores/).
#   GODOT=/path/to/godot tools/build_release.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
KEYSTORE="${KEYSTORE:-$HOME/keystores/chainescape-upload.keystore}"
PASSFILE="${PASSFILE:-$HOME/keystores/chainescape-upload-password.txt}"
[ -f "$KEYSTORE" ] || { echo "no keystore at $KEYSTORE"; exit 1; }
[ -f config/firebase.cfg ] || { echo "config/firebase.cfg missing: run tools/firebase_config.py"; exit 1; }
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="upload"
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(sed -n 's/^password (keystore and key): //p' "$PASSFILE")"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
rm -f build/android/chain_escape_release.aab
"$GODOT" --headless --path . --export-release "Play Store (release)" build/android/chain_escape_release.aab
ls -l build/android/chain_escape_release.aab
