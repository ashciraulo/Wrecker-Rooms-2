#!/bin/sh
set -eu
cd "$(dirname "$0")"
godot_bin="${GODOT:-godot}"
"$godot_bin" --version | grep '^4\.7\.2\.stable'
out=build/windows
mkdir -p "$out"
"$godot_bin" --headless --import
"$godot_bin" --headless --quit-after 120
"$godot_bin" --headless tests/run.tscn
"$godot_bin" --headless --export-release "Windows Desktop" "$out/WreckerRooms.exe"
"$godot_bin" --headless --script tests/notices.gd
cp PLAY.txt CREDITS.md "$out"
sed 's/$/\r/' Tour.bat > "$out/Tour.bat"
(git rev-parse HEAD 2>/dev/null || echo "Night Shift source archive") > "$out/REVISION.txt"
cd "$out"
zip -q -9 ../WreckerRooms-Windows-x64.zip WreckerRooms.exe WreckerRooms.pck PLAY.txt Tour.bat CREDITS.md Godot-Notices.txt REVISION.txt
unzip -t ../WreckerRooms-Windows-x64.zip
