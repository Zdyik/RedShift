// Cloud layer: a separate shell slightly above the surface, lit and self-shadowed, with
// silver-lined edges toward the sun and a soft fade on the night side. Parallaxes against the ground.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 sun_dir = vec3(1.0, 0.2, 0.0);
uniform float cloud_amt = 0.6;
uniform float seed = 0.0;
uniform vec3 col : source_color = vec3(0.96, 0.96, 0.98);
varying vec3 LP; varying vec3 WN;
void vertex() { LP = normalize(VERTEX); WN = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
float dens(vec3 p) { vec3 q = p * 7.0 + vec3(TIME * 0.002, 0.0, 0.0); float w = fbm3(q * 0.35, 3); return smoothstep(0.55, 0.72, fbm3(q + fbm3(q * 2.3, 4) * 0.8, 7) * (0.75 + 0.5 * w)); }
void fragment() {
	vec3 p = LP + seed;
	vec3 sd = normalize(sun_dir);
	float d = dens(p) * cloud_amt;
	float fine = fbm3(p * 60.0, 3);
	d *= 0.6 + 0.6 * fine;
	float ds = dens(p + sd * 0.01) * cloud_amt;
	float ndl = dot(normalize(WN), sd);
	float light = smoothstep(-0.1, 0.25, ndl) * (1.0 - ds * 0.45) + 0.03;
	float edge = (1.0 - d) * smoothstep(0.0, 0.3, d) * 0.6 * smoothstep(0.0, 0.3, ndl);
	vec3 c = col * light + vec3(1.0, 0.8, 0.6) * edge * 0.25 + vec3(1.0, 0.5, 0.25) * smoothstep(0.08, 0.0, abs(ndl)) * 0.12;
	ALBEDO = c;
	ALPHA = clamp(d, 0.0, 0.95) * smoothstep(-0.3, 0.05, ndl);
}
