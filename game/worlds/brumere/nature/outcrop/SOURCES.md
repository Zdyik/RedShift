# Brumere stone and woodland scans

All geometry and source photographs used here are [CC0 assets from Poly Haven](https://polyhaven.com/license). The developer's Road to Vostok outdoor images informed the art direction. No model, texture, code, or screenshot from that game is included.

| Asset and creator | Source | Brumere use |
| --- | --- | --- |
| [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01), Kless Gyzen | [2K glTF file manifest](https://api.polyhaven.com/files/rock_moss_set_01) | Six separate moss-covered boulders, their two lower detail tiers and three groups of eight gravel fragments. The scan supplies colour, OpenGL normal and grayscale roughness. |
| [Tree Stump 02](https://polyhaven.com/a/tree_stump_02), Rob Tuytel | [1K glTF file manifest](https://api.polyhaven.com/files/tree_stump_02) | Second windfall stump. |
| [Dead Tree Trunk](https://polyhaven.com/a/dead_tree_trunk), Rob Tuytel | [1K glTF file manifest](https://api.polyhaven.com/files/dead_tree_trunk) | A full 3.05 m log and a 1.53 m fragment with a lower, narrower section. |
| [Tree Stump 01](https://polyhaven.com/a/tree_stump_01), Rob Tuytel | [Project scan](../../../jing/materials/scans/tree_stump_01_1k.gltf) | First stump. |
| [Pine Roots](https://polyhaven.com/a/pine_roots), Rob Tuytel | [Project scan](../../../jing/materials/scans/pine_roots_1k.gltf) | Two exposed root systems, omitting the original display offsets. |
| [Mossy Rock](https://polyhaven.com/a/mossy_rock), Rob Tuytel | [Project textures](../../../jing/materials/SOURCES.md) | Lichen colour and additional surface relief on upward-facing stone. |

The first three downloads were checked against all fifteen corresponding file sizes and MD5 digests in the official manifests. Nine original JPEGs are stored in this folder. The last three assets reuse the existing project textures. The wood scans use ambient occlusion and roughness in the first two channels of the ARM map. Only diffuse maps are decoded as sRGB. The normal maps are OpenGL tangent space.

## Offline preparation

[meshoptimizer](https://github.com/zeux/meshoptimizer/tree/v0.25/gltf) gltfpack 0.25.0 was used only at build time. Each input was passed through `-noq -kn -tr -kv -sp` with the following simplification limits. The two coarser rock tiers also used `-sa`.

| Source | Ratio | Error | Triangles per model |
| --- | ---: | ---: | ---: |
| Moss boulders, near | 0.21 | 0.04 | 1,048 to 3,474 |
| Moss boulders, middle | 0.023 | 0.06 | 168 to 380 |
| Moss boulders, far | 0.003 | 0.25 | 52 to 110 |
| Stump 01 | 0.056 | 0.025 | 2,298 |
| Stump 02 | 0.045 | 0.035 | 2,803 |
| Dead trunk | 0.027 | 0.024 | 2,748 |
| Roots | 0.016 | 0.034 | 1,295 to 1,304 |

[brumere_outcrops.glb](brumere_outcrops.glb) is a geometry-only glTF 2.0 library with 27 named meshes, 29,824 triangles total. Each boulder is centred in XZ and rescaled to a local Y range of −0.18 to 1.4 m for the existing collision height. The base width is 1.46 to 1.64 m. The roots are set 13 mm below the placement plane to hide the scan boundary. Gravel groups use rescaled, rotated coarse stones sunk about a third of their height, with eight chips per draw instance and 498 triangles per group. Normals were transformed by the inverse transpose. UVs are preserved. Godot generates supplementary screen-space LODs, tangents and shadow meshes during import.

The [mesh cache](../../outcrops.gd) binds the [weathering material](../../outcrop_scan.gdshader) at runtime. The colour variation and lichen mapping use the object basis and local coordinates, so shifting the world origin does not change the surface treatment. All files required for play are local.
