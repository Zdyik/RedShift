shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, fog_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 0.;
uniform float charge = 0.;

void fragment(){
	// A pulse crosses the air gap on capture. Only the narrow collector bands persist.
	float v = UV.y;
	float head = 1.53*charge-.23;
	float x = (v-head)*14.;
	float crest = exp(-x*x);
	float rail = exp(-abs(v-.12)*86.)+.86*exp(-abs(v-.79)*72.);
	float glow = exp(-abs(v-.12)*10.)+.73*exp(-abs(v-.79)*12.);
	float striation = pow(max(0.,cos(UV.x*6.283185*72.+v*3.)),12.);
	float wave = pow(.5+.5*cos(UV.x*6.283185*4.-TIME*2.),4.);
	float energy = .033 + glow*.24 + rail*1.6 + (.26+.68*wave)*striation*.36 + crest*1.8;
	ALBEDO = vec3(.09,.62,1.0) * energy * strength;
	ALPHA = .73;
}
