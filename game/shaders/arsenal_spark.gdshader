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

// Project the velocity into the image plane. A particle moving straight at the
// camera still needs a visible head, even when the projected tail is very short.
void vertex() {
	info = INSTANCE_CUSTOM;
	float age = now - info.x;
	t = clamp(age / max(.001, info.y), 0., 1.);
	age = info.y * t;
	body = COLOR.rgb;
	deep = unhue(fract(COLOR.a)) * floor(COLOR.a) * .1;
	vec3 vel = MODEL_MATRIX[0].xyz, q = MODEL_MATRIX[1].xyz, up = MODEL_MATRIX[2].xyz;
	int kind = int(info.z + .5);
	float seed = info.w * 41.;
	float drag = max(q.z, .01);
	float e = exp(-drag * age);
	vec3 offset = vel * (1. - e) / drag - up * q.y * age * age * .5;
	vec3 vn = vel * e - up * q.y * age;
	if (kind == 6) { // Ground sparks skip once across the contact plane.
		float h = max(dot(vel, up), 0.);
		float time = 2. * h / max(q.y, .1);
		float pass = max(age - time, 0.);
		float z = min(age, time);
		float y = h*z - .5*q.y*z*z + max(0., .33*h*pass - .5*q.y*pass*pass);
		offset += up * (y - dot(up, offset));
		vn += up * ((pass > 0. ? .33*h : h) - q.y * (pass > 0. ? pass : age) - dot(vn, up));
	}
	if (kind == 3 || kind == 5) {
		float drift = (kind == 5 ? .24 : .096) * age;
		offset += vec3(sin(age*9. + seed), cos(age*7. + seed*1.7), sin(age*6. + seed*3.)) * drift;
	}
	vec3 vp = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + offset, 1.)).xyz;
	vec3 d = mat3(VIEW_MATRIX) * vn;
	vec2 motion = d.xy + vp.xy * d.z / max(-vp.z, .01);
	float speed = length(motion);
	vec2 axis = speed > .004 ? motion / speed : vec2(cos(seed), sin(seed));
	float depth = max(-vp.z, 0.);
	// Keep fine sparks above the temporal filter's footprint but cap close-ups
	// and let distant particles eventually disappear.
	float radius = clamp(q.x, min(depth, 14.) * .0030, depth * .0072);
	radius *= (1. - .47*t) * (.78 + .42*fract(seed));
	float span = radius;
	if (kind == 0 || kind == 6) {
		span += min(radius * 10., speed * (.009 + info.w * .014)) * (1. - .57*t);
	} else if (kind == 4) {
		span += min(radius * 14., speed * .025) * (1. - .82*t);
	} else if (kind == 2) {
		span *= 1.75 + info.w * 2.2;
		float spin = sin(seed + age * 14.) * .67;
		axis = mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin))) * axis;
	} else if (kind == 3 || kind == 5) {
		span += min(radius * 1.5, speed * .007);
	} else {
		axis = vec2(1., 0.);
	}
	at = VERTEX.xy;
	if (now >= info.x && t < 1. && depth > .055) {
		vp.xy += axis * at.x * span + vec2(-axis.y,axis.x) * at.y * radius;
	}
	VERTEX = vp;
	NORMAL = vec3(0., 0., 1.);
}

void fragment() {
	int kind = int(info.z + .5);
	float seed = info.w;
	float fade = 1. - smoothstep(.35, 1., t);
	float heat = (1. - t) * (1. - t);
	vec3 colour = mix(body, deep * 2.2, smoothstep(.32, .92, t));
	vec3 light;
	float alpha;
	if (kind == 0 || kind == 6) {
		float u = at.x * .5 + .5;
		float v = abs(at.y);
		float ramp = smoothstep(.0, .84, u) * (1. - smoothstep(.84, 1., u));
		float pin = exp(-v * (9. - 5.4*u)) * ramp;
		float glow = ramp * (1. - v) * (1. - v);
		float tip = smoothstep(.5,.84,u);
		light = colour * (pin * (.82+.54*tip) + glow * .135) + vec3(1.84 * pin * heat * tip);
		alpha = .48 * glow;
	} else if (kind == 1) {
		float pixel = 1. - smoothstep(.49, .82, max(abs(at.x), abs(at.y)));
		light = mix(body, deep * 2., step(.5, fract(seed * 17.))) * pixel;
		alpha = .46 * pixel;
	} else if (kind == 2) { // A turning flake has a lit bevel and a darker back.
		float w = max(.0, 1. - abs(at.x)) * (.38 + .39 * seed);
		float flake = 1. - smoothstep(w * .4, w + .16, abs(at.y + at.x * .13));
		float glint = smoothstep(-.46, .83, sin(t * 12. + seed * 29.));
		light = flake * (colour * (.48 + .64 * glint) + vec3(1.4 * glint * step(.0,at.y)));
		alpha = flake * .75;
	} else if (kind == 4) { // Short, tapered flashes peel off along the glaive's cutting plane.
		float x = at.x*.5+.5;
		float tip = smoothstep(.0,.79,x)*(1.-smoothstep(.79,1.,x));
		float ray = exp(-abs(at.y)*(8.-4.*x))*tip;
		float flare = exp(-dot(at-vec2(.58,0.),at-vec2(.58,0.))*19.);
		light = colour*(ray+.34*flare) + vec3(.87,.96,.76)*heat*flare;
		alpha = ray*.46;
	} else {
		float r = length(at);
		float flicker = .71 + .29 * sin(31. * t + seed * 40.);
		float hot = exp(-r * r * 6.) * flicker;
		float soot = 1. - smoothstep(.15, .78, r);
		light = colour * (hot * 1.26 + soot * .15) + vec3(hot * heat * .54);
		if (kind == 5) light *= .12 + .18 * heat;
		alpha = soot * .63;
	}
	ALBEDO = light * fade;
	ALPHA = alpha * fade;
}
