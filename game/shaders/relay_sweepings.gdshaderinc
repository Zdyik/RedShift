// The same two metres of scanned aggregate on the cycle track and public walk.
// Keep the warm, raised leaf fragments separate from the neutral road stone.
uniform sampler2D sweep_colour : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sweep_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D sweep_rough : repeat_enable, filter_linear_mipmap;

struct Sweepings {
	vec3 colour;
	vec2 normal_xy;
	float roughness;
	float stone;
	float leaf;
};

Sweepings sweepings(vec2 p, vec2 offset, float footprint){
	vec2 uv=p*.5;
	vec2 dx=dFdx(uv),dy=dFdy(uv);
	Sweepings scan;
	scan.colour=textureGrad(sweep_colour,uv+offset,dx,dy).rgb;
	scan.normal_xy=textureGrad(sweep_normal,uv+offset,dx,dy).rg;
	scan.roughness=textureGrad(sweep_rough,uv+offset,dx,dy).r;
	// Green median .038 linear, roughness median .875. Limit the range
	// so small quartz inclusions do not become white glints in sunlight.
	scan.stone=clamp((scan.colour.g-.038)*20.,-.56,.74);
	scan.leaf=smoothstep(.031,.085,scan.colour.r-scan.colour.b)*
		smoothstep(.083,.156,scan.colour.r)*(1.-smoothstep(.012,.064,footprint));
	return scan;
}
