# Workshop audio check • 0.4.3

The listening sample plays five seconds of the 0.4.2 mix, a second of silence and five seconds of the revised mix. The sighting knock starts 1.5 seconds into each pass, to the right of the listener. Both use the same recording gain, with short fades at the cuts.

The Godot mixer rendered a scripted stress scene with a camera listener. It combines a close ratchet, bolt pops, part removal, three nearby Gofer ratchets per tick, recurring warp charges, room tone, clanging and cash ticks. The figure is 12 metres away horizontally. The test uses the shared sighting knock, before any follow-up cues. Live sessions vary with timing, voice lines, distance, device and volume settings.

| Stereo signal | 0.4.2 | 0.4.3 |
|---|---:|---:|
| Work and environment | −15.2 dBFS | −25.1 dBFS |
| Sighting alone | −26.9 dBFS | −18.9 dBFS |
| Sighting relative to work | −11.7 dB | +6.2 dB |
| Combined peak over five seconds | −0.5 dBFS | −0.6 dBFS |

RMS uses both channels in the first second of the cue, from 1.5 to 2.5 seconds. Work and the cue were captured in separate passes with the same envelope triggered in each. The combined recording includes the master limiter. Figures are rounded and may vary slightly with audio buffer timing. A level advantage helps a sound stand out but cannot predict whether a player will notice it.

## Repeat the current mix

Run `godot --headless tests/mix_probe.tscn -- probe` in an imported project. The scene writes three interleaved stereo float32 files in build and reports sample rate and dropped frames. Use the reported sample rate when importing raw audio. The baseline was rendered against 07eb262 with ordinary sound calls for Gofer effects and no duck request in the work-only pass.

## Knock revision in 0.4.4

The earlier broadband measurement overstated how audible the knock would be on small speakers. Its strongest frequency in the isolated pass was 27 Hz. The new pass peaks near 329 Hz. A hollow three-hit pattern sits over the higher-pitched original sound. The measurement above describes 0.4.3 only.

Pipeworks uses paired metallic strikes, each panned from the valve. A custom distance curve replaces the original distance cutoff. The loss is limited to 4 dB even if the player moves away. The first strike briefly lowers competing sounds. The later pairs accelerate without repeatedly lowering the whole mix. The first and subsequent time limits remain 35 and 25 seconds.

Render the sounds with Python and NumPy using tools/audio/render_knocks.py. Run tests/valve_probe.tscn to capture the warning from the entrance. The scene writes build/valve.f32 using the same stereo format as the workshop test.
