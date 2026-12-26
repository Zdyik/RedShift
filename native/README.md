# redshift_surface

A second GDExtension beside `redshift_lighting`. The game runs without it and only loses the effects below.

| Class | Purpose |
| --- | --- |
| `LocalShadowEffect` | A compositor pass. Traces the lamps that matter at each pixel through the depth buffer, so the many lamps without a shadow map still ground what stands under them. High preset only. |
| `LocalShadowRig` | Collects visible omni and spot lights every frame, ranks them for the current camera and hands them to the pass. `layers` picks which lamps count, so the ship's own lamps are used inside and the hangar's outside. |
| `FaceFitter` | Runs once per imported mesh. Writes the size of each flat rectangular face into `CUSTOM0`, which lets the relief shaders lay out real panels on models without useful UVs. |

## Build

```sh
cd native
git clone --depth 1 -b 10.0.1-stable https://github.com/godotengine/godot-cpp
scons platform=linux   target=template_release api_version=4.8
scons platform=windows target=template_release api_version=4.8 use_mingw=yes
```

The libraries go to `game/bin`. The Windows library links the C++ runtime statically and needs nothing besides system DLLs.

`tools/relief_baker.cpp` bakes the relief atlases (see `game/assets/relief/SOURCES.md`). `tools/stb_image_write.h` is by Sean Barrett, public domain or MIT.
