# Sculpted relief

`relief_normal.webp` and `relief_mask.webp` are our own work, baked by [native/tools/relief_baker.cpp](../../../native/tools/relief_baker.cpp). No outside texture went into them. Each holds twenty tiles of 1024 × 1024, imported as a texture array of five by four.

| Tiles | What they are |
| --- | --- |
| 0 – 7 | Things pressed into or cut out of one panel: plain sheet, a recessed field, louvres, a hatch, stiffening ribs, a grille, a conduit, exterior armour |
| 8 – 15 | Grain of a material: brushed and blasted metal, orange peel, moulded plastic, weave, tread, worn steel, wood |
| 16 | Four fastener heads |
| 17 | Fingerprints and wipe marks |
| 18 – 19 | Rubber and felt |

The normal map keeps slope in red and green (OpenGL convention). The mask keeps height, ambient occlusion, a roughness offset and convex edges. Joints, rolled edges and rows of fasteners are not in the tiles: `shaders/relief.gdshaderinc` draws them in millimetres, so a cover the size of a book and a deck plate do not share one scale.
