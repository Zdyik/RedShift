// Powder smoke and surface dust. Lit by the room, eaten away by noise as it ages.
// Instance: origin, basis x = drift, basis y = (start size, end size, density), custom = birth, life, kind, seed, colour = tint and glow.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled, diffuse_lambert_wrap, skip_vertex_transform, vertex_lighting;
#include "res://shaders/arsenal_fx.gdshaderinc"
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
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
	// Dissolve billboards into the floor and nearby cover at intersections.
	float z = texture(scene_depth, SCREEN_UV).r;
	vec4 wall = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., z, 1.);
	float separation = VERTEX.z - wall.z / max(wall.w, .00001);
	float contact = smoothstep(.002, .24, separation);
	float r = length(at);
	vec2 domain = at * 2.15 + info.w * 31.;
	float curl = vnoise2(domain - vec2(.35, 1.62)*t);
	float cloud = vnoise2(domain * 2.33 + vec2(curl * 2., -t - curl));
	float grit = vnoise2(domain * 5.1 + cloud * 2.5 - vec2(t * 1.5, 0.));
	float n = curl*.47 + cloud*.34 + grit*.19;
	float density = texture(plume, UV + vec2(curl-.5, .5-curl)*(.06+t*.14)).a;
	float body = smoothstep(.0, .51, mix(1. - r, density, .34) + (n - .53) * 1.64 - t * .42);
	ALBEDO = tint.rgb * (.46 + .79*n);
	EMISSION = tint.rgb * tint.a * (1. - t) * (1. - t) * 3.;
	ALPHA = clamp(body * dense * contact * (1. - t) * (1. - smoothstep(.78, 1., r)) * smoothstep(.05, .5, -VERTEX.z), 0., 1.);
}
