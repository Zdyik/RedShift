// Floors: polished stone plaza tiles, metal deck grating, wooden boards. World-space.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/kestrel_cabin.gdshaderinc"

#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_plate_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_r : repeat_enable, filter_linear_mipmap;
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
void vertex() {
	WP = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vessel_position = VERTEX;
}

void fragment() {
	vec2 p = cabin_gain>0. ? vessel_position.xz : WP.xz;
	float n1 = fbm2(p * 0.15, 5);
	float n2 = fbm2(p * 2.5, 4);
	vec3 col; float rgh; float H = 0.0; float mtl = 0.0; vec3 em = vec3(0.0);
	if (kind == 0) {
		vec2 q = p / tile; vec2 c = floor(q); vec2 f = fract(q);
		float h = hash12(c);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * tile;
		float gl = smoothstep(0.012, 0.004, e);
		col = mix(col_a, col_b, h) * (0.9 + 0.2 * fbm2(p * 1.3 + h * 10.0, 4));
		// veining
		col *= 1.0 - 0.15 * smoothstep(0.02, 0.0, abs(fbm2(p * 0.9 + h * 7.0, 5) - 0.5));
		col = mix(col, line_col, gl);
		rgh = mix(0.08, 0.5, 1.0 - polish) + 0.25 * smoothstep(0.4, 0.8, n1) * grime + gl * 0.5;
		H = -gl;
		if (inlay > 0.0) {
			float band = smoothstep(0.04, 0.02, abs(fract(p.x / (tile * 6.0)) - 0.5) * tile * 6.0 - 0.0);
			float ring = smoothstep(0.06, 0.03, abs(length(p) - 14.0));
			em = inlay_col * max(ring, 0.0) * inlay * 2.0;
		}
	} else if (kind == 1) {
		vec4 pn = panel2(p * tile);
		float e = pn.x / tile;
		float gl = smoothstep(0.012, 0.004, e);
		vec2 tr = fract(p * 9.0);
		float tread = step(0.5, fract((p.x + p.y) * 6.0 * (step(0.5, hash11(pn.y)) * 2.0 - 1.0)));
		col = mix(col_a, col_b, hash11(pn.y)) * (0.85 + 0.25 * n2);
		H = -gl + tread * 0.25;
		col = mix(col, line_col, gl);
		mtl = 0.7; rgh = 0.45 + 0.3 * n2 * grime;
		float wear = smoothstep(0.55, 0.8, n1) * grime;
		col = mix(col, col * 0.5, wear); rgh += wear * 0.2;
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
		rgh = 0.55 + 0.25 * grain; H = -gl + grain * 0.2;
	}
	col *= 1.0 - grime * 0.35 * smoothstep(0.45, 0.8, n1);
	if (wet > 0.0) {
		float w = smoothstep(0.42, 0.62, fbm2(p * 0.08 + 3.0, 5)) * wet;
		col *= 1.0 - 0.35 * w; rgh = mix(rgh, 0.06, w); mtl *= 1.0 - w * 0.5;
	}
	ALBEDO = col;
	ROUGHNESS = clamp(rgh, 0.03, 1.0);
	METALLIC = mtl;
	EMISSION = em;
	if (cabin_gain > 0.) EMISSION += cabin_bounce(vessel_position,vec3(0.,1.,0.),col);
	NORMAL = bump_dd(VERTEX, NORMAL, H * 0.003, 1.0);

	vec2 scan_uv=vessel_position.xz*.68;
	float response=clamp(kind==1 ? .85 : 0.,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_d,scan_uv).g-0.03;
	ALBEDO*=1.+response*clamp(variation*6.2,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_n,scan_uv).rg,response*.45);
	float micro_r=texture(metal_plate_r,scan_uv).r-0.589;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.69*micro_r,NORMAL);
}
