# Wrecker Rooms • The Workshop

A standalone single-room branch for Godot 4.7.2. Open project.godot and press F5. The save profile is separate from the eight-area campaign on main.

The three lifts draw from eight batches of vehicles. A new lot changes incoming cars and leaves occupied bays intact. The shell counter is cumulative. Late special orders count deliveries from the start of their lot. Finish lot 17 to open the middle mouth. Walk into it to end the run. The credits return to the title. Older Workshop saves retain their progress and any Warp gofers become couriers with a free refit.

## Models and build

The five original GLB models in assets/takeover are ready to import. Run `blender -b --python art_src/sculpt.py` from the project root to rebuild them in Blender 4.3.2. The anatomical meshes are grouped by wave and material. The game applies wet tissue, contraction, surface wear and tool finishes in scripts/visual.

The original title and ending tracks are in `assets/score`. Rebuild with `python3 art_src/score.py` using NumPy, SciPy and FFmpeg.

Run `./package.sh` with Godot 4.7.2 Windows templates, zip and unzip installed. Set GODOT to the engine executable if needed. This branch runs the core, single-room progression, workshop horror and audio suites. The other area-specific scenes and tests belong to the original campaign and are inactive in this version. Run tests/workshop_review.tscn in a graphical session to capture four workshop stages in build/.

### Controls

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Move / look | WASD / mouse | Left stick / right stick |
| Run | Shift | Left stick click |
| Unbolt (hold) | Left mouse | Right trigger |
| Pick up, use, feed the Chute | E | X |
| Drop / throw | Q / right mouse | B / right bumper |
| Switch tool | 1-6 or mouse wheel | D-pad left/right |
| Powerups | R / T | Y / left bumper |
| Fullscreen | F11 | |
| Menu | Esc | Start |
