# Brumere · The gates and the vigil

[Compare the 80 views](tools/brumere_vigil.html) · [Watch the 30-second film](qa/evidence/brumere/vigil/Vigil.mp4)

From Belford passenger hall, cross the square towards the cathedral. The open gate leaves are fixed in position. The exterior landing and the perimeter path are accessible without a scene transition. The carved oak doors remain closed.

## Studies and in-engine views

| Generated study | Captured on the map | What to inspect |
| --- | --- | --- |
| [Gates](qa/evidence/brumere/vigil/reference/gates.png) | [Entrance](qa/evidence/brumere/vigil/after/entry.png) · [Latch](qa/evidence/brumere/vigil/after/sweep.png) | Rising ironwork, sockets behind the hinge straps, brass lock plates, casters, twisted rails and wet stone joints. |
| [Portal](qa/evidence/brumere/vigil/reference/portal.png) | [Portal](qa/evidence/brumere/vigil/after/portal.png) · [Effigy](qa/evidence/brumere/vigil/after/shrine.png) | Two carved mourners under ribbed canopies, foliate voussoirs, folded sleeves, wall sconces, cold stone and locally warm glass. |
| [Ridge](qa/evidence/brumere/vigil/reference/ridge.png) | [Workshop roof](qa/evidence/brumere/vigil/after/pots.png) · [Pots](qa/evidence/brumere/vigil/after/chimneys.png) | Roof spans, pierced iron ridges, clay chimney pots, lead flashing, cable anchors and a glazed lookout. |

The three generated images are art direction studies. The comparison uses 51 cameras from the [previous capture](BRUMERE_MINSTER.md), plus 29 new views. The two quality settings share the survey coordinates. Weather, traffic and pedestrians move independently. Some distant rows still share the same building shapes. The carved figures are procedural stone models. Small folds and hand details remain simplified at close range.

## City silhouettes

The church plan is shared. [Belford](qa/evidence/brumere/vigil/after/belford_roof.png) retains the two perforated stone spires. [Cinderwick](qa/evidence/brumere/vigil/after/cinderwick_roof.png) has a louvred industrial crown. [Verdant](qa/evidence/brumere/vigil/after/verdant_roof.png) has two ribbed copper cupolas. [Starminster](qa/evidence/brumere/vigil/after/starminster_roof.png) carries bronze armillary spheres. The [Capehaven](qa/evidence/brumere/vigil/after/capehaven_roof.png) daymark has an amber lantern.

## Checks

- [Gate and sculpture checks](qa/evidence/brumere/vigil/minster_check.log) cover 24 meshes, five cities, four detail levels, the four entrances, the rear path and a walk up and down the central steps.
- [Rail clearance](qa/evidence/brumere/vigil/reserve.log), [walking routes](qa/evidence/brumere/vigil/routes.log), [distance transitions](qa/evidence/brumere/vigil/horizon_continuity.log), [ironwork](qa/evidence/brumere/vigil/road_iron.log), [lighting](qa/evidence/brumere/vigil/lighting.log) and [world](qa/evidence/brumere/vigil/brumere.log) checks passed. The precipitation script now explicitly types the drying flag so the scene can initialise its weather.
- The full survey sampled the station-facing square on an RTX 5070 Ti Laptop GPU at 1600 × 900 in Godot 4.8 Forward+. Over 180 frames, [high](qa/evidence/brumere/vigil/high.log) recorded a median of 11.906 ms and a 95th percentile of 12.228 ms. [Low](qa/evidence/brumere/vigil/low.log) recorded 7.506 ms and 7.884 ms. This is a single camera. The final Belford retakes after small geometry refinements did not repeat the timing sample.
- The capture scripts are [brumere_vigil.gd](game/tests/brumere_vigil.gd) and [brumere_vigil_film.gd](game/tests/brumere_vigil_film.gd). The film uses 900 frames at a fixed 30 Hz. All viewer labels are external to the game.
