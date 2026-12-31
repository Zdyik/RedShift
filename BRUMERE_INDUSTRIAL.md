# Brumere · Station approaches and permanent way

[Open the local comparison gallery](tools/brumere_industrial.html) or [watch 31 seconds of in-engine footage](qa/evidence/brumere/industrial/Approach.mp4). The captures and generation studies are local QA assets outside the game. To share the gallery, include the `before`, `after`, `low` and `reference` folders and the film from `qa/evidence/brumere/industrial/`.

## Reading the scene

Start with the [view from the bank](qa/evidence/brumere/industrial/after/slope.png), then compare [the original street edge](qa/evidence/brumere/industrial/before/railway.png) with [the same camera after the work](qa/evidence/brumere/industrial/after/railway.png). The loading print informed the light, massing and finishes. The concept showing houses immediately against the line was discarded. The [open station study](qa/evidence/brumere/industrial/reference/approach.png) informed the railway alignment and the [street study](qa/evidence/brumere/industrial/reference/street.png) informed ordinary blocks. The game retains its nine connected surveyed routes.

- The first two 80 m blocks beyond each end of each station are open. Beyond them the inside edge of the pavement is 18 m from the centre of the double track. The closest principal wall is 20 m from that centre, or about 15.74 m from the outside of the ballast. Platforms and the station buildings are separate.
- Low broken shoulders lead to drainage channels, brick inlets and a worn walking strip. Stores, a cart, bundled sleepers and spare rails sit farther back. The planted banks use the terrain collision surface. Existing cross streets stay level. The ordinary town blocks have no running rails.
- The tower ends, arch tracery, street bays, rail fastenings, driving gear, coach underframes, viaduct and signal cabin use modelled parts. The Rook departures trolley is on a supported landing to the side of the walkway.
- The gallery separates concept images from game frames. Its paired shots share a camera and lens. Steam, lamps, train motion and weather can differ in time. The recording contains seven cuts and uses a fixed 30 Hz capture clock with no sound.

## Verification

The five-city reserve check built 292 principal façades across four detail levels at sampled near and distant lots. The route survey connected 15,829 vertices over 253.34 playable kilometres. The optional bridge test exercises the walkway with the player collider and opens and closes the departures menu.

Godot 4.8 Forward+, 1600 × 900 on an RTX 5070 Ti Laptop GPU. Each fixed-camera sample uses 40 warmup frames and 150 measured frames. Times are milliseconds between frames, not GPU-only cost or a prediction for the whole world.

| View | Original median | Current median | Current p95 | Low median |
| --- | ---: | ---: | ---: | ---: |
| Belford square | 11.01 | 10.41 | 10.70 | 6.33 |
| Rook steelwork | 9.35 | 11.08 | 11.63 | 6.42 |

The separate cross-world `town_facades.gd` suite reported one issue in Jing's shared casement mesh, 6,592 triangles against a strict limit below 6,500. Its Brumere checks did not add any failures. The Jing asset and the test limit were left unchanged.

## Reproduction

Run from the repository root with the Godot 4.8 executable. A rendering device is required for the last three commands.

```text
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_reserve.gd
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_routes.gd
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_trestle.gd -- board
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_industrial.gd
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_industrial.gd -- quality=low
godot --path game --resolution 1280x720 --fixed-fps 30 --disable-vsync --audio-driver Dummy -s res://tests/brumere_rail_film.gd
```

The film script writes a Motion JPEG stream. Encode the silent MP4 from the same root.

```text
ffmpeg -f mjpeg -framerate 30 -i qa/evidence/brumere/industrial/profile/rushes.mjpeg -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart -an qa/evidence/brumere/industrial/Approach.mp4
```
