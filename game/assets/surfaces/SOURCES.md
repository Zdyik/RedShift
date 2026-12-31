# REDSHIFT Chapter 1 surface library

The [Poly Haven asset license](https://polyhaven.com/license) releases the original textures under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). We ship local copies of 1K JPEG maps (1024 × 1024, except Rough Linen at 1024 × 1026, Wood Cabinet Worn Long at 1024 × 512 and Wool Boucle at 1024 × 1269). The game makes no web requests for materials.

| Set | Use | Files in this directory |
| --- | --- | --- |
| [White Plaster 02](https://polyhaven.com/a/white_plaster_02) | Interior walls, accent returns and suspended gypsum ceilings | Colour, OpenGL normal, roughness |
| [Herringbone Parquet](https://polyhaven.com/a/herringbone_parquet) | Parquet insets and contrasting perimeter borders | Colour, OpenGL normal, roughness |
| [Marble 01](https://polyhaven.com/a/marble_01) | Honed stone floors, commercial counters and sideboards | Colour, OpenGL normal, roughness |
| [Snow 02](https://polyhaven.com/a/snow_02) | Aurora Vale snowpack, cycleway edges and thawing footpaths | Colour, OpenGL normal, roughness |
| [Worn Rock Natural 01](https://polyhaven.com/a/worn_rock_natural_01) | Ember Mesa outcrops and planted sandstone basins | Colour, OpenGL normal, roughness |
| [Fabric Leather 01](https://polyhaven.com/a/fabric_leather_01) | Cabin upholstery, console and Aqua Club seating | Colour, OpenGL normal, roughness |
| [Metal Plate](https://polyhaven.com/a/metal_plate) | Service craft and fleet hulls | Colour, OpenGL normal, roughness |
| [Metal Plate 02](https://polyhaven.com/a/metal_plate_02) | Fleet hull wear and Tideglass rail fittings | Colour, OpenGL normal, roughness |
| [Concrete Floor](https://polyhaven.com/a/concrete_floor) | Aggregate on the station concourse, paving and creek stones | Colour, OpenGL normal, roughness |
| [Sparse Grass](https://polyhaven.com/a/sparse_grass) | Fine detail on the planted decks | Colour, OpenGL normal, roughness |
| [Asphalt 01](https://polyhaven.com/a/asphalt_01) | Exposed dry surfaces between wet areas on the trade deck | Colour, OpenGL normal, roughness |
| [Worn Asphalt](https://polyhaven.com/a/worn_asphalt) by Amal Kumar | Broken aggregate, windblown leaves and tyre wear on the outer avenues, shallow puddles and matching sign reflections on the trade deck | Colour, OpenGL normal, roughness, displacement |
| [Concrete](https://polyhaven.com/a/concrete) | Market window reveals, terrace walls and rooftop parapets | Colour, OpenGL normal, roughness |
| [Rough Linen](https://polyhaven.com/a/rough_linen) | Street pennants, cafe awnings, sunshades and valances | Colour, OpenGL normal, roughness |
| [Wood Cabinet Worn Long](https://polyhaven.com/a/wood_cabinet_worn_long) by Dimitrios Savva and Rico Cilliers | Stiles, rails and panels in the suites | Diffuse, OpenGL normal, roughness |
| [Weathered Brown Planks](https://polyhaven.com/a/weathered_brown_planks) by Dimitrios Savva and Rico Cilliers | Street bench slats | Diffuse, OpenGL normal, roughness |
| [Wood Table Worn](https://polyhaven.com/a/wood_table_worn) by Dimitrios Savva and Rico Cilliers | Last Light booth tabletops | Diffuse, OpenGL normal, roughness |
| [Brown Leather](https://polyhaven.com/a/brown_leather) by Rob Tuytel | Formed leather on pulls | Albedo, OpenGL normal, roughness |
| [Scratches 005](https://ambientcg.com/view?id=Scratches005) from ambientCG, [CC0](https://docs.ambientcg.com/license/) | Fine scoring on handles, casework, stone, cloth bindings and carried metal goods | `Scratches005_1K-JPG_Opacity.jpg`, linear mask only |
| [Floral Jacquard](https://polyhaven.com/a/floral_jacquard) by colormass and Rico Cilliers, Poly Haven [CC0](https://polyhaven.com/license) | Woven patterns and contrasting borders on suite rugs. The design is enlarged to suit carpet repeats. | Colour, OpenGL normal, roughness, all 1K |
| [Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet) | Coated steel, sheltered piers and wear around cladding joints on the trade deck | Colour, OpenGL normal, roughness |
| [Bark Willow](https://polyhaven.com/a/bark_willow) | Trees | OpenGL normal, roughness |
| [Red Brick 03](https://polyhaven.com/a/red_brick_03) | Brick façades | OpenGL normal, roughness |
| [Sandstone Blocks 05](https://polyhaven.com/a/sandstone_blocks_05) | Masonry, reveals, plinths | OpenGL normal, roughness |
| [Wood Floor](https://polyhaven.com/a/wood_floor) | Residential floors | OpenGL normal, roughness |
| [Wood Table 001](https://polyhaven.com/a/wood_table_001) | Cabinet fronts and slats | OpenGL normal, roughness |
| [Wool Boucle](https://polyhaven.com/a/wool_boucle) | Rugs and upholstery | OpenGL normal, roughness |
| [Terrazzo Tiles](https://polyhaven.com/a/terrazzo_tiles) | Counters and inlaid floors | OpenGL normal, roughness |

The last seven sets reuse colour from [botanical](../botanical/SOURCES.md). The suffixes `_diff_1k`, `_nor_gl_1k` and `_rough_1k` identify colour, tangent-space normals and perceptual roughness respectively. Source files follow the pattern `https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/{set}/{set}_{channel}_1k.jpg`.

The illustrated fabric panels in `../ui/signs/festival.png` are original AI-generated artwork. Each of the three columns occupies one 512 × 1024 section. The cloth shader handles seams, sampling guards, back faces and transmission.

## Rendering references

The local shaders build a cotangent frame from screen derivatives. Their roughness filter follows the principle of bounded normal variance described in [Filament's material guide](https://google.github.io/filament/main/materials.html#anti-aliasing-specularantialiasing). No Filament code or runtime is shipped. Lighting uses the existing Godot Forward+ pipeline, [screen-space illumination](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html#screen-space-indirect-lighting-ssil) and [distance fades for lights and shadows](https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html).
