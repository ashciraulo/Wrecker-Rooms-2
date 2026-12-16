# Wrecker Rooms · Receiving

A single-player first-person workshop for Windows x64. Read [PLAY.txt](PLAY.txt) for the controls and first shift. The playable area ends at the Fleet Service shutter. The other rooms and campaign systems in the [handover](GAME_DESIGN_AND_HANDOVER.md) are future work.

## Reproduce the build

Use Godot **4.7.2.stable.official.ed1daf0bf** (standard GDScript build). This cloud machine has `/usr/local/bin/godot` pointing to `/opt/godot/4.7.2/Godot_v4.7.2-stable_linux.x86_64`. The build uses the Compatibility renderer so the Linux software renderer and Windows export share the same OpenGL path. No editor session or add-ons are required.

On Linux x86-64 with Git, curl, zip and unzip, install the matching official files in a user-owned directory. Run these commands from the repository root.

```sh
base=https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable
tools=$(mktemp -d)
export GODOT="$tools/Godot_v4.7.2-stable_linux.x86_64"
export XDG_DATA_HOME="$tools/data"
(
  set -e
  cd "$tools"
  for file in Godot_v4.7.2-stable_linux.x86_64.zip Godot_v4.7.2-stable_export_templates.tpz SHA512-SUMS.txt
  do
    curl -fL "$base/$file" -o "$file"
  done
  sha512sum -c --ignore-missing SHA512-SUMS.txt
  unzip Godot_v4.7.2-stable_linux.x86_64.zip
  unzip -j Godot_v4.7.2-stable_export_templates.tpz 'templates/windows*x86_64*.exe' templates/version.txt -d "$XDG_DATA_HOME/godot/export_templates/4.7.2.stable"
)
./package.sh
```

With Godot and templates already installed just run `./package.sh`. It imports, launches headlessly for 120 frames, runs tests, exports, generates engine notices and checks `build/WreckerRooms-Windows-x64.zip`. Package from a clean Git tree so REVISION.txt identifies the sources. On this runner the template directory was `/tmp/wr/data/godot/export_templates/4.7.2.stable` with writable XDG cache and config directories under `/tmp/wr`.

## Development checks

- Run `godot --headless --script tests/run.gd` after import. It uses its own test save. It checks the ledger through both lots and spending routes, backup recovery, mid-car and signed-order restoration, first-lot sight lines, first wheel timing, pickup physics, deposits, the sighting, the door and reset. Integration tests aim programmatically and accelerate most removals.
- Run `mkdir -p build` then `godot --audio-driver Dummy --script tests/capture.gd` on a display for PNGs of the title, starting view, wheel and hopper. Xvfb and Mesa llvmpipe work. This uses a separate capture save.
- Save files are under `user://receiving.json` and `.bak` (normally `%APPDATA%\Godot\app_userdata\Wrecker Rooms` on Windows). The shift stores socket IDs as `24 * (lot - 1) + 12 * bay + part` with zero-based bays and parts. Work in progress resets on release. Loose parts return to the recovery zone on reload. The trolley is an extra HUD slot. Q drops a compact parcel.
- Tune `TIMES` and `SLOTS` in shift.gd. A full 48 parts at 1.7 s requires 81.6 s of continuous tool use, or 43.35 s with dual spanners after three. The campaign estimate at 9 s is 432 s. These exclude aiming and hauling. Measure real shift time, first payout, missed targets and empty trips during a Windows playtest. Check sound levels, GPU performance, mouse feel, prompts and the sighting before scaling up.

## Asset register and limitations

All workshop, vehicle, tool and figure meshes, materials, signage, interface and synthesised sounds are original project code in workshop.gd, main.gd and audio.gd. No purchased assets, external models, samples or voice recordings. Relief uses subtitles and a PA tone. The licence, author credits and third-party notices for [Godot](https://godotengine.org/license/) and its bundled resources are generated from the pinned engine into Godot-Notices.txt. No external asset receipts or modifications apply.

The art and animation are procedural prototypes. The clock is scenery, the shift starts from the menu and bare shells are replaced automatically between lots. The room has no automation or optional campaign jobs. Wine smoke tests do not establish native Windows performance or physical input and audio quality.
