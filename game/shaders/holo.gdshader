// Holographic approach frame ("tunnel in the sky"): bright edges, faint scanned fill, flicker.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(0.4, 0.85, 1.0);
uniform float energy = 2.0;
uniform float edge = 0.035;
uniform float fill = 0.03;
uniform float phase = 0.0;
void fragment() {
	vec2 uv = UV;
	vec2 e = min(uv, 1.0 - uv);
	float aspect = 2.0;
	float d = min(e.x * aspect, e.y);
	float px=max(.0001,fwidth(d));
	float w2=.033*edge*edge+.083*px*px;
	float frame=exp(-.5*(d-edge*.41)*(d-edge*.41)/w2)*edge*.183*inversesqrt(w2);
	frame+=.19*exp(-d*1.4/max(edge,.001));
	// corner brackets brighter
	float corner = step(e.x, 0.12) * step(e.y, 0.2) * frame;
	float scan = 0.5 + 0.5 * sin((uv.y * 90.0) - TIME * 6.0 + phase);
	float flick = .91+.043*sin(TIME*6.7+phase*3.);
	float a = frame * (0.75 + corner * 1.2) + fill * scan;
	ALBEDO = col * energy * a * flick;
}
