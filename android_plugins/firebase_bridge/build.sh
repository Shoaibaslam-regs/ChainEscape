#!/bin/sh
# Builds the bridge and puts it where the export plugin finds it.
cd "$(dirname "$0")" && ./gradlew --no-daemon -q assembleRelease && cp build/outputs/aar/firebase_bridge-release.aar ../../addons/firebase_bridge/bin/
