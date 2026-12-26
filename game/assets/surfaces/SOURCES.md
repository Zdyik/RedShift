# REDSHIFT Chapter 1 surface library

The [Poly Haven asset license](https://polyhaven.com/license) releases the original textures under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). We ship local copies of 1K JPEG maps (1024 × 1024, except Rough Linen at 1024 × 1026 and Wool Boucle at 1024 × 1269). The game makes no web requests for materials.

| Set | Use | Files in this directory |
| --- | --- | --- |
| [White Plaster 02](https://polyhaven.com/a/white_plaster_02) | Interior walls, accent returns and suspended gypsum ceilings | Colour, OpenGL normal, roughness |
| [Herringbone Parquet](https://polyhaven.com/a/herringbone_parquet) | Parquet insets and contrasting perimeter borders | Colour, OpenGL normal, roughness |
| [Marble 01](https://polyhaven.com/a/marble_01) | Honed stone floors, commercial counters and sideboards | Colour, OpenGL normal, roughness |
| [Fabric Leather 01](https://polyhaven.com/a/fabric_leather_01) | Cabin upholstery and console | Colour, OpenGL normal, roughness |
| [Metal Plate](https://polyhaven.com/a/metal_plate) | Raised tread on deck plates | Colour, OpenGL normal, roughness |
| [Metal Plate 02](https://polyhaven.com/a/metal_plate_02) | Secondary wear on painted steel, casings, hulls, vehicle paint, equipment and landing pads | Colour, OpenGL normal, roughness |
| [Concrete Floor](https://polyhaven.com/a/concrete_floor) | Aggregate on the station concourse, paving and creek stones | Colour, OpenGL normal, roughness |
| [Sparse Grass](https://polyhaven.com/a/sparse_grass) | Fine detail on the planted decks | Colour, OpenGL normal, roughness |
| [Asphalt 01](https://polyhaven.com/a/asphalt_01) | Exposed dry surfaces between wet areas on the trade deck | Colour, OpenGL normal, roughness |
| [Concrete](https://polyhaven.com/a/concrete) | Market window reveals, terrace walls and rooftop parapets | Colour, OpenGL normal, roughness |
| [Rough Linen](https://polyhaven.com/a/rough_linen) | Street pennants, cafe awnings, sunshades and valances | Colour, OpenGL normal, roughness |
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
