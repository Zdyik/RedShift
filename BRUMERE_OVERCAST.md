# Brumere · Street light and wet stone

[Compare 65 camera pairs](tools/brumere_overcast.html) · [Watch the 30-second survey](qa/evidence/brumere/overcast/Overcast.mp4)

The local [street](qa/evidence/brumere/industrial/reference/street.png) and [tenement](qa/evidence/brumere/industrial/reference/tenements.png) studies show broken pools of lamplight between cool shadows. The first capture had a dry, continuous pavement, dark bars against dark hedges and repeated balconies. The revised [street](qa/evidence/brumere/overcast/after/terrace.png), [balcony](qa/evidence/brumere/overcast/after/court.png) and [garden](qa/evidence/brumere/overcast/after/park.png) use the normal scene lighting and weather.

## What changed

- A low moving cloud layer cuts the brighter part of the city sky into uneven openings. Reflected rays and the sky share the same shape. The cached light map samples settled weather so a lightning flash cannot remain on the buildings. The sky and the direct beam use the same light direction.
- The shadowed sides of masonry receive cooler light. Lit rooms share their position with the lit returns of the window opening. Door lamps illuminate nearby stone, paint and glass. Brass fittings suspend smaller bells below the awnings.
- Tall posts have a broader reflection and a downward beam that passes through the actual garden fence and street furniture. On high quality, that beam and its shadow fade together from 8 to 15 m. Lower presets retain the long reflection, lamp spill and contact shading. The extra foliage and water do not add a second weather clock.
- Wet patches follow stone height, mortar, wheel wear and drain channels. Narrow highlights break at the dry crowns. A small offset in the paving courses reduces long repeating seams. Wheel rims and cast feet have individual contact points. Batch culling now allows for the half diagonal of an 80 m cell.
- The ironwork includes replacement sections, occasional inverted scrolls, hanging plants, damp trays and rusty fixings. Garden guards seat on stone caps with interrupted joints. The topsoil has relief, debris and heavier shade beneath the planting. The [extra close-up](qa/evidence/brumere/overcast/after/box.png) was introduced after the baseline.

## Verification

Belford square, Godot 4.8 Forward+, 1600 × 900 on an RTX 5070 Ti Laptop GPU. Each run warms up for 45 frames and samples 180 frames.

| Capture | Median ms | 95th percentile ms |
| --- | ---: | ---: |
| Previous high | 11.630 | 12.205 |
| Revised high | 11.740 | 12.082 |
| Revised low | 7.162 | 7.550 |

These are single-view measurements. The weather, people, train and system load vary between runs. No full-route frame-rate guarantee is implied. The most visible remaining repetitions are the upper window spacing and the broad outlines of successive street corners. The bridge and coast are control views for the city lighting changes.

The three lighting presets passed the lamp, shade direction, shadow range, task-light budget and rebase checks. The 733 continuity checks, five-city reserve, ironwork, wet surfaces, weather, routes and movement checks passed. The corridor survey connected 15,829 of 15,829 vertices and retained the 18 m pavement setback. No changes to intercity traversal or switching worlds.

## Reproduce the review

- Run `godot --path game --resolution 1600x900 --disable-vsync --audio-driver Dummy -s res://tests/brumere_overcast.gd`. Append `-- quality=low` for low quality or `-- quick` for Belford only. The archived before directory comes from the earlier game revision.
- Run `godot --path game --resolution 1600x900 --disable-vsync --fixed-fps 30 --audio-driver Dummy -s res://tests/brumere_overcast_film.gd` for the silent 900-frame MJPEG stream in `qa/evidence/brumere/overcast/profile`. Encode at 30 fps for the MP4.
- For the gallery, keep `tools/brumere_overcast.html` beside the project's local `qa` tree. It reads `before`, `after`, `low` and `Overcast.mp4` under `qa/evidence/brumere/overcast` and the images under `qa/evidence/brumere/industrial/reference`.
