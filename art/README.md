# Models and print

These scripts build the props, readouts and labels in `game/assets/aboard`. You only need them to change something; the game ships with the results.

```sh
pip install bpy pillow fonttools brotli
python art/displays.py      # screens.webp, dock.webp, papers.webp
python art/aboard.py        # crew_kit.glb (the rooms are in aboard_rooms.py)
python art/bay.py           # bay_kit.glb
python art/hall.py          # hall_kit.glb: walls, columns, galleries and offices of the hangar
python art/hold.py          # hold_kit.glb: stair, landing, side walls, bulkhead and ramp of the ship
python art/engine.py        # engine_kit.glb: engine room
python art/passage_marks.py # passage_marks.webp, locker labels and contact wear
python art/passage.py       # passage_kit.glb, including passage_fittings.py
python art/control.py       # control_kit.glb: desks, chairs, equipment wall and sill of dock control
godot --headless --path game --import
```

The Kestrel pilot's eye is the origin for `game/scripts/cockpit.gd` and `game/scripts/kestrel_helm.gd`. The seat rails stand on the deck at y = -1.15 m. The pressure frame uses vessel coordinates and is offset by the eye at (0, 5.15, -34). If a display moves, move its retaining strips with it and keep the live surface a few millimetres forward of its backplate. Test oblique views on both sides while docked. The three upright screens provide local light on medium and high settings. The two flat displays share the existing viewport sleep logic.

The Kestrel corridor uses original geometry in `passage_fittings.py` and the existing onboard fonts from `displays.py`. The first 1280 rows of the 2048 px lossless atlas carry printed plates. The lower band holds scratch and handling masks in red and green. Keep mipmaps enabled. The two clipped papers use the existing photo and shopping list on `papers.webp`. The cabin and workshop share a shader, with the plates and wear map enabled only in the cabin.

If you move the doors or change `SPANS` in `passage.py`, update `_passage_lights` in `game/scripts/kestrel_hold.gd` and `passage_bay` in `game/shaders/kestrel_cabin.gdshaderinc` to match. The footlights sit 65 mm above the deck, in front of the grilles. Keep them under the `passage_*` sections so that switching ships hides them. `passage_mode` in `game/scripts/planet_cabin.gd` synchronizes the diffuser materials and the per-instance wash. Check the three lighting modes and run `game/tests/ch01_cabins.gd` after adjusting the layout.

With Blender installed, you can also run `blender --background --factory-startup --python-exit-code 1 --python art/passage.py`. Set `PASSAGE_OUTPUT` to a separate GLB path to preview the model. Pass an optional destination directory to `passage_marks.py` when staging the atlas. Keep the centre aisle clear for 1.07 m on either side and check all three pairs of sliding doors on the Kestrel after import.

`smith.py` is the small modelling kit they share. Work in metres on the game's axes: x right, y up, z toward the viewer. Furniture has its back at z = 0 and vehicles point toward -z. Each finish is a material slot, and `game/scripts/crew_kit.gd` gives the slot its real material by name. Add a new finish there.

The structure of a room is modelled in place. `hold.py`, `engine.py` and `passage.py` work in the ship's own frame and `hall.py` makes modules that `game/scripts/bay_structure.gd` repeats round the hangar.

Two things are worked out while the models are written and stored in their vertex colours, so they cost nothing in the game. Red is how open a corner is to the room around it. Green is how much an edge gets rubbed. `solid.gdshader` turns the first into contact shade. The second chips the paint, and only on freight cases, because `crew_kit.gd` gives everything else almost no wear. The offices behind the hangar windows store their light the same way.

## Building rules

Taken from photographs of working hangars, launch-site high bays, ship engine rooms and a space station.

- A stair is two channel stringers with open treads bolted between them. The nose is turned down and painted. Rails are tube, on feet with two bolts, and the ends come back to the knee rail.
- A platform is plate on beams inside an edge channel. From below you see the beams, the services and the lamps.
- Hangar walls are ribbed sheet behind rolled rails. The first five metres are concrete and panels, with pipes, cable trays, doors and shutters.
- A window is dark glass set back in a deep frame. The light belongs to fittings in the room behind it.
- Pipes and cables stand off the wall on brackets and have flanges, clamps and valves.
- Panels are a size somebody could carry, with a real gap between them. Nothing is embossed to suggest a part that is not there.
- No stains. Paint is one even colour and floors are swept. A mark needs a cause you can point at, such as a tyre in a drive lane. Realism comes from shape, thickness, clean materials and light, never from noise laid over a surface.

Any model here can be opened and changed in Blender. Keep the object names and the slot names.

## The city: `art/town`

The shops, the towers, Line 3, the street furniture and the deck they stand on. These are written with numpy alone, so Blender is not needed. The reference was a film of a Tokyo crossing at dusk, used only for how finely everything is built and lit. Every object is station design: pressure modules, ports, coolant mains, projected signs, a maglev.

| File | Makes |
| --- | --- |
| `signs.py` | the sheet of screens, panels and projections |
| `shops.py` | the nine shops, and what each shows through its window before the real room is there |
| `blocks.py` | the six makes of block: storey, street floor, roof, tower rings, rims and corners, outside stair |
| `line.py` | the trains, their doors, the platforms, stairs, lifts and station names |
| `street.py` | light masts, guide pylons, docks, dispensers, planters, stalls, booths |
| `ground.py` | the light all of that throws on the deck |
| `mason.py`, `hull.py`, `fittings.py` | the kit: solids and materials, station parts, rooms and furniture |
| `lumen.cpp` | the path tracer that works out the light |

Each corner of a model stores its paint, its finish and the light that reaches it, with two bounces, from every lamp and sign of its own building. The game adds reflections and moving light. A building is three or four draws and needs no lamps.

```sh
pip install numpy opencv-python cairocffi fonttools mapbox_earcut
cd art/town            # install the fonts in fonts/ first: signs.py finds them by name
mkdir -p build/out
g++ -O3 -march=native -ffast-math -shared -fPIC -pthread lumen.cpp -o build/liblumen.so
python signs.py build/out/town_signs && cp build/out/town_signs.webp ../../game/assets/town/
python shops.py noodle wash          # any names, or none for all of them; SPP=40 sets the samples
godot --headless --path ../../game --script "$PWD/mason_import.gd" -- "$PWD/build/out" $(cat build/out/made.txt)
godot --headless --path ../../game --script "$PWD/ground.gd" -- test=relay ch=1 list="$PWD/build/out/spots.json"
python ground.py build/out/spots.json ../../game/assets/town/ground.webp
godot --headless --path ../../game --import
```

The light needs `lumen.cpp` built as a shared library, which these commands do on Linux.

**Station rules**

- A wall is a module with a rolled edge, a gasket gap and a service recess to the next one. Nothing is a flat box.
- A port has a bezel, a throat with real depth and a room or a shelf behind it.
- Pipes and mains sit in the recess between storeys, in clamps.
- A lit line is a thin thread let into a joint. It shows an edge, a route or a state.
- People read size from the pavers, the steps and the handrails, so those keep real measurements.
- No present-day street objects: no signals, road paint, asphalt, brick, wood barrels or fire escapes.

## Kestrel 7

Run these from the repository root after changing the hull or vector drives. Blender exports the shared hard-surface kit. Godot captures the cruise pose, seven lift poses and four combat poses for the instrument scan.

```sh
blender --background --factory-startup --python-exit-code 1 --python art/kestrel_frame.py
godot --headless --path game --import
godot --headless --path game --script res://tests/kestrel_frame.gd
godot --path game --script "$PWD/tools/kestrel_scan.gd"
godot --headless --path game --import
```

Keep the local elbow axis, bell spacing and exit depth in agreement with `game/scripts/kestrel_arc.gd`. The onboard pressure liner comes from `kestrel_refit.glb`. The six iris gear tracks come from `vessel.glb`.

## Chapter 1 flight models

The seven ships share the crew pressure hull. `fleet_hulls.py` and `planet_ships.py` import the mesh tools in `kestrel_frame.py`. Build only the outer parts when changing a grapple, survey arm or fairing. The grapples and survey arms are modelled in their closed starboard poses in ship coordinates. The forearm pins in `game/scripts/fleet_bow.gd` and the aft vector drive pivots in `game/scripts/ship_roster.gd` must match the Blender frames. Port assemblies mirror their starboard transforms.

Each regional GLB contains an entire exterior in vessel space. The common flight cabin, landing shoes and boarding well stay in their original positions. Hide the old vector drives, shell, jets and emissive components when fitting these ships. Keep the ramp opening clear through the whole stroke. Only Nightbell uses `game/scripts/planet_rig.gd`. Its local wheel centres, crank radius, crosshead and connecting rod length must agree with the Blender frames. All regional scanner tiles repeat the same fixed view. The two movable rods in the cockpit proxy follow the locomotive's running gear. To rebuild a single regional kit append `-- Zhaoshui`, `-- Nightbell` or `-- Nacre` to the second Blender command. The portrait tool accepts a subset of zero-based ship indices, for example `-- 4 5 6`.

### Walkable interiors

`planet_cabins.py` generates each regional living deck in vessel metres. Keep the fore and aft thresholds of the middle bay at Z -13 and +3. The pleasure boat opens the port tea room at both ends. The express has a starboard aisle, two vestibules and a sliding restaurant door. The planetarium uses a circular plinth, a full walking loop and an open locker lobby. The bridge, navigation table, galley, bunks, medical equipment and armory keep their service connections.

`PartitionCollider` supplies invisible collision faces. Its two pairs of wall returns replace the long original faces as far as the neighbouring door jambs. When moving a doorway, update the mesh, collision and the corresponding position in `planet_cabin.gd`. The moving door, lock strip, fire equipment and sign use this position. `Armillary` and `Needle` have local pivots. Keep them separate from the fixed furniture. The cabin test samples standing clearance, both walking lanes, the crew locker and service points, door leaves, light states, and swaps back to the original ships.

From the repository root, with Blender and Godot on PATH, use PowerShell to rebuild the meshes, seven menu portraits and six scanner atlases for the additional ships. The two render tools require a GPU.

```powershell
blender -b --factory-startup --python-exit-code 1 -P art/fleet_hulls.py
blender -b --factory-startup --python-exit-code 1 -P art/planet_ships.py
blender -b --factory-startup --python-exit-code 1 -P art/planet_cabins.py
godot --headless --path game --import
godot --path game --script (Resolve-Path tools/fleet_portraits.gd).Path
foreach ($index in 1..6) {
    godot --path game --script (Resolve-Path tools/kestrel_scan.gd).Path -- $index
}
godot --headless --path game --import
godot --headless --path game --script res://tests/kestrel_frame.gd
godot --path game --audio-driver Dummy --script res://tests/ch01_cabins.gd
godot --path game --script res://tests/ch01_title.gd -- test=title ch=0 q=2
godot --path game --script res://tests/ch01_flight.gd -- test=flight ch=1 q=2 fromtitle=1 capture_set=fleet airframe=2 swap=3
godot --path game --script res://tests/ch01_flight.gd -- test=flight ch=1 q=2 fromtitle=1 capture_set=heritage airframe=4 swap=5
```
