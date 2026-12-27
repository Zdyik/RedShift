# Brumere track bed

The four 2048 × 2048 JPEGs are unmodified [Gravel Stones](https://polyhaven.com/a/gravel_stones) maps by Amal Kumar, published by Poly Haven under [CC0 1.0](https://polyhaven.com/license). Their sizes and MD5 checksums were checked against the [asset manifest](https://api.polyhaven.com/files/gravel_stones). All four are stored locally.

| File | Use |
| --- | --- |
| `gravel_stones_diff_2k.jpg` | sRGB aggregate colour on the bed and the raised stones |
| `gravel_stones_nor_gl_2k.jpg` | OpenGL tangent-space normal |
| `gravel_stones_arm_2k.jpg` | Linear occlusion and roughness in red and green |
| `gravel_stones_disp_2k.jpg` | Short-range parallax and moisture in aggregate recesses |

The source patch spans two metres. [Ballast shading](../../ballast.gdshader) shows the scan over approximately 2.78 m to give its stones a coarser grade. The placement of the sleepers and the contact footprint share a single table of offsets and widths. A second small [geometry layer](../../tamping.gdshader) breaks up the silhouette along the sleeper edges. [The steel section and fittings](../../permanent_way.gd) are original meshes. Their [surface treatment](../../permanent_way.gdshader) also reuses the project's weathered plank and rust scans.

The visual references were Network Rail's [track components](https://www.networkrail.co.uk/our-work/looking-after-the-railway/track) and [expansion gaps on jointed rails](https://www.networkrail.co.uk/stories/how-we-prevent-tracks-from-getting-too-hot/). Dimensions are chosen for the fictional rolling stock. The track crown stays at 0.240 m above the surveyed grade. The contact treatment separates surface staining from sky visibility, following the distinction between indirect and direct light in Activision's [Practical Realtime Strategies for Accurate Indirect Occlusion](https://www.activision.com/cdn/research/PracticalRealtimeStrategiesTRfinal.pdf). No code or imagery from those references is bundled.
