# Brumere field plants

Six unmodified 1024 × 1024 JPEG maps from [Poly Haven](https://polyhaven.com/license), released under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The diffuse images are sRGB. The matching alpha images are linear masks.

| Asset | Creator | Use |
| --- | --- | --- |
| [Grass Medium 01](https://polyhaven.com/a/grass_medium_01) | Rico Cilliers and Rob Tuytel | Five distinct grass clumps and fine seed heads |
| [Grass Medium 02](https://polyhaven.com/a/grass_medium_02) | Rico Cilliers | Curved single blades |
| [Weed Plant 02](https://polyhaven.com/a/weed_plant_02) | Rico Cilliers and Rob Tuytel | Low rosettes of insect-damaged leaves |

For each asset, the filenames follow `<asset>_diff_1k.jpg` and `<asset>_alpha_1k.jpg`. The file hashes are published in the manifests for [Grass 01](https://api.polyhaven.com/files/grass_medium_01), [Grass 02](https://api.polyhaven.com/files/grass_medium_02) and [Weed 02](https://api.polyhaven.com/files/weed_plant_02).

[Understory](../../understory.gd) builds new meshes around the texture islands. [Its shader](../../understory.gdshader) anchors each plant to one triangle of the collision grid, rotates the root pattern per cell, and applies wind in survey coordinates. The project requires no network connection to draw these plants.

Related sources include [woodland](../canopy/SOURCES.md), [terrain](../ground/SOURCES.md) and [rock and deadwood geometry](../outcrop/SOURCES.md).

The close grass geometry uses a pair of narrow color strips measured inside
the Grass Medium 02 alpha map. Tapered segments form the blade edges and
share their root with the coarser tussock. Separate triangular spikelets and
notched wood sorrel leaflets keep their silhouettes near the ground.
Altitude, slope and shade select between open pasture, woodland, exposed
ridge and shore. The [wet woodland habitat guide](https://www.woodlandtrust.org.uk/trees-woods-and-wildlife/habitats/wet-woodland)
informed the mix of sedges and ferns near water.

Design references for independent blades, wind response and root shading
include Eric Wohllaib's [GDC session](https://gdcvault.com/play/1027033/)
and [2Retr0's GodotGrass experiment](https://github.com/2Retr0/GodotGrass).
The implementation uses local mesh generation, instance buffers and
shaders with no plugin dependency.
