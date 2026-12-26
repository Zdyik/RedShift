// Powder smoke and surface dust. Lit by the room, eaten away by noise as it ages.
// Instance: origin, basis x = drift, basis y = (start size, end size, density), custom = birth, life, kind, seed, colour = tint and glow.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled, diffuse_lambert_wrap, skip_vertex_transform, vertex_lighting;
#include "res://shaders/arsenal_fx.gdshaderinc"
varying flat vec4 info;
varying flat vec4 tint;
varying flat float dense;
varying float t;
varying vec2 at;
void vertex() {
	info = INSTANCE_CUSTOM;
	tint = COLOR;
	float age = now - info.x;
	t = age / info.y;
	vec3 drift = MODEL_MATRIX[0].xyz, q = MODEL_MATRIX[1].xyz;
	dense = q.z;
	vec3 p = MODEL_MATRIX[3].xyz + drift * (1. - exp(-3.2 * age)) / 3.2;
	float size = mix(q.x, q.y, 1. - pow(1. - clamp(t, 0., 1.), 2.5));
	if (t < 0. || t >= 1.) size = 0.;
	at = VERTEX.xy;
	float a = info.w * 6.28 + age * (info.w - .5) * 1.4;
	vec3 vp = (VIEW_MATRIX * vec4(p, 1.)).xyz;
	vp.xy += vec2(at.x * cos(a) - at.y * sin(a), at.x * sin(a) + at.y * cos(a)) * size;
	VERTEX = vp;
	NORMAL = normalize(vec3(at.x * .5, at.y * .5 + .4, .75));
}
void fragment() {
	float r = length(at);
	float n = vnoise2(at * 1.9 + info.w * 37. + vec2(0., t)) * .6 + vnoise2(at * 4.7 + info.w * 11. - vec2(t * 1.5, 0.)) * .4;
	float body = smoothstep(.0, .55, (1. - r) * 1.15 + (n - .5) * .95 - t * .55);
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * tint.a * (1. - t) * (1. - t) * 3.;
	ALPHA = clamp(body * dense * (1. - t) * smoothstep(1., .82, r) * smoothstep(.05, .5, -VERTEX.z), 0., 1.);
}
