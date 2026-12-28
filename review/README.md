# Realism pass: before and after

Every picture is a frame of the running game on High, from the same place in both versions. The left half is the original and the right half is this version. All but the last two are through the player's own camera, and `game/tests/ch01_stills.gd` takes them, so you can repeat any of them.

## What changed in the picture

**Construction.** Walls, stairs, windows and platforms are now modelled the way real ones are put together, after photographs of hangars, launch-site high bays, a ship's engine room and a space station. A stair is two steel channels with open treads bolted between them. A window is dark glass set back in a deep frame with a furnished office behind it. The hangar walls are ribbed sheet behind rails, above concrete, pipes and doors. The ship's hold, ramp, corridor and engine room are frames, panels, insulation and pipework with gaps and thickness you can walk up to.

**Dock control.** The gallery over the hangar had block consoles and stripes for vents. It now has operator desks with switches, screens and chairs, a wall of equipment cabinets with real louvres, and a casing under the glass.

**Models.** These placeholder solids were replaced: tow tractor, propellant bowser, cargo containers, freight cases, tool cabinets, bunks, tables, galley, desks, consoles, medical bay, armoury, lockers and the reactor stand. They stand where the placeholders stood, with the same use points. Only the coolant valve moved, down to the front of its console. New equipment has collision of its own.

**Materials.** Surfaces are clean. Paint is one even colour, floors are swept, and nothing is stained, smeared or worn by noise. An earlier version of this pass did that and it looked wrong. What is left is faint tyre marks in the hangar's drive lanes and chipped corners on freight cases. Detail that used to be drawn onto flat faces is either modelled or gone. Smudges that came from the lighting are gone as well: the nebula outside no longer reflects on cabin ceilings, and false shadows no longer collect along them.

**Light.** Strips and panels are fittings with a housing. The hangar and the ship use near-neutral lamps, so colours read as they are. Area lights the size of the ceiling panels light the hold, the engine room and the cabins with soft shadows. The deck reflects the ship softly, the way painted plate does.

**Signs of life.** The freight beside the ramp is on its mark with one case still to be checked. Coolant loop B is half repaired: the valve is tagged, the seal kit is out and the display says why. One berth is slept in. The captain's locker does not quite shut.

**The city.** The trade deck was bare shop boxes in front of brick apartment towers. It is now built as part of a station: nine different shop buildings, six makes of residential module with ports, service mains and rounded edges, a maglev with a roofed platform, and a deck of ceramic pavers and composite plates. The bar was a film of a Tokyo crossing at dusk. Its density, construction and light are what was imitated, and none of its objects. The shops, doors, ladders, lifts, crossings and routes are where they were.

Layout, story, controls, cameras and level structure are unchanged. So is the palette, except in the city, where brick and sandstone colours became hull colours. Characters are placeholders and were left alone.

## Hangar Bay 3

| | |
| --- | --- |
| Foot of the ramp | ![ramp](ramp.jpg) |
| Freight beside the ramp | ![berth](berth.jpg) |
| Tow tractor | ![tug](tug.jpg) |
| Container stacks | ![stacks](stacks.jpg) |
| Along the wall | ![wall](wall.jpg) |
| Crew at pad 6 | ![crew](crew.jpg) |
| Across the hall | ![hall](hall.jpg) |

## Aboard the Kestrel

| | |
| --- | --- |
| Hold, forward | ![hold](hold.jpg) |
| Hold, aft | ![freight](freight.jpg) |
| Engine room | ![engine](engine.jpg) |
| Coolant console | ![console](console.jpg) |
| Corridor | ![corridor](corridor.jpg) |
| Mess | ![mess](mess.jpg) |
| Berths | ![bunks](bunks.jpg) |
| Captain's cabin | ![captain](captain.jpg) |
| Medical bay | ![medbay](medbay.jpg) |
| Bridge | ![bridge](bridge.jpg) |

## Station

| | |
| --- | --- |
| Dock control | ![dock control](dock_control.jpg) |
| Concourse, at the gates | ![concourse](concourse.jpg) |

## The city

| | |
| --- | --- |
| Trade deck | ![trade deck](city_square.jpg) |
| Orbit Noodles | ![noodles](city_noodles.jpg) |
| Seed Exchange and the clinic | ![shops](city_shops.jpg) |
| Under Line 3 | ![under the line](city_line3.jpg) |
| On the platform | ![platform](city_platform.jpg) |
| Homes by the lift | ![homes](city_row.jpg) |

## Cost

Counted by the engine in the frames above, on High at 1280 × 720. Draws and triangles include the shadow maps.

| Place | Draws before | Draws after | Million triangles before | after |
| --- | --- | --- | --- | --- |
| Foot of the ramp | 2440 | 3011 | 1.97 | 3.51 |
| Freight beside the ramp | 1041 | 1602 | 0.94 | 2.37 |
| Tow tractor | 1613 | 1994 | 1.16 | 2.47 |
| Across the hall | 2624 | 2890 | 2.27 | 3.23 |
| Engine room | 2941 | 2486 | 2.08 | 3.65 |
| Corridor | 3738 | 2989 | 2.86 | 4.18 |
| Mess | 3650 | 3265 | 2.63 | 3.52 |
| Captain's cabin | 2298 | 2644 | 1.68 | 2.96 |
| Medical bay | 3630 | 3109 | 2.69 | 4.04 |

Video memory went from 2171 to 2680 MB at the same places.

The city, counted the same way:

| Place | Draws before | Draws after | Million triangles before | after |
| --- | --- | --- | --- | --- |
| Trade deck | 871 | 1225 | 4.33 | 7.75 |
| Orbit Noodles | 1025 | 1380 | 4.46 | 8.37 |
| Seed Exchange and the clinic | 1051 | 1400 | 4.54 | 8.83 |
| Under Line 3 | 898 | 1311 | 4.46 | 9.06 |
| On the platform | 965 | 1306 | 4.43 | 8.65 |
| Homes by the lift | 550 | 620 | 3.94 | 4.44 |

Video memory in the city went from 2133 to 3079 MB on High. On Low the trade deck is 6.46 million triangles.

The structure is modelled now, so there are more triangles. Frame rate was not measured, because this was made on a machine without a graphics card. Run `Run_Benchmark.bat` for the figures that matter.

What keeps it in hand: a room is drawn only while its door is open, furniture is welded into one mesh per finish, repeated wall and window modules are drawn as one batch, shadow maps draw a coarse stand-in instead of the furniture, props carry levels of detail, and the ribs of the wall sheeting flatten out with distance. Medium and Low leave out the traced lamp shadows. A city building is three or four draws with its light stored in it, and storeys further than 58 m away use a plainer copy.

The first start after the update takes longer, because Godot has to import the new files and build the new shaders.

## What was tested

Seventeen of the project's headless tests pass on this version, including contact, clearance, crew, exploration, station, arcade, flight service, combat, arsenal and player movement. Two of them expect something new. `ch01_surfaces.gd` counts 38 scanned textures instead of 41, because three are no longer used on hard surfaces. `ch01_contact.gd` looks for the dock control screens a metre nearer the window, where the new desks hold them.

Not tested here: the game on a real graphics card, and the Windows build of the new extension inside Godot. The Windows library loads and exports its entry point.

`game/scripts/contact_shadows.gd` and `game/shaders/compute/contact_shadows.glsl` are no longer used and can be deleted.
