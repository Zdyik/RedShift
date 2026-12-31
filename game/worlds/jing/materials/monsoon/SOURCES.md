# Tropical leaf plates

These twelve original JPG files total 15,526,702 bytes before import. All three model texture sets are from Poly Haven, under its [CC0 asset license](https://polyhaven.com/license). We checked the individual files against the MD5 values supplied in the public download metadata. The geometry is built in [rain_blades.gd](../../trees/rain_blades.gd). Source pictures of games and videos are excluded.

| Model | Texture selection | Application |
| --- | --- | --- |
| [Potted Plant 02](https://polyhaven.com/a/potted_plant_02) | [Leaves](https://api.polyhaven.com/files/potted_plant_02) diffuse and OpenGL normal at 4K, alpha and roughness at 2K | Shield leaves, two offset attachment points |
| [Calathea Orbifolia 01](https://polyhaven.com/a/calathea_orbifolia_01) | [Diffuse, OpenGL normal, alpha and roughness](https://api.polyhaven.com/files/calathea_orbifolia_01) at 2K | Short, striped rosettes |
| [Anthurium Botany 01](https://polyhaven.com/a/anthurium_botany_01) | [Diffuse, OpenGL normal, alpha and roughness](https://api.polyhaven.com/files/anthurium_botany_01) at 2K | Epiphytes and the interior tissue of the larger, split paddle leaves |

The plantain is a visual interpretation. Its veins and taper are modeled on a blade using the anthurium surface as a substitute, with fibre variation from the existing [Knotted Pine Bark](https://polyhaven.com/a/knotted_pine_bark) color map. The plates are atlases with several leaves per file. A single blade samples a portion of the full resolution. The shader adds microscopic reticulation, local variations in roughness, and beaded highlights that fade with distance. These effects do not track rainfall or water accumulation.

See also the [ambientCG foliage references](../canopy_detail/SOURCES.md) and [previous plant scans](../botany/SOURCES.md).

## Light and stem surfaces

The additional [Rainforest Trail](https://polyhaven.com/a/rainforest_trail) environment from Poly Haven uses the [CC0 asset license](https://polyhaven.com/license). The original 2K HDR file is 7,671,316 bytes. The shader uses the probe for nearby leaf reflections, with a day-dependent weight. The six comparison photographs are views from this same panorama rendered through the game's AgX tone curve. They do not replace the world sky.

The stems also reuse [Tree Small 02](https://polyhaven.com/a/tree_small_02) branch color and the normal map of Knotted Pine Bark, plus [LeafSet024](https://ambientcg.com/view?id=LeafSet024) for tissue variation. All three are CC0. No additional copy of these textures is required. These are material surrogates for the modeled petiole and sheath.
