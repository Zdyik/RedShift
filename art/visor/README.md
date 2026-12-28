# Chapter 1 visor artwork

The game reads one lossless, transparent atlas at `game/assets/ui/visor.webp`. It has 22 square 512 px illustrations and six 256 px inserts. The six-column packing order is in `pack.gd` and `game/scripts/visor_instruments.gd`. The last two cells hold four smaller sprites each. The Windows Forward+ import uses about 8 MiB for the texture and its mip chain.

At 1600 by 900, the large instruments occupy about 110 px. Hold the center of each cutout still and keep the original margins and orientation. The reflective edge faces the upper left. Dark metal sits below the moving contacts, glass and highlighted inserts. Preserve the inner rotor, lens center and fastener positions when repainting a layer. The visor samples real ammo and technique state. All text stays in Godot.

## Replace a layer

Use the PNG layers in the source archive, or extract them from a checkout with the first command below. Run from the repository root in PowerShell with Godot 4.8 on the path. Choose a fresh directory when extracting. The second command compares all RGBA pixels with the shipped atlas.

```powershell
$folder = Join-Path (Get-Location) 'qa/visor-layers'
$packer = (Resolve-Path 'art/visor/pack.gd').Path
godot --headless --path game --script $packer -- --unpack $folder
godot --headless --path game --script $packer -- --verify $folder
```

Edit a named transparent PNG, retaining its original dimensions. Use the next commands to rebuild the atlas from all 28 layers, import it, and capture the weapons in Chapter 1.

```powershell
godot --headless --path game --script $packer -- --layers $folder
godot --headless --path game --import
godot --path game --windowed --resolution 1600x900 --audio-driver Dummy --script res://tests/ch01_optics.gd -- test=combat ch=1 q=2 docked=1 manual_dialog=1
```

Review `qa/evidence/visor-hd/rack.png` as well as the full, half, empty and seated cylinder captures. To change a pivot or a mesh deformation, update the matching animation in `visor_instruments.gd`. The readouts use the existing combat clock and the cockpit uses its existing central display. No external animation runtime is required.

## Original art

The separate art archive includes the source sheets in `source/`, their generation notes, the normalized PNG layers in `layers/` and the studio tools. The game only needs the atlas and its import settings. To rebuild from the original plates, put the three sheets together with the Blender renders in a single folder. The measurements in `pack.gd` match those exact sheets.

```powershell
$source = (Resolve-Path 'source').Path
blender --background --factory-startup --python-exit-code 1 --python art/visor/studio.py -- $source vesper gale stack rook tube meteor cartridge plasma shell slug link phial
godot --headless --path game --script $packer -- $source
```

The miniature renders use Blender 5.2 Cycles. Its offline denoiser and sampling can vary by device. For a pixel-identical restoration, use the normalized layers. The source and material records are in `asset-manifest.json`.
