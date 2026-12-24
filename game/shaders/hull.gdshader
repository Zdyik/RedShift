// Sci-fi hull / bulkhead surface: triplanar panel layout, grooves, rivets, accent stripes,
// hazard chevrons, grime, edge wear and lit windows. Used for ships, stations, corridors, cockpit.
shader_type spatial;
render_mode cull_back;
#include "res://shaders/common.gdshaderinc"

#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform vec3 base_col : source_color = vec3(0.42, 0.43, 0.45);
uniform vec3 alt_col : source_color = vec3(0.33, 0.34, 0.36);
uniform vec3 accent_col : source_color = vec3(0.78, 0.55, 0.1);
uniform float accent = 0.0;      // fraction of panels painted in accent colour
uniform float hazard = 0.0;      // fraction of accent panels with chevrons
uniform float scale = 1.0;       // panels per metre
uniform float groove = 1.0;
uniform float grime = 0.6;
uniform float wear = 0.5;
uniform float metal = 0.55;
uniform float rough = 0.48;
uniform vec3 emit_col : source_color = vec3(1.0, 0.78, 0.5);
uniform float windows = 0.0;     // fraction of panels with lit windows
uniform float emit_e = 3.0;
uniform float lights = 0.0;      // small running lights
uniform vec3 light_col : source_color = vec3(0.3, 0.8, 1.0);
uniform bool world_space = false;
uniform float seed = 0.0;
uniform float scorch = 0.0;      // battle damage / burn marks
uniform float dust = 0.0;
uniform float macro_var = 0.28;        // sand settling on up-facing surfaces
uniform vec3 dust_col : source_color = vec3(0.62, 0.42, 0.26);

varying vec3 P;
varying vec3 NN;
varying vec3 WP;

void vertex() {
	WP = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	P = world_space ? WP : VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	NN = world_space ? wn : NORMAL;
}

void fragment() {
	vec3 an = abs(NN);
	vec2 uv;
	if (an.x > an.y && an.x > an.z) uv = P.zy; else if (an.y > an.z) uv = P.xz; else uv = P.xy;
	uv = uv * scale + seed * 13.7;
	vec4 pn = panel2(uv);
	vec4 pn2 = panel2(uv * 4.0 + 3.1);
	vec4 pm = panel2(uv * 0.2 + 11.7);          // macro plates: tone breakup at distance
	float fw = length(fwidth(uv));
	float near_f = 1.0 - smoothstep(0.06, 0.3, fw);   // fade fine detail before it aliases
	float e = pn.x / scale;                  // metres to panel edge
	float g = (1.0 - smoothstep(0.004, 0.012, e)) * near_f;
	float gm = 1.0 - smoothstep(0.01, 0.05, pm.x / (scale * 0.2));
	g = max(g, gm * (1.0 - near_f) * 0.8);
	float g2 = (1.0 - smoothstep(0.002, 0.006, pn2.x / scale)) * step(0.55, hash11(pn.y * 91.0)) * (1.0 - smoothstep(0.02, 0.08, fw * 4.0));
	// rivets along long edges
	vec2 lf = pn.zw;
	float riv = 0.0;
	{
		vec2 q = uv * 8.0; vec2 rf = fract(q) - 0.5;
		float edge = smoothstep(0.03, 0.02, e) * step(0.012, e);
		riv = smoothstep(0.16, 0.08, length(rf)) * edge * near_f;
	}
	float H = -g * groove - g2 * 0.4 * groove + riv * 0.5;
	// insets: some panels recessed with a frame
	float inset = step(0.78, hash11(pn.y * 17.0));
	float fr = smoothstep(0.05, 0.06, e) * inset;
	H -= fr * 0.3;

	float n1 = fbm3(WP * 0.35 + seed, 4);
	float n2 = fbm3(WP * 3.1 + seed, 3);
	vec3 col = mix(base_col, alt_col, step(0.72, hash11(pn.y * 3.0)) * 0.8 + hash11(pn.y) * 0.2);
	col *= 0.95 + 0.1 * hash11(pn.y * 5.0);
	col *= 1.0 - macro_var * 0.5 + macro_var * hash11(pm.y * 3.7);
	float acc = step(1.0 - accent, hash11(pn.y * 29.0));
	if (acc > 0.5) {
		vec3 ac = accent_col;
		if (hazard > 0.0 && hash11(pn.y * 41.0) < hazard) {
			float ch = step(0.5, fract((uv.x + uv.y) * 3.0));
			ac = mix(vec3(0.05), accent_col, ch);
		}
		col = ac;
	}
	// grime: darker in grooves and in low-frequency blotches, streaks downwards
	float streak = fbm2(vec2(WP.x * 2.0 + WP.z * 2.0, WP.y * 0.25), 3);
	float gr = grime * (0.55 * smoothstep(0.35, 0.8, n1) + 0.35 * g + 0.25 * smoothstep(0.5, 0.8, streak));
	col *= 1.0 - clamp(gr, 0.0, 0.85);
	// edge wear: bright metal at panel edges
	float w = wear * smoothstep(0.62, 0.8, n2) * (1.0 - smoothstep(0.0, 0.05, e - 0.012));
	float mtl = mix(metal, 1.0, w);
	col = mix(col, vec3(0.62, 0.62, 0.6), w * 0.8);
	float rgh = clamp(rough + 0.25 * (n2 - 0.5) + gr * 0.25 - w * 0.25, 0.05, 1.0);
	// scorch
	if (scorch > 0.0) {
		float s = smoothstep(0.55, 0.75, fbm3(WP * 0.6 + 4.0, 4)) * scorch;
		col = mix(col, vec3(0.02, 0.018, 0.016), s); rgh = mix(rgh, 0.85, s); mtl = mix(mtl, 0.2, s);
	}
	if (dust > 0.0) {
		float up = smoothstep(0.2, 0.8, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
		float d = clamp(dust * (up * 0.8 + 0.25 * g + 0.3 * smoothstep(0.4, 0.7, n1)), 0.0, 1.0);
		col = mix(col, dust_col, d); rgh = mix(rgh, 0.95, d); mtl = mix(mtl, 0.0, d);
	}
	vec3 em = vec3(0.0);
	if (windows > 0.0 && hash11(pn.y * 13.0) < windows) {
		vec2 wq = fract(lf * vec2(6.0, 2.0));
		float win = step(0.18, wq.x) * step(wq.x, 0.82) * step(0.3, wq.y) * step(wq.y, 0.7);
		win *= step(0.25, hash12(floor(lf * vec2(6.0, 2.0)) + pn.y));
		em += emit_col * win * emit_e * (0.6 + 0.4 * hash11(pn.y * 7.0));
		col = mix(col, vec3(0.02), win);
	}
	if (lights > 0.0) {
		float lh = hash11(pn.y * 53.0);
		if (lh < lights) {
			vec2 lp = lf - vec2(0.5, 0.15);
			float l = smoothstep(0.05, 0.02, length(lp * vec2(1.0, 2.0)));
			em += light_col * l * emit_e * 2.0;
		}
	}
	ALBEDO = col;
	METALLIC = mtl;
	ROUGHNESS = rgh;
	SPECULAR = 0.5;
	EMISSION = em;
	AO = 1.0 - g * 0.6 - fr * 0.2;
	AO_LIGHT_AFFECT = 0.4;
	NORMAL = bump_dd(VERTEX, NORMAL, H * 0.004, 1.0);

	vec2 scan_uv=local_chart(P,NN)*.27;
	float response=clamp(.83,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_02_d,scan_uv).g-0.064;
	ALBEDO*=1.+response*clamp(variation*4.1,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_02_n,scan_uv).rg,response*.26);
	float micro_r=texture(metal_plate_02_r,scan_uv).r-0.661;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.42*micro_r,NORMAL);
}
