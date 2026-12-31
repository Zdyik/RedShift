# Brumere | Mechanical detail pass

The reference is the in-game Brumere loading painting. Keep its cool, wet roof planes, interrupted iron silhouettes, warm pockets of light and enveloping fog. Judge the result from a pedestrian's height as well as a maintenance worker's view.

## Work order and acceptance criteria

1. Record fixed views of Belford and Cinderwick before changing the art. Reuse the same camera, field of view and lighting for review.
2. Rebuild the station entrance and foundry drives. Show cut teeth, a running gap, open cast webs, supported shafts and a visible load path. Use the same tooth pitch within each train, opposite rotation, fixed phase and speed ratios. Inspect the mesh through a complete contact cycle.
3. Give the clock towers a working crank, a connecting rod of constant length and a guided slide. Check both ends of travel and a side view for collisions. Preserve the clocks.
4. Connect the surrounding architecture. Follow steam mains to their flanges and hangers, chimneys to their brick bases, glazing to its ribs and roof drainage to its outlets. Reserve ladders and service landings for accessible machinery. Keep the player route clear.
5. Let manufacturing and use determine the finish. Distinguish bright running faces, dark root grease, oily journals, sooty masonry and rain tracks. Keep the street readable in existing fog and exposure. No new text or global grading.
6. Review the same views at full size. Check silhouette continuity at reduced detail, draw workload, navigation and scene loading. Record limitations and links to captures below.

## Implementation and review

The [comparison viewer](tools/brumere_machinery.html) uses 22 paired views and nine single frames, including the loading painting. The [26-second film](qa/evidence/brumere/machinery/Brumere.mp4) shows five camera moves over two working stations. All motion comes from the game. The images, video and logs live in the workspace's ignored `qa/evidence/brumere/machinery` folder. Keep that folder beside the project to use these links.

| Location | What to inspect | Result |
| --- | --- | --- |
| Five station entrances | Gear spacing and contact from the pavement | 42-tooth wheel driving two 24-tooth pinions, oil cups and a shared bearing girder |
| Belford | Movement across top and bottom dead centres | Swept flywheel arms, 1.03 m crank throw, 3.22 m rod, guided crosshead, pressure dial, return pipe and caged lamp |
| Cinderwick | Tooth contact and light passing through the assembly | 60 and 30 teeth, independent pedestals, barred firebox, roof gallery, flanged mains and open stacks |
| Train sheds | Light through segmented glass, suspended signs and arch ends | Paired chords, riveted shoes, sign supports, glazed vent, rose tracery and rainwater heads |
| Street roofs | Skyline through fog and junctions with masonry | Tapered folds, finials, iron cresting, chimney walks, caged tank ladders and a stayed freight derrick with winch, reeving and hook |

The tooth generator uses an involute flank above the base circle with a small root relief and a running gap. The tooth counts determine the two shaft speeds. [KHK on involute geometry](https://khkgears.net/new/gear_knowledge/gear-nomenclature/involute-curve.html) and [gear ratios](https://khkgears.net/new/gear_knowledge/gear-nomenclature/number-of-teeth.html) informed the profiles. For the relationship between the guides, shaft bearing and crank, see the [Science Museum Group mill engine model](https://collection.sciencemuseumgroup.org.uk/objects/co51013/horizontal-tandem-compound-engine-c-1910-models-compound-steam-engines). The tower mechanism adapts that arrangement to a vertical installation. The geometry is original and the surface scans are already in the project.

## Verification

- [Gear and linkage tests](game/tests/brumere_mill_check.gd) found zero outline crossings at 64 samples per repeating pitch for each of two gear pairs in both detail tiers. The approximate closest separation ranged from 0.043 to 0.050 times the module. These are visual clearances. Both follower angles were checked over a full rotation. The test exercises the built linkage over 720 steps and compares phase after a district rebuild with a shifted origin.
- [Continuity](game/tests/brumere_horizon_continuity.gd) passed 733 checks across five stations and 120 street addresses. The roof, lighting, world and continuous route suites also passed. The route survey connected all 15,829 sampled vertices. The renderer emitted the same OpVectorExtractDynamic diagnostic on the baseline and final captures. No script or shader errors were logged.
- [Still capture](game/tests/brumere_machinery.gd) used Godot 4.8 Forward+ at 1600 × 900. The first 20 comparisons use the original baseline. The two crane comparisons use the city just before the derrick replacement. Weather, vehicle motion and the rotation of the mechanisms can differ between frames. Two cities received visual close-up review. All five use the shared station and roof code.
- [Motion capture](game/tests/brumere_drive_film.gd) ran at a fixed 30 ticks per second, 1280 × 720. The silent H.264 export decoded to 780 frames. It is separate from timing measurements.

### Rendering cost

Belford plaza with the same stationary camera, vsync disabled, 45 frames to settle, 180 measured frames on the RTX 5070 Ti Laptop GPU. Timings include the game loop. A short stationary sample cannot establish frame pacing during travel.

| Capture | Median ms | P95 ms | Draw calls | Rendered primitives |
| --- | ---: | ---: | ---: | ---: |
| [Original](qa/evidence/brumere/machinery/baseline.log) | 10.132 | 12.315 | 2,905 | 7,991,559 |
| [Updated](qa/evidence/brumere/machinery/release.log) | 10.415 | 11.350 | 2,952 | 8,533,071 |
| [Updated, low](qa/evidence/brumere/machinery/low.log) | 5.816 | 6.068 | 1,693 | 7,796,206 |

The Cinderwick foundry close-up increased from 3,753,330 to 5,137,302 rendered primitives and from 1,411 to 1,522 draw calls. This is the heaviest relative increase of the two highlighted views. It warrants separate timing on lower-end hardware. Moving castings share meshes by tooth count and tier. Smaller roof tips, gallery lamps and distant cranes use simpler geometry.

The drives are animated scenery. The pressure reading is a prop, the derricks are parked and there are no new climbable or operable objects. Existing collisions, station routes, map streaming and global fog settings are unchanged.
