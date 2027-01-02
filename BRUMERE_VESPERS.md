# Brumere · Vespers

[27 seconds in Belford](qa/evidence/brumere/vespers/Vespers.mp4) · [Interactive survey](tools/brumere_vespers.html) · [Loading illustration](qa/evidence/brumere/vespers/before/loading.png)

## Architectural direction

Start at the [original square](qa/evidence/brumere/vespers/before/axis.png) and compare the [same view today](qa/evidence/brumere/vespers/after/axis.png). Follow the lit dial down past the [openwork crown](qa/evidence/brumere/vespers/after/crest.png) and into the [covered entrance](qa/evidence/brumere/vespers/after/close.png). At pavement level the silhouettes beside the jambs resolve into a [pair of lamp bearers](qa/evidence/brumere/vespers/after/watch.png). In the [train shed](qa/evidence/brumere/vespers/after/aisle.png), the repeated iron ribs lead the eye to the unlit opening beyond.

- **Skyline.** The station, hotel frontage, clock tower and train shed described in [Historic England's St Pancras listing](https://historicengland.org.uk/listing/the-list/list-entry/1342037) informed the scale changes. Belford's four clock faces rise from a centre height of 40 to 45 m. Narrow galleries, pierced corner towers and a line of dark roof ironwork keep separate outlines against the cloud. Other cities retain their own landmarks.
- **Entrance.** The deep folds of the [Cleveland Museum of Art's Burgundian mourner](https://www.clevelandart.org/art/1958.66) informed the two new sculptures. Their hollow cowls, eight-spoke clasps, cast hands and caged lanterns were modelled for Brumere. The arch has a second stone order with open trefoils. A projecting carved canopy meets each jamb above its figure. Damp marks follow the stone's height above local paving across the five stations.
- **Light.** [Supermassive's account of selective visibility](https://www.unrealengine.com/developer-interviews/how-supermassive-games-redefined-itself-and-birthed-the-dark-pictures-anthology?lang=en-US) informed the separation of the warm threshold, dark passage and distant clock. Only every third small lamp on the arch burns. The platform lights remain usable. [Remedy's discussion of fog placement and reflections](https://www.remedygames.com/article/how-northlight-makes-alan-wake-2-shine) informed the wind-broken low mist and the cool opening behind the roofs. The sky and reflected rays share the same cloud function.
- **Street and train shed.** Selected wide shops have iron arches, hinged gates or boards in side bays. Entrances remain free. The raven-shaped waterspouts sit on corner brackets. Pier capitals, pierced structural arches, stained glass, wheel windows and lamp supports carry the portal's forms onto the platforms. All exterior work uses the existing continuous map.

## Review and limitations

The local gallery has 51 paired views and ten new detail views, all with a low-quality comparison. Captures use the game renderer without HUD or retouching. The old and new cameras have the same positions and lenses. Train timing, pedestrians and smoke can differ. Concurrent weather changes are present in the current build, so the comparisons include their effect on light and fog. These camera tests leave the player hidden and do not exercise the live weather cycle over a full session.

The portal test covers all five cities and all four streaming tiers. The minimum gap between the bounding boxes of the cowl and pendant is 29 mm. The central opening between the new plinth colliders is 17.624 m wide. The two statue meshes at each of two resolutions, the crest and the canopy passed winding and degeneracy checks. The reserved rail land, lighting, routes, world traversal, skyline, continuity, Rook and trestle tests passed. The route survey reached all 15,829 vertices. Ordinary walls remain at least 20 m from the railway centre line.

Godot 4.8 Forward+, RTX 5070 Ti Laptop GPU, 1600 × 900. Each sample at the square uses 45 warmup frames and 180 timed frames. The figures include the running world and reflect all concurrent changes. They are not isolated GPU timings.

| Run | Median frame time | 95th percentile |
| --- | ---: | ---: |
| Original high | 10.92 ms | 12.14 ms |
| Current high | 11.70 ms | 15.21 ms |
| Current low | 6.58 ms | 8.29 ms |

A preliminary high-quality run recorded 11.98 ms median and 49.84 ms at the 95th percentile. That spike did not repeat in the final capture. The renderer also prints the existing OpVectorExtractDynamic diagnostic in the original and current logs. No script or shader errors were logged during the final captures.

## Reproduction

Run from the repository root. The survey and film require a rendering device. The film is silent, with six shots and 810 frames. The gallery and film use local QA assets outside the game. To share them, include the before, after and low folders and Vespers.mp4 under qa/evidence/brumere/vespers.

```text
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_vespers.gd
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_horizon_continuity.gd
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_reserve.gd
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_gothic.gd -- vespers rural
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_gothic.gd -- vespers rural quality=low
godot --path game --resolution 1280x720 --audio-driver Dummy --fixed-fps 30 --disable-vsync -s res://tests/brumere_vespers_film.gd
ffmpeg -f mjpeg -framerate 30 -i qa/evidence/brumere/vespers/profile/rushes.mjpeg -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart -an qa/evidence/brumere/vespers/Vespers.mp4
```
