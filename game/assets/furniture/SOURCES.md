# Seating, upholstery and prints

Poly Haven publishes the following [CC0 1.0 assets](https://polyhaven.com/license). Files are stored locally.

| Asset | Local use |
| --- | --- |
| [Arm Chair 01](https://polyhaven.com/a/ArmChair_01) | Library and studio chairs, screening rooms and reading suites. Original glTF, mesh buffer and three 1K textures |
| [Sofa 01](https://polyhaven.com/a/Sofa_01) | Apartment lounges and reading suites. Original glTF, mesh buffer and three 1K textures |
| [Autumn Hill View](https://polyhaven.com/a/autumn_hill_view) | A 2K HDR panorama sampled by the gallery print material |
| [Fabric Leather 01](https://polyhaven.com/a/fabric_leather_01) | Door inserts, console and steering trim. Colour, normal and roughness in the [surface library](../surfaces/SOURCES.md) |

The models are loaded through Godot's scene importer. The furniture templates reuse their imported meshes, align the foot plane to the floor and derive collision volumes from the placed dimensions. The panorama supplies three different framing and colour treatments in the suite partitions. No remote service is required at runtime.

## Studio and observatory

These three [Poly Haven models are CC0](https://polyhaven.com/license). Each folder holds the original 1K glTF, binary mesh and referenced JPEGs. The meshes and materials are arranged at runtime by [relay_desk_props.gd](../../scripts/relay_desk_props.gd). They are small decorative parts of existing furniture and have no separate gameplay collider.

| Asset | Creator | In-game use |
| --- | --- | --- |
| [Stationery Supplies](https://polyhaven.com/a/stationery_supplies) | Mateusz Sadek | The studio artist's desk. Nine parts are rearranged around the pencil cup and batched into one surface. |
| [Camera 01](https://polyhaven.com/a/Camera_01) | Rajil Jose Macatangay | The second studio desk. Keep the winding strap and original surface maps. Approximate a coated objective and recessed aperture in [relay_optics.gdshader](../../shaders/relay_optics.gdshader). |
| [Binoculars](https://polyhaven.com/a/binoculars) | Derek Wight | An observer's worktop in the optics lab. Both barrels, hinge and strap retain their relative transforms. |

For a fresh download, the Poly Haven asset metadata at `https://api.polyhaven.com/files/{id}` lists the glTF URL under `gltf.1k.gltf`. Save its `include` files using the listed relative paths. The raw optical meshes share a local frame. In the game, the contact plane is derived from the lowest transformed vertex in the whole assembly.
