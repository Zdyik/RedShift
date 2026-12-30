# Brumere freight and paving

The following [Poly Haven assets](https://polyhaven.com/license) are CC0. The original glTF, buffers and 1K maps are retained together. The archive of each asset lists the contributing artists. These files work offline. The game does not call a web service.

| Asset | Files and use |
| --- | --- |
| [Vintage Suitcase](https://polyhaven.com/a/vintage_suitcase) | `vintage_suitcase/` contains two finishes. Each set of four parts is assembled once and shared across the benches, counters and handcart. |
| [Wooden Crate 01](https://polyhaven.com/a/wooden_crate_01) | `wooden_crate_01/` supplies the rope-handled chest on the handcart and the pier. |
| [Wicker Basket 01](https://polyhaven.com/a/wicker_basket_01) | `wicker_basket_01/` holds tied parcels. |
| [Lantern 01](https://polyhaven.com/a/Lantern_01) | `Lantern_01/` supplies brasswork and glass. The engine replaces the transmissive finish with an opaque frame and a lit glass mantle. |
| [Cobblestone Floor 09](https://polyhaven.com/a/cobblestone_floor_09) | `cobblestone_floor_09_*_2k.jpg` supplies colour, displacement, OpenGL normals, ambient occlusion and roughness for the streets and squares. |

[Scattered Leaves 001](https://ambientcg.com/view?id=ScatteredLeaves001) from ambientCG is [CC0](https://docs.ambientcg.com/license/). The colour, opacity and OpenGL normal maps in `ScatteredLeaves001_1K-PNG_*.png` are from [the 1K PNG pack](https://ambientcg.com/get?file=ScatteredLeaves001_1K-PNG.zip).

## Implementation references

[Godot's material implementation](https://github.com/godotengine/godot/blob/master/scene/resources/material.cpp) and [its material guide](https://github.com/godotengine/godot-docs/blob/master/tutorials/3d/standard_material_3d.rst) describe depth mapping and offset limits. The paving uses an original, bounded five-step height search and shared world coordinates. All shading code and prop placement logic in this folder's parent are part of the game. No external code or add-on is required to load these assets.
