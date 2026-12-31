// Weapon finish. Each vertex carries its paint, baked occlusion and material kind; the wear, machining,
// stencils, charge lighting, barrel heat and ammunition counter are worked out here.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D marks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 chart = vec4(-.3, 0., 1.1, .4);  // left, bottom, width and height of one flank on the stencil sheet, metres
uniform sampler2D digits : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec3 accent : source_color = vec3(.85, .28, .16);
uniform vec3 energy : source_color = vec3(.29, .89, 1.);
uniform vec3 core : source_color = vec3(.92, 1., 1.);
uniform float power = 1.;      // overall level of the energy parts
uniform float charge = 1.;     // how far along the flow they have filled
uniform float pulse = 9.;      // place of the wave a shot sends down the coils
uniform float heat = 0.;
uniform int ammo = 30;
uniform float gauge = 1.;
uniform float warn = 0.;
uniform float aspect = 1.7;
uniform bool studio = false;
varying vec3 pos;
varying vec3 nrm;
varying vec4 pay;
varying flat float unit;

void vertex() {
	pos = VERTEX;
	nrm = NORMAL;
	pay = CUSTOM0;
	unit = length(MODEL_MATRIX[1].xyz);
}

vec3 ember(float h) {          // black body, from a dull red to straw
	h = clamp(h, 0., 1.);
	return vec3(1., .16, .025) * h * h * 3. + vec3(1., .55, .16) * pow(h, 5.) * 6.;
}

// Derivative bump in millimetres. Slivers with no screen area keep their own normal.
vec3 carve(vec3 p, vec3 n, float h) {
	vec3 px = dFdx(p), py = dFdy(p);
	vec3 r1 = cross(py, n), r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 g = abs(det) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	float l = dot(g, g);
	return l > 1e-12 && l < 1e12 ? g * inversesqrt(l) : n;
}

float glyph(vec2 p, int n) {
	if (p.x < 0. || p.x > 1. || p.y < 0. || p.y > 1.) return 0.;
	return texture(digits, vec2((float(n) + p.x) * .1, p.y)).r;
}

void fragment() {
	int kind = int(floor(pay.a * 32. + .5));
	vec3 n0 = normalize(nrm);
	float edge = UV.x, flow = UV.y, ao = COLOR.a;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float rough = pay.x, metal = pay.y, glow = pay.z * 4.;
	vec2 c = local_chart(pos, n0);
	float px = length(fwidth(pos));
	float fine = 1. - smoothstep(.0005, .0022, px);
	float mid = 1. - smoothstep(.0020, .0100, px);
	float view = clamp(dot(NORMAL, VIEW), 0., 1.);
	float tone = vnoise2(c * 23.) - .5;
	float patch_ = vnoise3(pos * 31. + 4.7);
	float chip = patch_ * .52 + vnoise3(pos * 137.) * .30 + vnoise3(pos * 640.) * .18 * mid + .09 * (1. - mid);
	float worn = edge * smoothstep(.50, .66, chip + (ao - .85) * .30);
	float bump = 0.;
	vec3 emit = vec3(0.);
	float spec = .5, coat = 0.;

	// Stencils, panel gaps and livery, projected on the flanks from a drawn sheet.
	if (abs(n0.z) > .52 && kind != 4 && kind != 5 && kind != 6 && kind != 9) {
		vec2 uv = vec2((pos.x - chart.x) / chart.z, 1. - (pos.y - chart.y) / chart.w);
		if (uv.x > 0. && uv.x < 1. && uv.y > 0. && uv.y < 1.) {
			vec3 m = texture(marks, vec2(uv.x, uv.y * .5 + (n0.z > 0. ? 0. : .5))).rgb;
			float scuff = smoothstep(.10, .24, vnoise2(pos.xy * 900.) * .5 + vnoise2(pos.xy * 160.) * .5);
			base = mix(base, accent, m.b * scuff);
			base = mix(base, kind == 0 && dot(base, vec3(.333)) > .22 ? vec3(.018, .022, .026) : vec3(.62, .64, .63), m.r * .86 * scuff);
			base *= 1. - m.g * .80;
			bump -= m.g * .00055 * mid;
			ao *= 1. - m.g * .45;
			metal *= 1. - max(m.r, m.b) * .8;
		}
	}
	if (kind == 0) {                       // fired ceramic under a clear coat
		base *= 1. + tone * .07;
		base = mix(base, base * vec3(.90, 1., 1.07), pow(1. - view, 2.));
		bump += (vnoise2(c * 1500.) - .5) * .0000045 * fine;
		float bare = smoothstep(.62, .76, chip);
		base = mix(base * (1. + edge * .10), mix(vec3(.034, .038, .042), vec3(.46, .48, .50), bare), worn);
		metal = mix(metal, .85, worn * bare);
		rough = mix(rough + tone * .10, .42, worn);
		coat = .62 * (1. - worn);
	} else if (kind == 1) {                // blasted and anodised
		float g = vnoise2(c * 2300.) - .5;
		base *= 1. + g * .30 * fine + tone * .16;
		bump += g * .000012 * fine;
		base = mix(base * (1. + edge * .55), vec3(.50, .52, .54), worn * .8);
		metal = mix(metal, 1., worn);
		rough = mix(rough + g * .13 * fine + tone * .09, .24, worn);
	} else if (kind == 2 || kind == 9) {   // turned and brushed
		float g = vnoise2(vec2(c.x * 70., c.y * 3300.)) - .5;
		float r = (vnoise2(vec2(pos.x * 2600., 3.)) - .5) * (1. - step(.93, max(abs(n0.z), abs(n0.y))));
		base *= 1. + (g * .24 + r * .13) * fine + tone * .10;
		bump += (g * .000009 + r * .000006) * fine;
		rough += (g * .20 + r * .08) * fine + tone * .07 - worn * .08;
		base = mix(base, vec3(.72, .74, .75), worn * .6);
		if (kind == 9) {
			float t = clamp(flow, 0., 1.) * (.86 + .14 * vnoise2(pos.xx * 90.));
			float far = smoothstep(.30, .56, pos.x);
			base = mix(base, base * mix(vec3(1.25, .92, .55), vec3(.62, .72, 1.25), smoothstep(.35, .9, far)), far * .55);
			emit += ember(heat * (.35 + .65 * t) * (.55 + .45 * far)) * (.75 + .25 * view);
		}
	} else if (kind == 3) {                // moulded stipple
		vec2 q = c * 620.;
		q.x += step(1., mod(q.y, 2.)) * .5;
		vec2 f = fract(q) - .5;
		float dome = 1. - smoothstep(.12, .46, length(f));
		bump += dome * .00012 * fine;
		base *= .82 + .30 * dome * fine + tone * .20;
		rough += tone * .08;
		base = mix(base, base * 2.1, worn * .5);
	} else if (kind == 4) {                // coated glass
		rough = .045;
		spec = .85;
		emit += energy * pow(1. - view, 3.) * .22 + energy.bgr * pow(view, 6.) * .012;
	} else if (kind == 7) {                // twill
		vec2 q = c * 330.;
		float d = step(.5, fract((floor(q.x) + floor(q.y)) * .25));
		float bow = abs(fract(d > .5 ? q.x : q.y) - .5);
		base *= mix(1., mix(.55, 1.9, d), fine);
		bump -= bow * .00005 * fine;
		coat = .7;
		rough = .38;
	} else if (kind == 8) {                // plated
		base *= 1. + tone * .12;
		rough += (vnoise2(vec2(c.x * 160., c.y * 1900.)) - .5) * .16 * fine + (1. - ao) * .22;
		base = mix(base, base * .42, (1. - ao) * .7);
	} else if (kind == 10) {               // timber and cord
		float g = vnoise2(vec2(c.x * 46., c.y * 760.));
		float s = vnoise2(c * 1900.) - .5;
		if (rough < .6) { base *= .55 + .85 * g; rough += (g - .5) * .2; coat = .25; bump += (g - .5) * .00002 * fine; }
		else { base *= .74 + .5 * vnoise2(c * 900.); bump += s * .00007 * fine; }
	}
	if (kind == 5) {
		float fill = smoothstep(flow - .05, flow + .015, charge);
		float wave = exp(-pow((flow - pulse) * 6.5, 2.));
		float beat = 1. + .028*sin(TIME*7.3+flow*24.);
		float flute = .5+.5*cos(c.x*2600.+c.y*846.);
		float grain = .72+.33*patch_+.12*fine*(flute-.5);
		float lens = (.38+.62*sqrt(view))*mix(1.,1.-.73*edge,mid)*grain;
		vec3 hue = mix(energy, core, clamp(view*view*.15+wave*.68,0.,1.));
		emit += hue*glow*lens*(power*beat*mix(.07,1.52,fill)+wave*2.39);
		base = energy*.054+.028*worn;
		rough = .19+.19*worn;
	} else if (kind == 6) {
		base = vec3(.010, .014, .017);
		rough = .10;
		if (UV2.x >= 0.) {
			vec2 p = UV2;
			vec3 ink = mix(energy, vec3(1., .13, .07), warn);
			float n3 = ammo > 99 ? 3. : 2.;
			float h = .66, w = h * .667 / aspect * .98;
			float left = .5 - w * n3 * .5;
			float k = floor((p.x - left) / w);
			float v = 0.;
			if (k >= 0. && k < n3) {
				int div = int(pow(10., n3 - 1. - k) + .5);
				v = glyph(vec2((p.x - left) / w - k, (p.y - .09) / h), (ammo / div) % 10);
			}
			float aa = clamp(fwidth(v), .02, .30);
			float on = smoothstep(.5 - aa, .5 + aa, v);
			float bar = step(.10, p.x) * step(p.x, .10 + .80 * gauge) * step(.845, p.y) * step(p.y, .915);
			float slot = step(.10, p.x) * step(p.x, .90) * step(.845, p.y) * step(p.y, .915);
			float scan = .90 + .10 * sin(p.y * 210.);
			emit += (ink * (on * 2.4 + bar * 1.9 + slot * .16 + smoothstep(.12, .5, v) * .20 + .022) + core * on * .5) * scan * (.85 + .15 * power);
		}
	}
	// Grime settles where little light gets in.
	float dirt = (1. - smoothstep(.35, .95, ao)) * (.55 + .45 * chip);
	if (kind != 5 && kind != 6 && kind != 4) {
		base *= 1. - dirt * .42;
		rough = mix(rough, .82, dirt * .45);
	}
	NORMAL = carve(VERTEX / unit * 1000., NORMAL, bump * 1000.);
	ALBEDO = base;
	METALLIC = clamp(metal, 0., 1.);
	ROUGHNESS = filtered_roughness(clamp(rough, .045, 1.), NORMAL);
	SPECULAR = spec;
	AO = mix(.22, 1., ao);
	AO_LIGHT_AFFECT = .42;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = .10;
	if (studio) {
		ALBEDO = base * .56;                   // three hard lights and no exposure control
		// Softboxes for the turntable, which has no room to reflect.
		vec3 r = reflect(-VIEW, NORMAL);
		float fres = pow(1. - view, 4.);
		float key = 1. - smoothstep(.10, .34, abs(r.y - .50 + r.x * .30));
		float rim = 1. - smoothstep(.02, .16, abs(r.x + .58 + r.y * .2));
		float low = 1. - smoothstep(.03, .24, abs(r.y + .52));
		vec3 card = vec3(.92, .95, 1.) * (.05 + .85 * key + .8 * rim) + vec3(.30, .36, .50) * low;
		emit += card * (mix(vec3(.04), base, METALLIC) + coat * .05 + fres * .35) * (1. - rough * .72) * AO;
	}
	EMISSION = emit;
}
