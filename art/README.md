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
python art/passage.py       # passage_kit.glb: corridor
python art/control.py       # control_kit.glb: desks, chairs, equipment wall and sill of dock control
godot --headless --path game --import
```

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
