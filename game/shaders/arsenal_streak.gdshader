// Tracers, beams and lightning: one ribbon each, turned to the eye, shaped here.
// Instance: origin = start, basis x = the whole path, basis y = (half width, sway, travel seconds), custom = birth, life, kind, seed.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/arsenal_fx.gdshaderinc"
#include "res://shaders/beam_profile.gdshaderinc"
uniform float optic = 0.;
varying flat vec4 info;
varying flat vec3 body;
varying flat vec3 deep;
varying flat vec4 span;       // length, travel, sway, half width
varying float age;
varying vec2 at;
varying vec3 air_point;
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
		// Only a faint curl of ionised air around the collimated beam.
		float a = u * min(L * 3.6, 33.) + info.w * 6.2832 - age * 9.;
		float pin = smoothstep(0., .11, u) * smoothstep(0., .11, 1. - u);
		p += (e1 * cos(a) + e2 * sin(a)) * q.y * (.55 + t * .9) * pin;
	} else if (kind == 3) {                     // smoke veil drifts apart
		p += (e1 * (vnoise2(vec2(m * .7, info.w * 30. + age)) - .5) + e2 * (vnoise2(vec2(m * .7 + 50., info.w * 30. + age)) - .5)) * q.y * t * 1.6;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float far = distance(p, eye);
	vec3 side = cross(dir, (p - eye)/max(far,.0001));
	side = length(side) > .001 ? normalize(side) : e1;
	float w = q.x * (kind == 3 ? 1. + t * 2.6 : 1.);
	// A round starts a hand's breadth from the eye in first person, so no ribbon may fill more than a sliver of the view.
	float cap = kind == 4 ? .026 : (kind == 7 ? .018 : .012);
	if (kind == 8 || kind == 6) cap = .005;
	w = min(w, far * cap);
	float pixel = 2.*far/(VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]);
	w = max(w * smoothstep(0., .02 + .5 / L, u + .15), pixel*.84);
	if (kind == 4 || kind == 7 || kind == 5 || kind == 9) w *= 1.96;
	if (age < 0. || age >= info.y) w = 0.;
	air_point=p;
	p += side * v * w;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.)).xyz;
	NORMAL = vec3(0., 0., 1.);
}
void fragment() {
	float u = at.x, v = abs(at.y), t = clamp(age / info.y, 0., 1.), m = u * span.x;
	int kind = int(info.z + .5);
	float head = age / max(span.y, .001);       // where the round has got to
	float footprint = max(.001,fwidth(at.y));
	float axial_px = max(.00001,fwidth(m));
	float tip = min(m,span.x-m);
	float stop = smoothstep(-.5*axial_px,min(.034,span.x*.18)+.45*axial_px,tip);
	float fine = 1.-smoothstep(.034,.31,axial_px);
	vec3 tone = body;
	if (kind == 0 || kind == 8) {               // Integrate a short stretch behind the round, even on short shots.
		float delay = age - u * span.y;
		float life = kind == 8 ? .026 : .038;
		float wake = (1. - smoothstep(.0, life, delay)) * (1. - smoothstep(.0, .003, -delay));
		float pin = exp(-abs(delay) * 220.);
		float cone = kind == 8 ? mix(.20, 1., pin) : .72;
		float gain = kind == 8 ? mix(.12, .62, smoothstep(.0, .85, m)) : 1.;
		wake *= gain * stop * (1. - smoothstep(.60, 1., t));
		float filament = beam_lobe(v, .235 * cone, footprint) * wake;
		ALBEDO = tone * (filament * .82 + (1. - v) * wake * .12) + vec3(1.65 * pin * filament);
		ALPHA = filament * .28;
	} else if (kind == 1) {                     // ion: line, then beads running along it
		float lit = (1.-smoothstep(-.033,.033,(u-head)*span.x)) * (1. - t) * (1. - t);
		float bead = pow(.5 + .5 * sin(m * 5.5 - age * 60.), 6.);
		float dist = (u - head) * span.x * .8;
		float pin = beam_lobe(v, .25, footprint) * max(lit * (.81 + fine * .61 * (bead - .16)), exp(-dist * dist)) * stop;
		float haze = (1.-v)*(1.-v)*lit;
		ALBEDO = tone * (pin + haze*.26) + vec3(1.31*pin);
		ALPHA = pin*.33;
	} else if (kind == 2) {                     // dashes that drop out
		float c = floor(m * 2.6);
		float on = step(hash11(c + info.w * 91. + floor(t * 5.)), .86 - t * .95) * step(fract(m * 2.6), .74);
		float pixel = on * step(u, head) * (1. - t) * stop;
		float pin = beam_lobe(v, .24, footprint) * pixel;
		tone = mix(body, deep * 1.3, step(.55, hash11(c * 1.7 + info.w)));
		ALBEDO = tone * (.16 * pixel * (1. - v) + .59 * pin) + vec3(pin * .57);
		ALPHA = pin * .46;
	} else if (kind == 3) {                     // veil: dark body, lit edge
		float n = vnoise2(vec2(m * 1.7 - age * .8, at.y * 1.3 + info.w * 20.)) * .6 + vnoise2(vec2(m * 5.1, at.y * 3. + info.w * 9.)) * .4;
		float body_ = smoothstep(.05, .5, (1. - v) + n * .55 - .35 - t * .75) * step(u, head);
		float edge = smoothstep(.0, .22, body_) * (1. - smoothstep(.22, .75, body_));
		ALBEDO = (deep * .18 * body_ + tone * edge * 1.15) * (1. - t * t);
		ALPHA = clamp(body_ * .88 * (1. - t), 0., 1.);
	} else if (kind == 4 || kind == 7) {        // a white filament inside a coloured sheath
		float fade = kind == 4 ? pow(1. - t, 1.65) : 1.;
		// Haze in world space: turning the gun sweeps through it without
		// dragging the pattern. No high frequency travelling sine bands.
		vec2 air=air_point.xz+air_point.y*vec2(.72,-.94)+vec2(.084,-.062)*now;
		float fog=vnoise2(air*1.46);
		float dust=vnoise2(air*8.8);
		float haze=.45+fog*fog*1.27+fine*.38*(dust-.5);
		float end_spill=exp2(-tip*9.3);
		float waist=kind==4 ? mix(.95,.34,t) : .58+.24*end_spill;
		float transmission=.4+.56*haze+.37*end_spill;
		ALBEDO = beam_scatter(soft(body,2.8),v,footprint,stop*fade*transmission,haze,waist);
		// Add radiance, never erase the object seen through the sheath.
		ALPHA = .0;
	} else if (kind == 5 || kind == 9) {       // lightning and its tapering forks
		float arc = .55 + fine * .81 * vnoise2(vec2(m * 9.1,info.w + floor(age * 26.)));
		float pulse = 1. - smoothstep(.13, 1., t);
		float taper = kind == 9 ? (1. - u) * .82 : stop;
		float waist = kind == 9 ? .49 : .65;
		ALBEDO = beam_scatter(soft(body, 3.1), v, footprint, arc * pulse * taper, arc, waist);
		ALPHA = 0.;
	} else {                                    // helix
		float curl=smoothstep(.34,.85,vnoise2(vec2(m*2.32,now*.54)));
		ALBEDO=body*beam_lobe(v,.37,footprint)*(.019+.23*curl)*fine*stop*(1.-t)*(span.y<=.0011?1.:step(u,head));
		ALPHA=0.;
	}
	if (optic > .0) {
		float radius = length((SCREEN_UV - .5) * VIEWPORT_SIZE) / VIEWPORT_SIZE.y;
		float lens = smoothstep(.012, .065, radius);
		float transmission = 1. - optic * (1. - lens) * mix(.96, .70, smoothstep(.2, 3., -VERTEX.z));
		ALBEDO *= transmission;
		ALPHA *= transmission;
	}
}
