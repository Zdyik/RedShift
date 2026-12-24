// Neon: glass tube signs on smoked plates, one cell of a sheet per quad. UV2.x is a seed for its ballast.
// The plate darkens what is behind it, so the sign reads against a bright wall.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cells = vec2(1.);
uniform float energy = 1.8;
uniform float plate_alpha = .62;
varying float seed;
void vertex(){ seed=UV2.x; }
void fragment(){
	vec2 g=UV*cells;
	vec2 id=min(floor(UV*cells-1e-4),cells-1.);
	vec2 f=g-id;
	if(!FRONT_FACING) f.x=1.-f.x;
	vec3 c=texture(art,(id+f)/cells).rgb;
	// Most run steady with a faint hum. One in six has a tired ballast.
	float t=TIME*(.8+.4*seed);
	float tired=step(.83,fract(seed*7.31));
	float drop=step(.72,vnoise2(vec2(t*7.,seed*90.)))*step(.45,vnoise2(vec2(t*.7,seed*31.)));
	float on=1.-tired*drop*.85;
	float hum=.94+.06*sin(TIME*41.+seed*50.);
	ALBEDO=c*energy*on*hum+vec3(.003,.004,.007);
	ALPHA=plate_alpha;
}
