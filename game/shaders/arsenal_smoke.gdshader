// Powder smoke and surface dust. Lit by the room, eaten away by noise as it ages.
// Instance: origin, basis x = drift, basis y = (start size, end size, density), custom = birth, life, kind, seed, colour = tint and glow.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled, diffuse_lambert_wrap, skip_vertex_transform, vertex_lighting;
#include "res://shaders/arsenal_fx.gdshaderinc"
uniform sampler2D plume : filter_linear_mipmap, repeat_disable;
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
	float n = vnoise2(at * 3.4 + info.w * 37. + vec2(0., t));
	vec2 uv = UV + vec2(n - .5, .5 - n) * (.06 + t * .14);
	float cloud = texture(plume, uv).a;
	float body = smoothstep(.01, .73, cloud * 1.08 + (n - .5) * .24 - t * .28);
	ALBEDO = tint.rgb * (.64 + .58 * cloud);
	EMISSION = tint.rgb * tint.a * (1. - t) * (1. - t) * 3.;
	ALPHA = clamp(body * dense * (1. - t) * smoothstep(1., .82, r) * smoothstep(.05, .5, -VERTEX.z), 0., 1.);
}
