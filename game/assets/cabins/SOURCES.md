# Chapter 1 cabin artwork

These four original square colour plates were generated for RedShift using OpenAI ImageGen. They contain no baked lighting from the game. Keep the PNG sources and their Godot import settings together. The desktop build uses mipmaps, high-quality VRAM compression and anisotropic sampling.

| Plate | Where it is used | Projection |
| --- | --- | --- |
| `river_silk.png` | Zhaoshui gallery screens and cobalt transfer on the pot and vase | Each round frame has its own UV rectangle. The porcelain shader wraps the ink around each turned body. |
| `lotus_brocade.png` | Zhaoshui tea runner, bench pads, bedding and curtains | Woven repeat at the scale of the furniture, with a separate highlight on the gold thread. |
| `iris_glass.png` | Nightbell arched leaded windows | The arch and the panel below share one vertical UV projection. |
| `abalone.png` | Nacre shell, seating bases and dark stone inlays | A mirrored repeat follows each panel. Viewing angle modulates the colour of the polished layers. |

The normal, roughness and companion colour maps come from the existing [CC0 surface library](../surfaces/SOURCES.md) and the companion wood colour scan in `assets/botanical`. The graticule and moon phases are drawn in the dial shader.

Run `blender -b --factory-startup --python-exit-code 1 -P art/planet_cabins.py` from the project root to rebuild the three fitted kits, then `godot --headless --path game --import`. Check all three fits with `godot --path game --audio-driver Dummy --script res://tests/ch01_cabins.gd`. The placement of the tea service and the lamp feet matches the narrow contact shadows in `cabin_joinery.gdshader`. Move the matching coordinates if those props change.
