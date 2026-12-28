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
