// What a hit leaves behind. The rim starts at the colour of the round and cools.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/arsenal_fx.gdshaderinc"
uniform sampler2D scorch : filter_linear_mipmap, repeat_disable;
varying flat vec4 info;
varying flat vec4 tint;
varying float age;
void vertex() {
	info = INSTANCE_CUSTOM;
	tint = COLOR;
	age = now - info.x;
	if (age < 0. || age > info.y) VERTEX = vec3(0.);
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p), th = atan(p.y, p.x), s = info.w;
	float left = clamp((info.y - age) / 1.5, 0., 1.);
	int kind = int(info.z + .5);
	float warm = exp(-age * (kind == 1 || kind == 4 ? 1.1 : 2.6));
	float a = 0., lit = 0.;
	vec3 base = vec3(.018, .019, .021);
	float edge = (vnoise2(vec2(th * 3. + s * 50., s * 9.)) - .5);
	if (kind == 0) {                            // bullet hole with a spalled lip
		float R = .20 + edge * .06;
		float core = cut(r, R);
		float lip = clamp(1. - abs(r - R - .07) / .09, 0., 1.);
		float crack = pow(abs(cos(th * 3.5 + s * 20. + edge * 3.)), 30.) * smoothstep(.95, .25, r);
		a = max(core, max(lip * .75, max(crack * .7, exp(-r * r * 7.) * .55))) * smoothstep(1., .85, r);
		base = mix(base, vec3(.42, .43, .44), lip * .55);
		lit = clamp(1. - abs(r - R) / .13, 0., 1.) * warm + core * warm * .5;
	} else if (kind == 1) {                     // blast scorch
		float ray = texture(scorch, UV).a;
		a = max(ray * .92, exp(-r * r * 6.) * .68);
		lit = smoothstep(.55, .0, r) * warm * vnoise2(p * 9. + s * 9.) * 1.5;
	} else if (kind == 2) {                     // blade score
		float w = .075 * (1. - p.x * p.x) + edge * .01;
		a = cut(abs(p.y), w) * step(abs(p.x), .97);
		lit = clamp(1. - abs(p.y) / (w * 1.3), 0., 1.) * warm * 1.4;
	} else if (kind == 3) {                     // crater with radiating cracks
		float v = 1.;
		for (int i = 0; i < 7; i++) {
			float q = (float(i) + hash11(float(i) + s * 30.)) * .8976;
			vec2 d = vec2(cos(q), sin(q));
			float u = dot(p, d), n = dot(p, vec2(-d.y, d.x)) + (vnoise2(vec2(u * 6. + s * 20., float(i) * 5.)) - .5) * .30 * u;
			v = min(v, abs(n) / max(.030 * (1.05 - u), .0008) + step(u, .04) * 9. + step(.62 + .36 * hash11(float(i) * 3. + s), u) * 9.);
		}
		float crack = clamp(1.3 - v, 0., 1.);
		float dent = smoothstep(.34, .10, r + edge * .10);
		crack *= smoothstep(1., .90, r);
		float front = ease_out(min(age * 4.8, 1.)) * 1.08;
		float crushed = texture(scorch, UV).a;
		a = max(crack, max(dent * .68, crushed * .81)) * (1. - smoothstep(front, front + .10, r));
		float heat = exp(-max(0., front - r) * 5.) + .53 * exp(-age * 2.4);
		lit = max(crack, crushed * .36) * heat * exp(-age * .87);
	} else if (kind == 4) {                     // molten splash
		float n = vnoise2(p * 3.4 + s * 40.) * .6 + vnoise2(p * 8. + s * 17.) * .4;
		float blob = smoothstep(.02, .12, .62 - r + (n - .5) * .85);
		a = blob * .92;
		base = mix(vec3(.030, .024, .022), vec3(.10, .085, .08), n);
		lit = blob * smoothstep(.75, .1, r) * (warm + .25 * exp(-age * .7)) * (.5 + n);
	} else {                                    // 5: squares that switch off
		vec2 c = floor(p * 5.);
		float h = hash12(c + s * 60.);
		float on = step(h, .85 - length(c + .5) * .17) * step(age, .3 + h * 1.9);
		a = on * .75 + exp(-r * r * 9.) * .5 * smoothstep(1., .8, r);
		lit = on * (.55 + .45 * step(.5, fract(h * 9. + age * 6.)));
	}
	ALBEDO = base;
	ROUGHNESS = .82;
	EMISSION = tint.rgb * lit * 2.2;
	ALPHA = clamp(a * left, 0., 1.);
}
