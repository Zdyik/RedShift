# Brumere wear maps

All six JPEGs are local 1K originals. No web service or texture authoring plugin runs with the game. The maps are imported with mipmaps. Only the diffuse map is sampled as sRGB. The OpenGL normal uses XY and the packed ARM map supplies ambient occlusion in red and roughness in green.

## ambientCG

The following three texture assets are released under [CC0 1.0](https://docs.ambientcg.com/license/). Only the opacity JPEG in each 1K JPG archive is used. These files are greyscale masks. They do not change the opacity of the rendered object.

| Original asset | Local file | Use |
| --- | --- | --- |
| [Scratches 001](https://ambientcg.com/view?id=Scratches001) | `Scratches001_1K-JPG_Opacity.jpg` | Directional abrasion on varnish, paint, leather and fittings |
| [Surface Imperfections 001](https://ambientcg.com/view?id=SurfaceImperfections001) | `SurfaceImperfections001_1K-JPG_Opacity.jpg` | Broken deposits around exposed rims, water marks, irregular roughness |
| [Fingerprints 001](https://ambientcg.com/view?id=Fingerprints001) | `Fingerprints001_1K-JPG_Opacity.jpg` | Oil film in hand contact areas |

## Poly Haven

[Rusty Metal 06](https://polyhaven.com/a/rusty_metal_06) by Amal Kumar is distributed under the [Poly Haven CC0 asset licence](https://polyhaven.com/license). The three files are `rusty_metal_06_diff_1k.jpg`, `rusty_metal_06_arm_1k.jpg` and `rusty_metal_06_nor_gl_1k.jpg`. Flake boundaries and pitting affect coating failure and surface response. Brass has a separate patina response.

The carriages and joinery also reuse [Weathered Brown Planks](https://polyhaven.com/a/weathered_brown_planks) and [Wood Cabinet Worn Long](https://polyhaven.com/a/wood_cabinet_worn_long) by Dimitrios Savva and Rico Cilliers from the project's [surface library](../../../assets/surfaces/SOURCES.md).

## Implementation reference

[Material Maker](https://github.com/RodZill4/material-maker) documents the separation of exposed areas from recesses in [Smooth Curvature 2](https://rodzill4.github.io/material-maker/doc/node_filter_smoothcurvature2.html). The game computes its own exposure values from local shape dimensions, profiles, damage vertices and contact regions. The fillets, timber generator and shader code here are project implementations. No Material Maker code or binaries are redistributed.
