# Jinglan stone inscriptions

The glyph coverage in `marks.res` was rasterised from [Ma Shan Zheng Regular](https://github.com/google/fonts/tree/main/ofl/mashanzheng) by the Ma Shan Zheng Project Authors. The original [SIL Open Font License 1.1](OFL.txt) accompanies this resource. The source font is not needed at runtime. Its SHA-256 is `6d2546bb189c732a8ca29af9e22457b152387d158aa459e4ac2ce1e51788b7fb`.

The 79 masks cover the existing site names and two special monuments. Each 256 × 256 tile holds a single mark. They are indexed on the shared stone mesh by `title_code` and never drawn on a separate camera-facing surface. Stone pores, metal leaf, the groove normal and weathering share the same local coordinates. The groove is represented by a normal perturbation, so it does not change the silhouette.

The painted wood signs and wrapping paper retain their original plates from the adjacent [artisan collection](../artisan/). The two-sided tea boards, the wharf signs and the main gates now use the original artwork in both map variants.

## Rebuild

1. Save the [source TTF](https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/mashanzheng/MaShanZheng-Regular.ttf) as `qa/evidence/type/jing/MaShanZheng-Regular.ttf` in the workspace, then verify its hash.
2. If the atlas of names changes, update the alphabet in [tablet.gd](tablet.gd). The shader divides the atlas into eight columns and ten rows. Keep that grid in sync if the character count outgrows 80.
3. From the workspace root, run `godot --path game --headless -s res://worlds/jing/materials/lettering/bake.gd`. The generator rejects missing or clipped glyphs.
4. For the two map variants, run `godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/jing_type.gd -- all`. The output directory is `qa/evidence/type/jing/after`. The baseline requires the original drawing code.
