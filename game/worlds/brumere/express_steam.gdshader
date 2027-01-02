shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled,
		diffuse_lambert_wrap, skip_vertex_transform, vertex_lighting;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"

uniform float pace = 12.;
varying flat float seed;
varying flat float age;
varying flat float soot;
varying vec2 local;

void vertex() {
	float id = float(INSTANCE_ID);
	seed = hash11(id + 19.);
	float side = mod(id, 2.) * 2. - 1.;
	// 72 billows from the stack and two banks of 12 cylinder drain puffs.
	bool stack = id < 72.;
	age = fract(stack ? TIME * .26 + id / 72. : TIME * 1.59 + floor(id * .5) / 12.);
	float a = sqrt(age);
	float spin = seed * 6.28 + (seed - .5) * age * 3.;
	vec3 p;
	float size;
	if (stack) {
		p = vec3(0., 5.29, -4.942);
		// Entrained air takes a fraction of a second to reach line speed.
		// Keeping new exhaust above the lip avoids gaps at cruising speed.
		float t = age / .26;
		// Crosswind bends the wake in world space, even on a return
		// journey. Keep the stack mouth pinned and stay inside its cull box.
		vec3 wind = transpose(mat3(MODEL_MATRIX))*vec3(planet_wind.x,0.,planet_wind.y);
		p.x += age * (1.91*sin(spin*3.)+.29*wind.x*age);
		p.y += 6.7 * (1. - exp(-t * .79)) + age * (1.95 + 2.54 * sin(spin * 3.));
		p.z += (pace + 1.7+.093*wind.z) * (t - .258 * (1. - exp(-t / .258)));
		size = .51 + (4.17 + 2.67 * seed) * a;
		soot = clamp(.986 - .34 * a + .061 * sin(2. * spin), .34, 1.);
	} else {
		p = vec3(side * (1.293 + age * 1.19), .59 + .231 * a, -4.423);
		p.z += (pace + 1.1) * age * .424;
		size = .19 + (.79 + .49 * seed) * a;
		soot = .08;
	}
	local = VERTEX.xy * 2.;
	vec3 q = (MODELVIEW_MATRIX * vec4(p, 1.)).xyz;
	q.xy += mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * local * size;
	VERTEX = q;
	NORMAL = normalize(vec3(local * .55 + vec2(0., .43), .75));
}

void fragment() {
	vec2 v = local * 2.2 + seed * 28.;
	float n = vnoise2(v + age) * .54 + vnoise2(v * 2.37 - age) * .265
		+ vnoise2(v * 4.96 + age) * .143 + vnoise2(v * 9.33) * .052;
	float edge = 1. - length(local);
	float d = smoothstep(.042, .468, edge + (n - .54) * 1.71);
	d *= smoothstep(.0, .21, edge) * (1. - age) * smoothstep(.21, 1.99, -VERTEX.z);
	float dark = clamp(soot + (n - .49) * .29, 0., 1.);
	vec3 vapour = mix(vec3(.74, .782, .78), vec3(.016, .014, .013), dark);
	ALBEDO = vapour * (.67 + n * .51);
	EMISSION = vapour * (.134 + .071 * (1. - d));
	ALPHA = d * (.147 + .68 * soot);
}
