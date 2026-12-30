// 4 x 3 back-wall elevations, one photograph per physical recess.
// Derivatives are for the unwrapped ray hit, never the hashed atlas page.
vec3 recessed_photo(sampler2D sheet, float id, vec2 st, float footprint) {
	vec2 layout = vec2(4.,3.);
	vec2 tile = vec2(mod(id,4.),floor(id*.25));
	float lod = clamp(log2(max(1.,footprint*512.)),0.,5.);
	float inset = (.75*exp2(ceil(lod))+1.)/512.;
	return textureLod(sheet,(tile+clamp(st,inset,1.-inset))/layout,lod).rgb;
}
