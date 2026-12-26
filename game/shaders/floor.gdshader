// Floors: polished stone plaza tiles, metal deck grating, wooden boards. World-space.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/kestrel_cabin.gdshaderinc"

#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform int kind = 0;            // 0 polished tiles, 1 metal deck, 2 wood boards
uniform vec3 col_a : source_color = vec3(0.38, 0.38, 0.4);
uniform vec3 col_b : source_color = vec3(0.3, 0.3, 0.32);
uniform vec3 line_col : source_color = vec3(0.12, 0.12, 0.13);
uniform float tile = 1.5;
uniform float polish = 0.6;
uniform float grime = 0.4;
uniform vec3 inlay_col : source_color = vec3(0.3, 0.75, 1.0);
uniform float inlay = 0.0;
uniform float wet = 0.0;

varying vec3 WP;
varying vec3 vessel_position;
varying vec3 side;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;
void vertex() {
	WP = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vessel_position = VERTEX;
	bool own = cabin_gain > 0.;
	side = own ? NORMAL : normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	mat4 m = own ? VIEW_MATRIX * MODEL_MATRIX : VIEW_MATRIX;
	ax = normalize(m[0].xyz);
	ay = normalize(m[1].xyz);
	az = normalize(m[2].xyz);
}

void fragment() {
	vec2 p = cabin_gain>0. ? vessel_position.xz : WP.xz;
	float n1 = fbm2(p * 0.15, 5);
	float n2 = fbm2(p * 2.5, 4);
	vec3 col; float rgh; float mtl = 0.0; vec3 em = vec3(0.0);
	vec2 chart, cx, cy;
	vec3 along, up;
	relief_project(cabin_gain > 0. ? vessel_position : WP, side, mat3(ax, ay, az), NORMAL, VERTEX, chart, cx, cy, along, up);
	float px = max(length(cx), length(cy));
	float close = 1.0 - smoothstep(0.005, 0.012, px);
	Relief r = relief_flat();
	if (kind == 0) {
		vec2 q = p / tile; vec2 c = floor(q); vec2 f = fract(q);
		float h = hash12(c);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * tile;
		float gl = smoothstep(0.012, 0.004, e);
		col = mix(col_a, col_b, h) * (0.97 + 0.06 * fbm2(p * 1.3 + h * 10.0, 4));
		// veining
		col *= 1.0 - 0.15 * smoothstep(0.02, 0.0, abs(fbm2(p * 0.9 + h * 7.0, 5) - 0.5));
		col = mix(col, line_col, gl);
		rgh = mix(0.08, 0.5, 1.0 - polish) + gl * 0.5;
		vec2 lip = min(f, 1.0 - f);
		vec2 way = lip.x < lip.y ? vec2(f.x < 0.5 ? 1.0 : -1.0, 0.0) : vec2(0.0, f.y < 0.5 ? -1.0 : 1.0);
		r.slope += way * smoothstep(0.013, 0.007, e) * smoothstep(0.002, 0.006, e) * 0.7 * clamp(0.008 / px, 0.0, 1.0);
		if (relief_detail > 0.5 && px < 0.012) relief_add(r, relief_grain(PEEL, chart, false, 0.9, cx, cy), 0.35 * close);
		if (inlay > 0.0) {
			float band = smoothstep(0.04, 0.02, abs(fract(p.x / (tile * 6.0)) - 0.5) * tile * 6.0 - 0.0);
			float ring = smoothstep(0.06, 0.03, abs(length(p) - 14.0));
			em = inlay_col * max(ring, 0.0) * inlay * 2.0;
		}
	} else if (kind == 1) {
		// Lift-out deck plates: chequer on most, plain painted steel on the rest.
		Module plate = relief_plating(chart, 1.0 / tile, 0.0);
		vec2 lip = min(plate.q, plate.size - plate.q);
		float wide = min(plate.size.x, plate.size.y);
		float e = min(lip.x, lip.y);
		float gl = smoothstep(0.012, 0.004, e) * clamp(0.012 / px, 0.0, 1.0);
		float grip = step(0.30, hash11(plate.id * 17.0)) * smoothstep(0.045, 0.055, e / wide);
		col = mix(col_a, col_b, hash11(plate.id)) * (0.965 + 0.03 * n2);
		if (relief_detail > 0.5) {
			if (px < wide * 0.10) relief_add(r, relief_show(plate, PLATE, cx, cy, vec2(0.0), px, 0.0), 1.0 - smoothstep(0.05, 0.10, px / wide));
			if (px < 0.020) {
				if (grip > 0.0) relief_add(r, relief_grain(TREAD, chart, false, 0.72, cx, cy), grip * (1.0 - smoothstep(0.008, 0.020, px)));
				else relief_add(r, relief_grain(BLASTED, chart, false, 0.62, cx, cy), 0.34 * close);
			}
		}
		col = mix(col, line_col, gl * 0.8);
		mtl = 0.7; rgh = 0.50 + 0.06 * (hash11(plate.id * 5.0) - 0.5);
		// The studs catch the light along their tops.
		col = mix(col, vec3(0.42, 0.42, 0.41), r.edge * mix(0.06, 0.20, grip));
		rgh -= r.edge * 0.14;
	} else {
		vec2 q = vec2(p.x * 5.0, p.y * 0.6);
		float row = floor(q.x); float off = hash11(row) * 7.0;
		float plank = floor(q.y + off);
		float h = hash12(vec2(row, plank));
		float e = min(min(fract(q.x), 1.0 - fract(q.x)) / 5.0, min(fract(q.y + off), 1.0 - fract(q.y + off)) / 0.6);
		float gl = smoothstep(0.004, 0.001, e);
		float grain = fbm2(vec2(p.x * 40.0, p.y * 2.0) + h * 20.0, 4);
		col = mix(col_a, col_b, h * 0.6 + grain * 0.5);
		col = mix(col, line_col, gl);
		rgh = 0.55 + 0.25 * grain;
		if (relief_detail > 0.5 && px < 0.012) {
			Relief board = relief_grain(WOOD, chart + h * vec2(3.1, 7.7), true, 0.9, cx, cy);
			relief_add(r, board, close);
			col *= 1.0 - close * board.rough * 1.8;
		}
	}
	if (wet > 0.0) {
		float w = smoothstep(0.42, 0.62, fbm2(p * 0.08 + 3.0, 5)) * wet;
		col *= 1.0 - 0.35 * w; rgh = mix(rgh, 0.06, w); mtl *= 1.0 - w * 0.5;
	}
	col *= mix(1.0, r.ao, 0.6);
	ALBEDO = col;
	ROUGHNESS = clamp(rgh + r.rough, 0.03, 1.0);
	AO = r.ao;
	AO_LIGHT_AFFECT = 0.5;
	METALLIC = mtl;
	EMISSION = em;
	if (cabin_gain > 0.) EMISSION += cabin_bounce(vessel_position,vec3(0.,1.,0.),col);
	NORMAL = relief_tilt(NORMAL, along, up, r.slope);

	ROUGHNESS = relief_rough(filtered_roughness(ROUGHNESS, NORMAL), r);
}
