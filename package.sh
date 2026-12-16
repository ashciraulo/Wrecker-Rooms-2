#!/bin/sh
set -eu
cd "$(dirname "$0")"
godot_bin="${GODOT:-godot}"
"$godot_bin" --version | grep '^4\.7\.2\.stable'
out=build/windows
mkdir -p "$out"
"$godot_bin" --headless --import
"$godot_bin" --headless --quit-after 120
"$godot_bin" --headless --script tests/run.gd
"$godot_bin" --headless --export-release "Windows Desktop" "$out/WreckerRooms.exe"
"$godot_bin" --headless --script tests/notices.gd
cp PLAY.txt "$out"
git rev-parse HEAD > "$out/REVISION.txt"
cd "$out"
zip -q -9 ../WreckerRooms-Windows-x64.zip WreckerRooms.exe WreckerRooms.pck PLAY.txt Godot-Notices.txt REVISION.txt
unzip -t ../WreckerRooms-Windows-x64.zip
