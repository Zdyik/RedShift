shader_type spatial;
render_mode cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
uniform sampler2D rain_film : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment(){
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),2.2);
	float ribs = .5+.5*cos(UV.x*87.);
	// Channels gather water towards the hollow stem. The two edge
	// gaskets are fixed while narrow rivulets flow between the ribs.
	vec2 lane = UV*vec2(23.,6.);
	float wet = vnoise2(vec2(lane.x,lane.y+TIME*.68));
	// Residue remains pinned to the panes when the water moves.
	float bead = texture(rain_film,UV*vec2(3.,1.45)).r-.56;
	float w = smoothstep(.55,.94,wet+.32*bead)*sqrt(planet_weather.x);
	float gasket = smoothstep(.47,.493,abs(UV.x-.5));
	vec3 tint = pow(COLOR.rgb,vec3(2.2));
	ALBEDO = tint*(.6+.24*ribs+.54*bead)*(1.-.8*gasket);
	ROUGHNESS = clamp(.38-.11*planet_weather.y-.15*w-.21*bead,.07,.49);
	METALLIC = .28;
	EMISSION = tint*(.093+.36*rim+.13*w+.08*ribs);
	ALPHA = clamp(.24+.34*rim+.16*ribs+.15*w+.35*gasket+.35*bead,.14,.92)*smoothstep(.0,.28,UV.y);
}
