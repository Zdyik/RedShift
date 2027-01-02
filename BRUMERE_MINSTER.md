# Brumere · The cathedral close

[Open the visual comparison](tools/brumere_minster.html) · [Watch the 30-second film](qa/evidence/brumere/minster/Minster.mp4)

At Belford, face away from the passenger hall and look across the square. The entrance to the close is straight ahead. A public path wraps around the church, with access on all four sides. Twelve stone steps lead up to the three closed portals. This pass covers the exterior and grounds only.

## Art direction and construction

| Generated study | In-engine view | Changes after review |
| --- | --- | --- |
| [Cathedral](qa/evidence/brumere/minster/reference/minster.png) | [Square](qa/evidence/brumere/minster/after/westgate.png) · [Belfry](qa/evidence/brumere/minster/after/carillon.png) | Octagonal spires with diminishing pierced courses and an inner weather roof. Each belfry has a parapet, traceried openings and a suspended pair of bronze bells. |
| [Street iron](qa/evidence/brumere/minster/reference/iron.png) | [Garden](qa/evidence/brumere/minster/after/garden.png) · [Scrolls](qa/evidence/brumere/minster/after/openwork.png) | Cast spearheads, two courses of rings, varied scrolls and end sockets. Mortar closes the gaps between the weathered blocks under the sloped coping. Raised soil beds sit behind the wall. |
| [Roofscape](qa/evidence/brumere/minster/reference/roofs.png) | [Corner](qa/evidence/brumere/minster/after/tiles.png) · [Back street](qa/evidence/brumere/minster/after/mansards.png) | Steeper broken slopes, stepped gables, pointed dormers on both sides of the ridge and groups of staggered chimney pots. |

The references are for review only. The film and stills come from the running world. The page contains 33 matched before and after views, 18 additional views and 51 low quality counterparts. The three reference images have independent perspectives. Weather, people and traffic may change between captures.

Each city uses the same underlying plan in block (0, 2). Stone, spire proportions and the presence of a crossing tower vary. The highest Belford finial reaches about 79 m above the street. The earlier apse extended into the rear path. Its revised five facets leave a clear walking route. The neighbouring block no longer sends a bridge or telegraph cable into the grounds. Rail routes and the world streaming grid remain unchanged. The broad silhouettes of some workshop rows and the shared church plan are still apparent.

## Verification

[Minster](qa/evidence/brumere/minster/minster_check.log) checks the four gates, rear lane, tower and window counts in five cities across four detail levels. A capsule walked from the pavement to the 1.92 m landing and back to the 0.12 m pavement in Belford. [Ironwork](qa/evidence/brumere/minster/road_iron.log), [rail clearance](qa/evidence/brumere/minster/reserve.log), [routes](qa/evidence/brumere/minster/routes.log), [distance transitions](qa/evidence/brumere/minster/horizon_continuity.log) and the [world test](qa/evidence/brumere/minster/brumere.log) passed.

Belford square facing the station, 1600 × 900, Godot 4.8 Forward+, RTX 5070 Ti Laptop GPU. The recorder warmed up for 45 frames and sampled 180.

| Run | Median ms | 95th percentile ms | Draw calls at capture |
| --- | ---: | ---: | ---: |
| [Previous high](qa/evidence/brumere/minster/baseline.log) | 11.987 | 14.527 | 3351 |
| [Revised high](qa/evidence/brumere/minster/high.log) | 11.828 | 12.379 | 4066 |
| [Revised low](qa/evidence/brumere/minster/low.log) | 7.565 | 8.114 | 2245 |

The added street and roof detail increased draw calls. These timings describe a single camera under changing conditions. They do not establish a speedup or predict performance in front of the church on other hardware.

Run `res://tests/brumere_minster_check.gd` with a fixed 60 Hz headless Godot process. The screenshot script is `res://tests/brumere_minster.gd` at 1600 × 900, with optional `-- quality=low`. The film script `res://tests/brumere_minster_film.gd` records 900 frames at a fixed 30 Hz.
