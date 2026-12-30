# Brumere terrain scans

The nine original 2048 × 2048 JPEGs in this directory are [Poly Haven assets](https://polyhaven.com/license) released under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The diffuse maps are colour images. The OpenGL tangent normals, displacement and packed ambient occlusion, roughness and metalness maps are linear data. The material reads only the first two channels of ARM.

| Files | Author and source | Installed role | Repeat |
| --- | --- | --- | --- |
| `forrest_ground_03_{diff,nor_gl,arm,disp}_2k.jpg` | Rob Tuytel, [Forest Ground 03](https://polyhaven.com/a/forrest_ground_03) | Pine needle mat, compact soil and fine twigs | 2 m |
| `forest_leaves_02_{diffuse,nor_gl,arm,disp}_2k.jpg` | Rob Tuytel, [Forest Leaves 02](https://polyhaven.com/a/forest_leaves_02) | Damp moss and decomposing litter | 3 m |
| `mud_forest_disp_2k.jpg` | eye-candy.xyz, [Mud Forest](https://polyhaven.com/a/mud_forest) | Rain collection and height blend, registered with the existing colour, normal and ARM maps in [the shared scans](../../../jing/materials/SOURCES.md) | 2.3 m |

The cliff material uses [Rock Face](https://polyhaven.com/a/rock_face) by Dario Barresi and Greg Zaal at 2.4 m, with a larger layer of [Mossy Rock](https://polyhaven.com/a/mossy_rock) and a separate projection of the same scan along gravel banks. [Sparse Grass](https://polyhaven.com/a/sparse_grass) supplies pasture. These three CC0 sets are reused from the shared project libraries.

[Ground bindings](../../ground_scans.gd) and [the terrain shader](../../ground_layers.gdshaderinc) share one material across streamed meshes. The height and projection logic uses the principles described in the [Terrain3D shader design notes](https://terrain3d.readthedocs.io/en/latest/docs/shader_design.html). No plugin or external runtime data is required. The geological strata, rain film, biome controls and surface transitions are project-specific. Heights affect shading only. Collision and track clearances are independent of the material.
