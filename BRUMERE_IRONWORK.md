# Brumere · Wrought and welded iron

[Compare 35 camera pairs and eight extra views](tools/brumere_ironwork.html) · [Watch the 30-second survey](qa/evidence/brumere/ironwork/Ironwork.mp4)

The [street](qa/evidence/brumere/industrial/reference/street.png), [terrace](qa/evidence/brumere/industrial/reference/tenements.png) and [bridge](qa/evidence/brumere/industrial/reference/viaduct.png) studies informed the profiles. All comparisons and the film use the game renderer. The gallery and film are local review files. To move the gallery, retain its relative path to the before, after and low folders and Ironwork.mp4 in qa/evidence/brumere/ironwork.

## Where to look

- In each station square, walk alongside the six existing queue barriers. The original 7.36 m collision length remains. Rolled handrails change height slightly between fluted posts. Flat scrolls end in peened buttons, with crimped straps and a pierced centre. Weld fillets follow the sleeves. Compare [the old post](qa/evidence/brumere/ironwork/before/post.png) and [the new assembly](qa/evidence/brumere/ironwork/after/post.png).
- Garden beds carry pointed crests and short returns. The three collision strips over each stone bed leave the inner edge and the surrounding pavement open. Balcony bays have separate shopfront and end patterns, corner caps and returned braces.
- Rook keeps the through route and its trolley landing. Spliced sleeves, diagonal straps, a lower rail and anchor plates follow the bridge. At Saltwater Bay the pier and lighthouse have weathered pipe rails, bronze rub surfaces, welded sockets, fixing nuts and lifebelt carriers.
- The shared [wear maps](game/worlds/brumere/wear/SOURCES.md) and [surface library](game/assets/surfaces/SOURCES.md) supply scanned metal, normal maps, deposits and scratches. Rust takes hold around the collars and feet. The grip catches a narrower reflection. The turned surfaces in the square use three local projections to prevent streaks across the shoulders. World shifts leave the marks in place.

## Verification

The geometry check covers 12 meshes, with no invalid, degenerate or reversed faces reported in their full-resolution buffers. It also checks the reduced index ranges, socket fit and clearances. Detailed pier clamps and sleeves use distance culling. The 733 continuity checks passed, along with the rail reserve, bridge boarding, wet surfaces, light and world tests. The coast traversal covered 2,179 metres with three origin changes and no loss of ground.

The fixed view at Belford square used 45 warmup frames and 180 measured frames in Godot 4.8 Forward+ at 1600 × 900 on an RTX 5070 Ti Laptop GPU. Median and 95th percentile frame times were 11.46 / 12.69 ms before, 11.17 / 11.70 ms after and 7.04 / 8.50 ms on low. Dynamic actors, weather, streaming and machine load affect these figures. A single view cannot establish a speedup across the map.

## Reproduction

```text
godot --path game --headless -s res://tests/brumere_iron_check.gd
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_coast.gd -- city=5
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_trestle.gd -- board
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_wet.gd -- verify
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_ironwork.gd
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_ironwork.gd -- quality=low
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy -s res://tests/brumere_iron_film.gd
ffmpeg -f mjpeg -framerate 30 -i qa/evidence/brumere/ironwork/profile/rushes.mjpeg -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart -an qa/evidence/brumere/ironwork/Ironwork.mp4
```
