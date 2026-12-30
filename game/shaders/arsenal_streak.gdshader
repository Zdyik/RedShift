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
	// Fork roots sample the exact same noise field as their parent.
	float fork_id = floor(info.w);
	float path = u;
	if (kind == 9) {
		float root = .065 + fork_id * .185 + .093 * fract(info.w);
		path = root + u * min(.24, 1.25 / L);
	}
	vec3 p = o + d * path;
	float t = clamp(age / info.y, 0., 1.), m = path * L;
	if (kind == 5 || kind == 9) {
		float f = age * 12. + fract(info.w) * 51.;
		float pin = min(1., min(path, 1. - path) * L * 1.6) * min(1., distance(p, INV_VIEW_MATRIX[3].xyz) * .35);
		vec2 bend = vec2(vnoise2(vec2(m * 1.3, f)), vnoise2(vec2(m * 1.3 + 40., f + 9.))) - .5;
		vec2 detail = vec2(vnoise2(vec2(m * 4.6, f * 2. + 3.)), vnoise2(vec2(m * 4.6 + 40., f * 2. + 5.))) - .5;
		vec2 drift = (bend * 1.4 + detail * .64) * pin;
		if (kind == 9) {
			float angle = info.w * 2.4 + detail.y * .84;
			drift += vec2(cos(angle), sin(angle)) * u * min(2.7, L * .55) * (1. + detail.x);
		}
		p += (e1 * drift.x + e2 * drift.y) * q.y;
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
	vec3 tone = body;
	if (kind == 0 || kind == 8) {               // Integrate a short stretch behind the round, even on short shots.
		float delay = age - u * span.y;
		float life = kind == 8 ? .026 : .038;
		float wake = (1. - smoothstep(.0, life, delay)) * (1. - smoothstep(.0, .003, -delay));
		float pin = exp(-abs(delay) * 220.);
		float cone = kind == 8 ? mix(.20, 1., pin) : .72;
		float filament = exp(-v * 4.8 / cone) * wake;
		ALBEDO = tone * (filament * .82 + (1. - v) * wake * .12) + vec3(1.65 * pin * filament);
		ALPHA = filament * .28;
	} else if (kind == 1) {                     // ion: line, then beads running along it
		float lit = step(u, head) * (1. - t) * (1. - t);
		float bead = pow(.5 + .5 * sin(m * 5.5 - age * 60.), 6.);
		float tip = (u - head) * span.x * .8;
		float pin = exp(-v*4.3) * max(lit*(.73+.72*bead), exp(-tip*tip));
		float haze = (1.-v)*(1.-v)*lit;
		ALBEDO = tone * (pin + haze*.26) + vec3(1.31*pin);
		ALPHA = pin*.33;
	} else if (kind == 2) {                     // dashes that drop out
		float c = floor(m * 2.6);
		float on = step(hash11(c + info.w * 91. + floor(t * 5.)), .86 - t * .95) * step(fract(m * 2.6), .74);
		float pixel = on * step(u, head) * (1. - t);
		float pin = cut(v, .21) * pixel;
		tone = mix(body, deep * 1.3, step(.55, hash11(c * 1.7 + info.w)));
		ALBEDO = tone * (.16 * pixel * (1. - v) + .59 * pin) + vec3(pin * .57);
		ALPHA = pin * .46;
	} else if (kind == 3) {                     // veil: dark body, lit edge
		float n = vnoise2(vec2(m * 1.7 - age * .8, at.y * 1.3 + info.w * 20.)) * .6 + vnoise2(vec2(m * 5.1, at.y * 3. + info.w * 9.)) * .4;
		float body_ = smoothstep(.05, .5, (1. - v) + n * .55 - .35 - t * .75) * step(u, head);
		float edge = smoothstep(.0, .22, body_) * (1. - smoothstep(.22, .75, body_));
		ALBEDO = (deep * .18 * body_ + tone * edge * 1.15) * (1. - t * t);
		ALPHA = clamp(body_ * .88 * (1. - t), 0., 1.);
	} else if (kind == 4 || kind == 7) {        // A rail discharge collapses, Helion keeps feeding its column.
		float fade = kind == 4 ? pow(1. - t, 1.55) : 1. - smoothstep(.5, 1., t);
		float wave = vnoise2(vec2(m * 3.1 - now * 32., at.y * 2.5 + now * 4.));
		float ripple = sin(m * 6.7 - now * 56.);
		float width = kind == 4 ? mix(1., .24, t) : .87 + wave * .16;
		float cell = abs(at.y + .065 * ripple) / width;
		float pin = cut(cell, .094) * .86;
		float corona = exp(-cell * 3.2) * (.58 + wave * .43);
		float strand = exp(-abs(cell - (.49 + .16 * ripple)) * 22.) * wave;
		ALBEDO = (tone * (corona + strand * .55) + vec3(1.65 * pin)) * fade;
		ALPHA = corona * .46 * fade;
	} else if (kind == 5 || kind == 9) {
		float pulse = 1. - smoothstep(.13, 1., t);
		float taper = kind == 9 ? (1. - u) * .82 : 1.;
		float filament = exp(-v * 4.2) * taper;
		float stem = kind == 9 ? .23 : 1.;
		ALBEDO = (tone * (.16 * (1. - v) * taper + filament) + vec3(2.4 * stem * filament)) * pulse;
		ALPHA = pulse * filament * .40;
	} else {                                    // helix winding around the hot core
		float wire = (1. - v) * (1. - t) * step(u, head);
		ALBEDO = tone * wire * .73;
		ALPHA = wire * .3;
	}
	if (optic > .0) {
		float radius = length((SCREEN_UV - .5) * VIEWPORT_SIZE) / VIEWPORT_SIZE.y;
		float lens = smoothstep(.012, .065, radius);
		float transmission = 1. - optic * (1. - lens) * mix(.96, .70, smoothstep(.2, 3., -VERTEX.z));
		ALBEDO *= transmission;
		ALPHA *= transmission;
	}
}
