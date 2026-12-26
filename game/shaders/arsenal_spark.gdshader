// Sparks, embers, pixels and splinters on ballistic paths.
// Instance: origin, basis x = velocity, basis y = (size, gravity, drag), basis z = up, custom = birth, life, kind, seed.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/arsenal_fx.gdshaderinc"
varying flat vec4 info;
varying flat vec3 body;
varying flat vec3 deep;
varying float t;
varying vec2 at;
vec3 unhue(float h) { vec3 k = abs(fract(vec3(h) + vec3(0., .6667, .3333)) * 6. - 3.) - 1.; return clamp(k, 0., 1.); }
void vertex() {
	info = INSTANCE_CUSTOM;
	float age = now - info.x;
	t = age / info.y;
	body = COLOR.rgb;
	deep = unhue(fract(COLOR.a)) * floor(COLOR.a) * .1;
	vec3 vel = MODEL_MATRIX[0].xyz, q = MODEL_MATRIX[1].xyz, up = MODEL_MATRIX[2].xyz;
	float k = max(q.z, .01), e = exp(-k * age);
	vec3 p = MODEL_MATRIX[3].xyz + vel * (1. - e) / k - up * q.y * age * age * .5;
	vec3 vn = vel * e - up * q.y * age;
	int kind = int(info.z + .5);
	if (kind == 3) p += vec3(sin(age * 7. + info.w * 40.), cos(age * 5.3 + info.w * 23.), sin(age * 6.1 + info.w * 11.)) * .035 * age;
	at = VERTEX.xy;
	float size = q.x * (1. - t * .55);
	if (t < 0. || t >= 1.) size = 0.;
	vec3 vp = (VIEW_MATRIX * vec4(p, 1.)).xyz;
	size = max(size, -vp.z * .0009 * step(.0001, size));
	if (kind == 0 || kind == 2) {
		vec3 d = (VIEW_MATRIX * vec4(vn, 0.)).xyz;
		float s = length(d);
		vec3 n = d / max(s, .001);
		vec3 side = normalize(cross(n, normalize(vp)) + vec3(0., .0001, 0.));
		float L = size * (kind == 0 ? 1.5 + s * .55 : 2.6);
		vp += n * at.x * L + side * at.y * size;
	} else {
		float a = kind == 1 ? 0. : info.w * 6. + age * 5.;
		vp.xy += vec2(at.x * cos(a) - at.y * sin(a), at.x * sin(a) + at.y * cos(a)) * size;
	}
	VERTEX = vp;
	NORMAL = vec3(0., 0., 1.);
}
void fragment() {
	int kind = int(info.z + .5);
	float k;
	vec3 tone = body;
	if (kind == 0) k = clamp((1. - abs(at.y)) * smoothstep(-1., .7, at.x), 0., 1.) * (1.2 - t);
	else if (kind == 1) { k = step(max(abs(at.x), abs(at.y)), .92) * (t < .75 || fract(t * 24.) > .5 ? .5 : 0.); tone = mix(body, deep * 1.3, step(.5, fract(info.w * 17.))); }
	else if (kind == 2) k = clamp(1. - abs(at.x) - abs(at.y), 0., 1.) * 1.6 * (1. - t * t);
	else k = clamp(1. - length(at), 0., 1.) * (1.1 - t) * (.6 + .4 * sin(t * 40. + info.w * 50.));
	float on = smoothstep(.02, .20, k);
	vec3 cool = mix(tone, deep * max(tone.r, max(tone.g, tone.b)), smoothstep(.35, 1., t));
	ALBEDO = soft(hot(cool, deep * .5, k * (1.1 - t * .5)), 3.) * on;
	ALPHA = on * .2;
}
