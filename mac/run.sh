#!/bin/sh
# Builds SilenceCut.app and opens it. Pass a video to open it too: ./run.sh talk.mov
set -e
video=${1:+$(realpath "$1")}
cd "$(dirname "$0")"
swift build -c release --product SilenceCut
app=.build/SilenceCut.app
mkdir -p "$app/Contents/MacOS"
cp .build/release/SilenceCut "$app/Contents/MacOS/"
cp Info.plist "$app/Contents/"
codesign --force --sign - "$app"
open -a "$PWD/$app" ${video:+"$video"}
