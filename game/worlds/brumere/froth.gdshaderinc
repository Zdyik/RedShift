// A bilinear tap evaluates a cubic value-noise lattice. The other three
// channels encode bubble distances, filtered before a sheet breaks up.
uniform sampler2D froth_map : filter_linear_mipmap, repeat_enable;

float fleck_noise(vec2 p){
	vec2 f=fract(p);
	return textureLod(froth_map,(floor(p)+.5+f*f*(3.-2.*f))/512.,0.).r;
}

float long_chop(vec2 p){
	vec2 q=p*2.03+17.1;
	return dot(vec3(fleck_noise(p),fleck_noise(q),fleck_noise(q*2.03+17.1)),vec3(4.,2.,1.)/7.);
}

vec3 bubble_distances(vec2 p,float pixel){
	float lod=max(.0,log2(max(1.,pixel*8.)));
	return textureLod(froth_map,p/64.,lod).gba;
}
