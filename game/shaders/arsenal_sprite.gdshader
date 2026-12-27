// Flat, hard-edged flashes in the manner of a hand-drawn effect sheet.
// Instance: custom = birth, life, kind, seed. Colour alpha packs the deep colour as a hue. basis x and y give the half size.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/arsenal_fx.gdshaderinc"
uniform sampler2D jet : filter_linear_mipmap, repeat_disable;
uniform sampler2D branches : filter_linear_mipmap, repeat_disable;
uniform float optic = 0.;
varying flat vec4 info;
varying flat vec3 body;
varying flat vec3 deep;
varying float age;
vec3 unhue(float h) { vec3 k = abs(fract(vec3(h) + vec3(0., .6667, .3333)) * 6. - 3.) - 1.; return clamp(k, 0., 1.); }
void vertex() {
	info = INSTANCE_CUSTOM;
	age = (now - info.x) / max(abs(info.y), .001);
	body = COLOR.rgb;
	deep = unhue(fract(COLOR.a)) * floor(COLOR.a) * .1;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	if (age < 0. || age >= 1.) size = vec2(0.);
	vec3 p;
	if (info.y > 0.) {                         // faces the camera
		float a = info.w * 6.2832;
		if (info.z == 6. || info.z == 10. || info.z == 9. || info.z == 15.) a = info.z == 10. ? info.w : 0.;
		vec2 q = VERTEX.xy * size;
		q = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
		p = (VIEW_MATRIX * vec4(o, 1.)).xyz;
		p.xy += q;
		p += normalize(-p) * min(size.x * .25, length(p) * .3);
	} else p = (VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX.xy * step(.0001, size), 0., 1.)).xyz;
	VERTEX = p;
	NORMAL = vec3(0., 0., 1.);
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	p.y = -p.y;
	float r = length(p), th = atan(p.y, p.x), t = clamp(age, 0., 1.), s = info.w;
	int kind = int(info.z + .5);
	float k = 0.;                              // heat: 0 nothing, 1 white heart
	float dark = 0.;
	float gain = 1.;
	vec3 tone = body;
	vec3 shadow_tone = deep;
	if (kind == 0) {                           // star: uneven points that stretch, then thin out
		float n = 4. + floor(s * 4.);
		float w = fract(th / 6.2832 * n + s * 7.);
		float id = floor(th / 6.2832 * n + s * 7.);
		float len = mix(.50, 1., hash11(mod(id, n) + s * 31.)) * ease_out(min(1., t * 2.6 + .35));
		float tri = 1. - abs(w - .5) * 2.;
		float edge = mix(.16, len, pow(tri, 2.4 + t * 5.)) * (1. - t * t * .5);
		k = clamp((edge - r) / edge * 1.35, 0., 1.);
		k = max(k, spot(r, .30 * (1. - t)));
	} else if (kind == 1) {                    // ring
		float R = mix(.20, .97, ease_out(t)), w = .066 * pow(1. - t, 1.3) + .003;
		float gap = vnoise2(vec2(th * 2.2 + s * 40., t * 3.));
		float aa = max(fwidth(r), .001);
		k = (1. - smoothstep(.0, w + aa, abs(r - R))) * smoothstep(t * .92, t * .92 + .18, gap) * .64;
		gain = (.90 - .55 * t) * min(1., 2. * w / aa);
	} else if (kind == 2) {                    // soft bloom
		float g = exp(-r * r * 5.) * (1. - t) * (1. - t) * smoothstep(1., .75, r);
		ALBEDO = soft(tone, 1.1) * g; ALPHA = 0.;
		k = -1.;
	} else if (kind == 3) {                    // shards thrown outwards
		float n = 9.;
		float q = th / 6.2832 * n + s * 9.;
		float id = floor(q);
		float h = hash11(mod(id, n) * 3.1 + s * 53.);
		float R = mix(.12, .50 + .45 * h, ease_out(t));
		vec2 l = vec2(r - R, (fract(q) - .5) * r * 6.2832 / n);
		float sz = (.10 + .15 * h) * (1. - t);
		k = clamp(1. - (abs(l.x) / (sz * 1.9) + abs(l.y) / (sz * .55)), 0., 1.) * 1.3;
		k = max(k, spot(r, .26 * (1. - t * 1.6)));
	} else if (kind == 4) {                    // squares that flicker out of order
		float n = 9. - floor(t * 4.);
		vec2 c = floor(p * n * .5 + .5);
		vec2 f = abs(fract(p * n * .5 + .5) - .5);
		float h = hash12(c + floor(t * 9.) * 3.7 + s * 71.);
		float reach = length(c) / n * 2.;
		float on = step(h, .60 - reach * .42 - t * .30) * step(reach, .24 + t * 1.2);
		k = on * step(max(f.x, f.y), .42) * mix(.46, .30, step(.25, h));
		tone = mix(body, deep * max(body.r, max(body.g, body.b)), step(.5, fract(h * 13.)));
		k = max(k, spot(max(abs(p.x), abs(p.y)), .17 * (1. - t * 1.5)));
	} else if (kind == 5) {                    // sun: broad torn petals and a few long needles, never evenly spaced
		float n = 6.;
		float q0 = th / 6.2832 * n + s * 5. + (vnoise2(vec2(th * 1.3 + s * 40., 1.)) - .5) * .5;
		float id = mod(floor(q0), n);
		float q = abs(fract(q0) - .5) * 2.;
		float h = hash11(id * 3.7 + s * 47.);
		float R = (.24 + (.34 + .36 * h) * pow(1. - q, 1.25)) * ease_out(min(1., t * 3. + .35)) * (1. - t * .30);
		k = clamp((R - r) / R * 1.5, 0., 1.) * (1. - smoothstep(.35, .95, t) * step(.40, vnoise2(p * 7. + s * 9.)));
		float m = 11.;
		float z0 = th / 6.2832 * m + s * 3.;
		float zi = mod(floor(z0), m);
		float hz = hash11(zi * 5.1 + s * 23.);
		float reach = (.42 + .58 * hz) * ease_out(min(1., t * 2.2 + .45));
		float w = abs(fract(z0) - .5) * 6.2832 / m * r;
		k = max(k, clamp(1. - w / max(.026 * (1. - r / reach) * (1. - t), .0005), 0., 1.) * step(r, reach) * step(.18, r) * step(.35, hz) * .8);
	} else if (kind == 6) {                    // jets from both sides of a brake
		float x = abs(p.x), L = ease_out(min(1., t * 3. + .4));
		float y = p.y - x * x * (.08 + .17 * t);
		vec2 gas_uv = vec2(.5 + .5 * y * sign(p.x), .86 - .84 * x / L);
		float gas = texture(jet, gas_uv).a;
		float core = spot(abs(y), .094 * (1. - x) * (1. - t));
		k = max(core, gas * .84) * (1. - t * .68) * (1. - smoothstep(L - .12, L, x));
		gain = 1. - smoothstep(.30, 1., t);
	} else if (kind == 7) {                    // arcs crawling out of a point
		float f = floor(t * 7.);
		vec2 web_uv = .5 + p * (.60 - .13 * ease_out(t));
		float web = texture(branches, web_uv).a;
		k = web * (1. - smoothstep(.66, .99, r)) * (.45 + .35 * sin(r * 16. - t * 12.));
		for (int i = 0; i < 3; i++) {
			float a = float(i) * 1.2566 + s * 6. + hash11(float(i) + f * 3. + s) * .9;
			vec2 d = vec2(cos(a), sin(a));
			float u = dot(p, d), v = dot(p, vec2(-d.y, d.x));
			float jag = (vnoise2(vec2(u * 7. + f * 5., float(i) * 9. + s * 30.)) - .5) * .42 * u + (vnoise2(vec2(u * 21. + f * 5., float(i) * 9.)) - .5) * .10;
			float len = .55 + .45 * hash11(float(i) * 7. + f);
			k = max(k, clamp(1. - abs(v - jag) / (.045 * (1.2 - u) * (1. - t * .6)), 0., 1.) * step(0., u) * step(u, len));
		}
		k = max(k, spot(r, .22 * (1. - t)));
	} else if (kind == 8) {                    // void: falls inwards, then opens as a dark flower
		float R = t < .32 ? mix(.95, .16, ease_out(t / .32)) : mix(.16, .78, ease_out((t - .32) / .68));
		float w = t < .32 ? .07 : .13 * (1. - t);
		float wob = (vnoise2(vec2(th * 3., t * 9. + s * 20.)) - .5) * .16;
		k = clamp(1. - abs(r - R - wob) / w, 0., 1.) * .85;
		dark = t < .32 ? 0. : cut(r, R + wob) * (1. - smoothstep(.45, 1., t)) * .9;
	} else if (kind == 9) {                    // flame that stands up from the surface
		vec2 q = vec2(p.x, p.y * .5 + .5);
		q.x += sin(q.y * 8. - t * 10. + s * 6.) * .16 * q.y;
		float n = vnoise2(vec2(q.x * 4. + s * 30., q.y * 3.4 - t * 6.)) * .65 + vnoise2(vec2(q.x * 10. + s * 11., q.y * 8. - t * 11.)) * .35;
		float root = smoothstep(.08, .36, q.y);
		float shape = (1. - q.y) * root * (1. - abs(q.x) * (1.45 + q.y)) + (n - .5) * .66 - t * .68;
		k = clamp(shape * 1.76, 0., 1.) * root * (1. - smoothstep(.78, 1., r));
		gain = .78;
	} else if (kind == 10) {                   // the leading tip outruns the trailing splinters
		float front = .33 + .65 * ease_out(min(1., t * 3.));
		float tail = -.78 + 1.72 * t * t;
		float u = clamp((p.x - tail) / max(.01, front - tail), 0., 1.);
		float bow = p.y - .083 * p.x * p.x;
		float width = u * (1. - u) * (.40 - .34 * t);
		float aa = max(.002, fwidth(bow));
		float inside = smoothstep(.0, .06, u) * (1. - smoothstep(.92, 1., u));
		k = (1. - smoothstep(.0, width + aa, abs(bow))) * inside * 1.25;
		dark = (1. - smoothstep(width, width + .04, abs(bow + .045))) * inside * .58 * (1. - t);
		for (int i = 0; i < 5; i++) {
			float h = hash11(float(i) * 3. + 7.);
			float x = p.x + .6 - h * .83 - t * (.65 + .3 * h);
			float y = bow - sign(h - .48) * (.105 + (.12 + h * .45) * t + h * .04) - x * (h - .5) * .34;
			float shard = 1. - abs(x) / (.14 + .17 * h) - abs(y) / (.035 * (1. - t) + aa);
			k = max(k, max(0., shard) * .84 * (1. - smoothstep(.83, .99, abs(p.x))));
		}
		gain = 1. - smoothstep(.22, .98, t);
	} else if (kind == 11) {                   // four thin points for a critical hit
		float a = clamp(1. - abs(p.y) / (.050 * (1. - abs(p.x)) * (1. - t) + .001), 0., 1.) * step(abs(p.x), 1.);
		float b = clamp(1. - abs(p.x) / (.050 * (1. - abs(p.y)) * (1. - t) + .001), 0., 1.) * step(abs(p.y), 1.);
		k = max(max(a, b), spot(r, .20 * (1. - t)));
	} else if (kind == 12) {                   // prism: three offset rings
		for (int i = 0; i < 3; i++) {
			vec2 c = vec2(cos(float(i) * 2.0944 + s * 6.), sin(float(i) * 2.0944 + s * 6.)) * .10 * t;
			float R = mix(.18, .80, ease_out(t)), w = .10 * (1. - t);
			float v = clamp(1. - abs(length(p - c) - R) / w, 0., 1.);
			vec3 h = i == 0 ? vec3(.18, .85, 1.) : (i == 1 ? vec3(.62, .38, 1.) : vec3(1., .34, .60));
			tone = v > k ? h * max(body.r, max(body.g, body.b)) : tone;
			k = max(k, v * .5);
		}
		k = max(k, spot(r, .24 * (1. - t * 1.4)));
	} else if (kind == 13) {                   // wind: arcs turning round the bore
		float q = th + r * 3.2 - t * 9. + s * 6.;
		float arm = pow(abs(cos(q * 1.5)), 10.);
		k = arm * step(.16, r) * step(r, ease_out(min(1., t * 2.4 + .25))) * (1. - t) * .75;
		k = max(k, spot(r, .24 * (1. - t)));
	} else if (kind == 14) {                   // gravity well, rings drawn to the middle
		float R = fract(r * 2.6 + t * 2.2 + s);
		k = clamp(1. - abs(R - .5) / .16, 0., 1.) * (1. - r) * (1. - t) * smoothstep(0., .2, r);
		k = max(k, spot(r, .20 * (1. - t)));
	} else if (kind == 15) {                   // rail coils: opposed arcs and falling sparks
		float spin = th - s * (1.8 + 3.5 * s);
		float band = abs(r - (.63 - .22 * s));
		float aa = max(fwidth(r), .006);
		float pair = smoothstep(.32, .95, abs(cos(spin)));
		float arc = (1. - smoothstep(.008, .034 + aa, band)) * pair;
		float lane = (th + 3.14159) * 1.90986;
		float h = hash11(floor(lane) + 11.);
		float fall = fract(h + s * (1.2 + 1.6 * h));
		float x = (fract(lane) - .5) * r;
		float y = r - (.94 - .80 * fall);
		float spark = max(0., 1. - length(vec2(x * 33., y * 7.))) * sin(fall * 3.14159);
		k = max(arc * .62, spark * 1.45);
		k = max(k, spot(r, .055 + s * s * .13));
		gain = smoothstep(.0, .18, s) * (.58 + .54 * s);
	} else if (kind == 16) {                   // perfect deflection: two opposed crescents peel apart
		float open = ease_out(t);
		float sweep = sin(th - 1.55 * open);
		float band = abs(r - (.24 + .61 * open) + .11 * abs(sweep));
		float w = (.02 + .087 * abs(sweep)) * (1. - t);
		k = (1. - smoothstep(.0, w + fwidth(r), band)) * smoothstep(.20, .80, abs(sweep));
		if (sweep < 0.) { tone = vec3(.26, 1.86, 2.86); shadow_tone = vec3(.02,.28,.93); }
		gain = 1. - smoothstep(.4, 1., t);
	} else if (kind == 17) {                   // a broken pressure front skimming the deck
		float a = (th + 3.14159) * 2.22817;
		float h = hash11(floor(a) + floor(s * 71.));
		float front = ease_out(min(1., t * 1.8)) * (.74 + .23 * h);
		float edge = front - r - .06 * abs(fract(a) - .5);
		float aa = max(fwidth(r), .003);
		float blade = (1. - smoothstep(.0, .014 + aa, abs(edge))) * smoothstep(.05, .38, fract(a));
		float line = abs(fract(a) - .5 + .25 * sin(r * 6. + h * 5.));
		float fan = spot(line * r, .029) * smoothstep(.0, .10, edge) * (1. - smoothstep(.10, .53, edge));
		k = max(blade * .72, fan * .55) * smoothstep(.02,.15,r);
		gain = 1. - smoothstep(.15, .92, t);
	} else if (kind == 18) {                   // charge rings locked around the hammer
		float phase = fract(th / 6.283185 * 3. + s * .33);
		float aa = max(fwidth(r), .006);
		float ring = 1. - smoothstep(.012, .041 + aa, abs(r - .84));
		float trim = 1. - smoothstep(.004, .016 + aa, abs(r - .68));
		k = max(ring * (.36 + .56 * phase) * step(.16,phase), trim * step(.66,phase) * .52);
		gain = .80 + .19 * sin(now * 12. + s);
	} else {                                   // maul jets
		float y = p.y * .5 + .5;
		float jet_x = p.x + sin(now * 47. - y * 8.) * .08 * y;
		float heat = texture(jet, vec2(jet_x * .5 + .5, 1. - y)).a;
		k = max(heat, spot(abs(jet_x), (1. - y) * .65) * (1. - y)) * smoothstep(.04,.18,y);
		gain = s;
	}
	if (k >= 0.) {
		float on = smoothstep(.025, .15, k);
		float strength = on * gain * mix(.48, 1., smoothstep(.12, .85, k));
		ALBEDO = soft(hot(tone, shadow_tone * max(tone.r, max(tone.g, tone.b)) * .55, k * .79), 2.1) * strength;
		ALPHA = clamp(max(dark, strength * .35), 0., 1.);
	}
	if (optic > .0) {
		float radius = length((SCREEN_UV - .5) * VIEWPORT_SIZE) / VIEWPORT_SIZE.y;
		float lens = smoothstep(.012, .065, radius);
		float transmission = 1. - optic * (1. - lens) * (-VERTEX.z < 1. ? .94 : .68);
		ALBEDO *= transmission;
		ALPHA *= transmission;
	}
}
