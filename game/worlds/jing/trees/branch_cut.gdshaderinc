// Coverage for the premultiplied 4 x 4 bough_atlas, from
// bake_boughs.gd -- coverage. The base opacity test covers 28.87% of
// the atlas. Linear interpolation keeps the moving cut continuous.
// Query the current pass's own LOD; a shadow texel and a display pixel
// need not span the same footprint. Never use a per-frame random test.
float bough_cut(float lod, vec2 uv) {
	float level=clamp(lod,0.,6.);
	// Cutoffs at integer levels: .500 .563 .578 .563 .535 .480 .398
	float threshold=.5+.063*min(1.,level)+.015*max(0.,1.-abs(level-2.));
	threshold-=dot(clamp(vec3(level)-vec3(3.,4.,5.),vec3(0.),vec3(1.)),
		vec3(.028,.055,.082));
	// Above 8 texels per cell the packing gutter does the work. Suppress
	// neighbour leakage at the boundary of the last few filtered mips.
	vec2 margin=abs(fract(uv*4.)-.5)*2.;
	return threshold+.32*smoothstep(4.,6.,level)*smoothstep(.74,.99,max(margin.x,margin.y));
}
