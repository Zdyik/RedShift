# Individual broadleaf plates

The six original JPEGs below are from ambientCG, released under [CC0](https://docs.ambientcg.com/license/). Each plate carries nine separate scanned leaves. The files retain the original 2K resolution and the asset names in the download archives.

| Source | Files used | Application |
| --- | --- | --- |
| [Leaf Set 024](https://ambientcg.com/view?id=LeafSet024) | Color, Opacity, NormalGL | Green branch leaves on hackberry, willow, flowering trees and shrubs |
| [Leaf Set 027](https://ambientcg.com/view?id=LeafSet027) | Color, Opacity, NormalGL | Autumn maple leaves and their petioles |

Green plates provide shared surface detail for multiple tree shapes. They are a rendering approximation of the species. The curved leaves on weeping branches and other small terminal blades also use the existing [island tree material](../botany/SOURCES.md). Needle sprays retain the [local Pine Tree 01 maps](../forest/SOURCES.md).

The original ZIP archive SHA-256 values are listed for reproducibility.

- [LeafSet024_2K-JPG.zip](https://ambientcg.com/get?file=LeafSet024_2K-JPG.zip) · `5E750C97B02717B94284128704039563ACDD40E3B01A2B4A852C08EFF61F5621`
- [LeafSet027_2K-JPG.zip](https://ambientcg.com/get?file=LeafSet027_2K-JPG.zip) · `5179FA43EEC246C4694D2FA41D82C4E9C433133842996AA7FDF7A049A9C9BF91`

## Geometry and material

[The branch generator](../../flora.gd) registers the petiole of each scan against the small twig, forms separate angled blades and keeps both tips and lower shoots responsive to the wind. Wider folded specimens use an intermediate spine. [The shader](../../flora_photo.gdshader) uses the normal scan and local pigment contrast for small ribs. Color, normal and opacity maps carry mip levels. Coarser silhouettes keep the earlier baked boughs.

| Foreground mesh | New terminal leaves per tree, excluding the extra folded specimens | Full triangles per tree |
| --- | ---: | ---: |
| Pine | — | 27,353 |
| Maple | 6,930 | 38,656 |
| Blossom | 6,930 | 40,966 |
| Willow | 6,930 | 42,220 |
| Dawn redwood | — | 30,260 |
| Hackberry | 12,960 | 63,112 |
| Juniper | — | 27,560 |

After changing leaf geometry or material bindings, rebuild both sets from the repository root and verify the stored files.

```powershell
godot --headless --path game --import
godot --headless --path game -s res://worlds/jing/trees/bake.gd
godot --headless --path game -s res://worlds/jing/trees/bake.gd -- native
godot --headless --path game -s res://tests/jinglan_trees.gd
godot --headless --path game -s res://tests/jinglan_botanical.gd
godot --headless --path game -s res://tests/jinglan_laminae.gd
```

The last check verifies that all nine UV cells are represented, each terminal triangle stays on a single leaf, stems and petioles meet, and the three imported maps have the expected resolution. It exercises five plant types with three geometry variants each.
