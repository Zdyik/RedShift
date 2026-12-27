// Tracers, beams and lightning: one ribbon each, turned to the eye, shaped here.
// Instance: origin = start, basis x = the whole path, basis y = (half width, sway, travel seconds), custom = birth, life, kind, seed.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/arsenal_fx.gdshaderinc"
uniform float optic = 0.;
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
		// Limit the turns to what 40 segments can describe. Pin both ends.
		float a = u * min(L * 5.2, 44.) + info.w * 6.2832 - age * 9.;
		float pin = smoothstep(0., .11, u) * smoothstep(0., .11, 1. - u);
		p += (e1 * cos(a) + e2 * sin(a)) * q.y * (.55 + t * .9) * pin;
	} else if (kind == 3) {                     // smoke veil drifts apart
		p += (e1 * (vnoise2(vec2(m * .7, info.w * 30. + age)) - .5) + e2 * (vnoise2(vec2(m * .7 + 50., info.w * 30. + age)) - .5)) * q.y * t * 1.6;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float far = distance(p, eye);
	vec3 side = cross(dir, normalize(p - eye));
	side = length(side) > .001 ? normalize(side) : e1;
	float w = q.x * (kind == 3 ? 1. + t * 2.6 : 1.);
	// A round starts a hand's breadth from the eye in first person, so no ribbon may fill more than a sliver of the view.
	float cap = kind == 4 ? .026 : (kind == 7 ? .018 : .012);
	if (kind == 8 || kind == 6) cap = .005;
	w = min(w, far * cap);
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
	if (kind == 0 || kind == 8) {              // hot slug or a molten pellet
		// Exposure is measured in seconds at each point, not as a fraction
		// of the path. Even a 12 ms flight leaves a visible wake at 30 Hz.
		float elapsed = age - u * span.y;
		float lit = smoothstep(-.014, -.002, elapsed);
		float tail = 1. - smoothstep(.0, kind == 8 ? .037 : .049, elapsed);
		float centre = max(0., 1. - abs(elapsed) * 78.);
		float profile = max(0., 1. - v / (.45 + .55 * tail));
		k = profile * lit * (.52 + .82 * centre) * tail;
		g = (kind == 8 ? mix(.12, .62, smoothstep(.0, .85, m)) : 1.) * (1. - smoothstep(.6, 1., t));
		if (kind == 8) a *= g;
	} else if (kind == 1) {                     // ion: line, then beads running along it
		float lit = step(u, head) * (1. - t) * (1. - t);
		float bead = pow(.5 + .5 * sin(m * 5.5 - age * 60.), 6.);
		k = (1. - v) * lit * (.70 + .7 * bead);
		float dist = (u - head) * span.x * .8;
		k = max(k, (1. - v) * exp(-dist * dist) * 1.5);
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
	} else if (kind == 4 || kind == 7) {        // a white filament inside a coloured sheath
		float fade = kind == 4 ? pow(1. - t, 1.65) : 1.;
		float radial = v / (kind == 4 ? mix(1., .28, t) : 1.);
		float pulse = kind == 7 ? pow(.5 + .5 * cos(m * 5. - now * 29.), 5.) : 0.;
		float core = 1. - smoothstep(.04, .26 + .11 * pulse, radial);
		float shell = 1. - smoothstep(.12, 1., radial);
		vec3 light = soft(body, 1.65) * (.58 + .36 * pulse) * shell;
		light += vec3(1.25) * core;
		ALBEDO = light * fade;
		ALPHA = shell * fade * .46;
		k = -1.;
	} else if (kind == 5) {                     // lightning
		k = clamp(1. - v, 0., 1.) * 1.35 * (1. - t * t) * (span.y <= .0011 ? 1. : step(u, head + .05));
		g = 1.2;
	} else if (kind == 6) {
		k = clamp(1. - v, 0., 1.) * (1. - t) * .62 * (span.y <= .0011 ? 1. : step(u, head));
		g = .72;
	}
	if (k >= 0.) {
		float on = smoothstep(.02, .12, k);
		ALBEDO = soft(hot(tone, deep * max(tone.r, max(tone.g, tone.b)) * .5, k), 2.3) * on * g;
		ALPHA = on * a;
	}
	if (optic > .0) {
		float radius = length((SCREEN_UV - .5) * VIEWPORT_SIZE) / VIEWPORT_SIZE.y;
		float lens = smoothstep(.012, .065, radius);
		float transmission = 1. - optic * (1. - lens) * mix(.96, .70, smoothstep(.2, 3., -VERTEX.z));
		ALBEDO *= transmission;
		ALPHA *= transmission;
	}
}
