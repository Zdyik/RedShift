// Photographic 3 x 3 pages in reading order. A 384 px cell has an
// integer extent through mip 7. At level 5 we retain 12 x 12 samples.
// The larger of the two participating mip footprints must stay inside
// the cell, including on geometry viewed at grazing angles.
vec3 patina_face(sampler2D atlas, float id, vec2 uv, float footprint) {
	float cell = clamp(floor(id+.5),0.,8.);
	vec2 origin = vec2(mod(cell,3.),floor(cell/3.));
	float lod = clamp(log2(max(1.,footprint*384.)),0.,5.);
	float margin = (.67*exp2(ceil(lod))+1.)/384.;
	vec2 page = clamp(uv,vec2(margin),vec2(1.-margin));
	return textureLod(atlas,(origin+page)/3.,lod).rgb;
}

vec3 patina_repeat(sampler2D atlas, float id, vec2 uv, float footprint) {
	return patina_face(atlas,id,1.-abs(mod(uv,vec2(2.))-1.),footprint);
}
