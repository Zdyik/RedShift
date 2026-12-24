# Seating, upholstery and prints

Poly Haven publishes the following [CC0 1.0 assets](https://polyhaven.com/license). Files are stored locally.

| Asset | Local use |
| --- | --- |
| [Arm Chair 01](https://polyhaven.com/a/ArmChair_01) | Library and studio chairs, screening rooms and reading suites. Original glTF, mesh buffer and three 1K textures |
| [Sofa 01](https://polyhaven.com/a/Sofa_01) | Apartment lounges and reading suites. Original glTF, mesh buffer and three 1K textures |
| [Autumn Hill View](https://polyhaven.com/a/autumn_hill_view) | A 2K HDR panorama sampled by the gallery print material |
| [Fabric Leather 01](https://polyhaven.com/a/fabric_leather_01) | Door inserts, console and steering trim. Colour, normal and roughness in the [surface library](../surfaces/SOURCES.md) |

The models are loaded through Godot's scene importer. The furniture templates reuse their imported meshes, align the foot plane to the floor and derive collision volumes from the placed dimensions. The panorama supplies three different framing and colour treatments in the suite partitions. No remote service is required at runtime.
