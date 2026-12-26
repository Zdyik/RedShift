// Tracers, beams and lightning: one ribbon each, turned to the eye, shaped here.
// Instance: origin = start, basis x = the whole path, basis y = (half width, sway, travel seconds), custom = birth, life, kind, seed.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/arsenal_fx.gdshaderinc"
varying flat vec4 info;
varying flat vec3 body;
varying flat vec3 deep;
varying flat vec4 span;       // length, travel, sway, half width
varying float age;
varying vec2 at;
vec3 unhue(float h) { vec3 k = abs(fract(vec3(h) + vec3(0., .6667, .3333)) * 6. - 3.) - 1.; return clamp(k, 0., 1.); }
void vertex() {
	info = INSTANCE_CUSTOM;
	age = now - info.x;
	body = COLOR.rgb;
	deep = unhue(fract(COLOR.a)) * floor(COLOR.a) * .1;
	vec3 o = MODEL_MATRIX[3].xyz, d = MODEL_MATRIX[0].xyz, q = MODEL_MATRIX[1].xyz;
	float L = max(length(d), .001);
	vec3 dir = d / L;
	span = vec4(L, q.z, q.y, q.x);
	float u = VERTEX.x, v = VERTEX.y;
	at = vec2(u, v);
	int kind = int(info.z + .5);
	vec3 e1 = normalize(cross(dir, abs(dir.y) < .9 ? vec3(0., 1., 0.) : vec3(1., 0., 0.)));
	vec3 e2 = cross(dir, e1);
	vec3 p = o + d * u;
	float t = clamp(age / info.y, 0., 1.), m = u * L;
	if (kind == 5) {                            // lightning redraws itself fifteen times a second
		float f = floor(age * 26.) * 7.31 + info.w * 40.;
		float pin = min(1., min(u, 1. - u) * L * 1.6) * min(1., distance(p, INV_VIEW_MATRIX[3].xyz) * .35);
		p += (e1 * (vnoise2(vec2(m * 1.1, f)) - .5) + e2 * (vnoise2(vec2(m * 1.1 + 40., f + 9.)) - .5)) * 1.5 * q.y * pin;
		p += (e1 * (vnoise2(vec2(m * 4.6, f + 3.)) - .5) + e2 * (vnoise2(vec2(m * 4.6 + 40., f + 5.)) - .5)) * .55 * q.y * pin;
	} else if (kind == 6) {                     // helix
		float a = m * 5.2 + info.w * 6.2832 - age * 9.;
		p += (e1 * cos(a) + e2 * sin(a)) * q.y * (.35 + t * 1.1) * smoothstep(0., .12, u);
	} else if (kind == 3) {                     // smoke veil drifts apart
		p += (e1 * (vnoise2(vec2(m * .7, info.w * 30. + age)) - .5) + e2 * (vnoise2(vec2(m * .7 + 50., info.w * 30. + age)) - .5)) * q.y * t * 1.6;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float far = distance(p, eye);
	vec3 side = cross(dir, normalize(p - eye));
	side = length(side) > .001 ? normalize(side) : e1;
	float w = q.x * (kind == 3 ? 1. + t * 2.6 : 1.);
	// A round starts a hand's breadth from the eye in first person, so no ribbon may fill more than a sliver of the view.
	w = min(w, far * (kind == 4 ? .050 : (kind == 7 ? .030 : .020)));
	w = max(w * smoothstep(0., .02 + .5 / L, u + .15), far * .0011);
	if (age < 0. || age >= info.y) w = 0.;
	p += side * v * w;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.)).xyz;
	NORMAL = vec3(0., 0., 1.);
}
void fragment() {
	float u = at.x, v = abs(at.y), t = clamp(age / info.y, 0., 1.), m = u * span.x;
	int kind = int(info.z + .5);
	float head = age / max(span.y, .001);       // where the round has got to
	float k = 0., a = .25, g = 1.;
	vec3 tone = body;
	if (kind == 0) {                            // a slug and its wake
		float tail = clamp((u - (head - .42)) / .42, 0., 1.) * step(u, head);
		k = (1. - v) * pow(tail, 1.6) * 1.25;
		k = max(k, (1. - v) * exp(-pow((u - head) * span.x * 1.1, 2.)) * 1.5);
	} else if (kind == 1) {                     // ion: line, then beads running along it
		float lit = step(u, head) * (1. - t) * (1. - t);
		float bead = pow(.5 + .5 * sin(m * 5.5 - age * 60.), 6.);
		k = (1. - v) * lit * (.70 + .7 * bead);
		k = max(k, (1. - v) * exp(-pow((u - head) * span.x * .8, 2.)) * 1.5);
	} else if (kind == 2) {                     // dashes that drop out
		float c = floor(m * 2.6);
		float on = step(hash11(c + info.w * 91. + floor(t * 5.)), .86 - t * .95) * step(fract(m * 2.6), .74);
		k = step(v, .80) * on * step(u, head) * (.78 - .2 * v);
		tone = mix(body, deep * 1.3, step(.55, hash11(c * 1.7 + info.w)));
	} else if (kind == 3) {                     // veil: dark body, lit edge
		float n = vnoise2(vec2(m * 1.7 - age * .8, at.y * 1.3 + info.w * 20.)) * .6 + vnoise2(vec2(m * 5.1, at.y * 3. + info.w * 9.)) * .4;
		float body_ = smoothstep(.05, .5, (1. - v) + n * .55 - .35 - t * .75) * step(u, head);
		float edge = smoothstep(.0, .22, body_) * (1. - smoothstep(.22, .75, body_));
		ALBEDO = (deep * .18 * body_ + tone * edge * 1.15) * (1. - t * t);
		ALPHA = clamp(body_ * .88 * (1. - t), 0., 1.);
		k = -1.;
	} else if (kind == 4 || kind == 7) {        // rail and beam: full width, white heart
		float fade = kind == 4 ? pow(1. - t, 1.7) : 1.;
		float thin = kind == 4 ? mix(1., .30, t) : 1.;
		float flick = kind == 7 ? .82 + .18 * sin(m * 7. - age * 90.) * vnoise2(vec2(m * 2., now * 30.)) + .06 * sin(now * 90.) : 1.;
		k = clamp(1. - v / thin, 0., 1.) * 1.5 * fade * flick;
		g = 1.25;
	} else if (kind == 5) {                     // lightning
		k = clamp(1. - v, 0., 1.) * 1.35 * (1. - t * t) * step(u, head + .05);
		g = 1.2;
	} else if (kind == 6) {
		k = clamp(1. - v, 0., 1.) * (1. - t) * .62 * step(u, head);
	} else {                                    // 8: molten pellet, fat at the front
		float tail = clamp((u - (head - .24)) / .24, 0., 1.) * step(u, head);
		k = clamp(1. - v / (tail + .02), 0., 1.) * (.35 + tail) * step(.01, tail);
	}
	if (k >= 0.) {
		float on = smoothstep(.02, .12, k);
		ALBEDO = soft(hot(tone, deep * max(tone.r, max(tone.g, tone.b)) * .5, k), 2.3) * on * g;
		ALPHA = on * a;
	}
}
