// Hard-surface paint for Blender-built ships and station parts.
// masks (baked in Blender): R = ambient occlusion, G = convex edges, B = cavity/crevices.
// COLOR.r = per-plate tone (each armour plate gets its own value).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/kestrel_cabin.gdshaderinc"

#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform vec3 base_col : source_color = vec3(0.78, 0.75, 0.68);
uniform vec3 chip_col : source_color = vec3(0.32, 0.31, 0.3);
uniform vec3 grime_col : source_color = vec3(0.16, 0.14, 0.12);
uniform float metallic = 0.1;
uniform float roughness = 0.45;
uniform float tone_amt = 1.0;
uniform float wear_amt = 0.8;
uniform float grime_amt = 0.8;
uniform float streak_amt = 0.6;
uniform float micro = 0.35;          // fine surface bump
uniform float ao_strength = 1.0;
uniform float plates = 1.0;          // rims, screws and fittings on the flat faces, 0 for none
uniform float fittings = 0.0;        // share of those faces that carry more than a plain plate
uniform float lined = 1000.0;        // above this height people live here, and the panels stay plain
uniform sampler2D masks : hint_default_white, filter_linear_mipmap, repeat_disable;

varying vec3 op;   // object-space position
varying vec3 on;   // object-space normal
varying vec4 fit;  // from FaceFitter: metres from the middle of a flat face, and half its size
varying float metre;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;

void vertex() {
	op = VERTEX;
	on = NORMAL;
	metre = length(MODEL_MATRIX[0].xyz);
	fit = CUSTOM0 * metre;
	mat4 mv = VIEW_MATRIX * MODEL_MATRIX;
	ax = mv[0].xyz / metre;
	ay = mv[1].xyz / metre;
	az = mv[2].xyz / metre;
}

void fragment() {
	vec3 m = texture(masks, UV).rgb;
	float ao = m.r, edge = m.g, cav = m.b;
	float tone = mix(1.0, COLOR.r, tone_amt);
	vec3 n3 = tri_w(on, 4.0);
	// large-scale paint variation and fine speckle, object space so it sticks to the ship
	float big = fbm3(op * 0.22, 3);
	float mid = fbm3(op * 2.1, 3);
	float footprint = length(fwidth(op));
	float resolved = 1.-smoothstep(.008,.046,footprint);
	float fine = mix(.5,vnoise3(op*34.),resolved);
	float mill = mix(.5,vnoise3(op*vec3(56.,4.,17.)),resolved);
	vec3 col = base_col * mix(0.84, 1.04, tone) * mix(0.975, 1.0, big);
	// dark only in the crevices and the corners light does not reach
	float grime = clamp((1.0 - ao) * 0.8 + (1.0 - cav) * 1.1 - 0.18, 0.0, 1.0) * grime_amt * 0.6;
	col = mix(col, grime_col, grime * 0.65);
	// edge wear: paint chipped back to metal along convex edges, broken up by noise
	float chip_mask = edge * (0.55 + 0.9 * mid) + (fine - 0.5) * 0.25;
	// Keep the baked curvature mask. The primer survives just beyond
	// occasional through-paint chips on the exposed stamped lip.
	float shoulder=smoothstep(.13,.51,edge)*resolved;
	float scuff=shoulder*smoothstep(.44,.73,mill*.46+fine*.54);
	chip_mask+=shoulder*(mill-.53)*.28;
	float wear = smoothstep(0.55, 0.8, chip_mask) * wear_amt * 0.3;
	float primer=scuff*(1.-wear)*wear_amt;
	col=mix(col,col*.61+vec3(.072,.047,.032),primer*.54);
	col = mix(col, chip_col, wear);
	ALBEDO = col;
	METALLIC = mix(metallic, 0.85, wear);
	ROUGHNESS = clamp(mix(roughness, 0.32, wear) + grime * 0.25 + primer*.142 + (fine - 0.5) * 0.03 + (mill-.5)*metallic*.05 + (tone - 0.9) * 0.6, 0.05, 1.0);
	AO = mix(1.0, ao * mix(0.75, 1.0, cav), ao_strength);
	AO_LIGHT_AFFECT = 0.35;
	if (cabin_gain > 0.) EMISSION = cabin_bounce(op,on,col)*AO;
	SPECULAR = 0.5;

	// What the panel is made of, and how it is held on.
	vec2 chart, cx, cy;
	vec3 along, up;
	// Where a distant level of detail has joined two faces up, the size no longer holds still.
	bool flat_ = fit.w > 0.0 && fwidth(fit.z) + fwidth(fit.w) < 0.002 * (fit.z + fit.w);
	if (flat_) {
		chart = fit.xy;
		cx = dFdx(chart);
		cy = dFdy(chart);
		relief_frame(VERTEX, NORMAL, cx, cy, along, up);
	} else relief_project(op * metre, on, mat3(ax, ay, az), NORMAL, VERTEX, chart, cx, cy, along, up);
	float px = max(length(cx), length(cy));
	Relief r = relief_flat();
	if (relief_detail > 0.5) {
		float narrow = min(fit.z, fit.w) * 2.0;
		float own = relief_hash(floor(fit.zw * 61.0));       // faces of a size are the same part
		if (flat_ && plates > 0.0 && narrow > 0.16 && px < narrow * 0.10) {
			vec2 run = vec2(dot(VIEW, along), dot(VIEW, up)) / max(dot(VIEW, NORMAL), 0.18);
			relief_add(r, relief_face(fit.xy, fit.zw, own, 1.0 - fittings * step(op.y, lined) * step(abs(on.y), 0.6), cx, cy, run, px, relief_dither(FRAGCOORD.xy, TIME)), plates * (1.0 - smoothstep(0.05, 0.10, px / narrow)));
		}
		if (px < 0.012) {
			int stuff = relief_stuff(base_col, roughness, max(metallic, 0.13), fract(own * 5.7));
			relief_add(r, relief_grain(stuff, chart, false, relief_stuff_pitch(stuff), cx, cy), relief_stuff_gain(stuff) * (0.45 + micro) * (1.0 - smoothstep(0.005, 0.012, px)));
		}
	}
	ALBEDO *= 1.0 + (r.part - 0.5) * 0.05;
	NORMAL = relief_tilt(NORMAL, along, up, r.slope);
	float bare = r.edge * wear_amt * 0.35;
	ALBEDO *= mix(1.0, r.ao, 0.6);
	ALBEDO = mix(ALBEDO, max(ALBEDO, chip_col), bare * 0.45);
	AO *= r.ao;
	AO_LIGHT_AFFECT = 0.5;
	float rgh = clamp(ROUGHNESS + r.rough + (1.0 - r.ao) * 0.12 - bare * 0.1 + (r.part - 0.5) * 0.05, 0.05, 1.0);

	ROUGHNESS = relief_rough(filtered_roughness(rgh, NORMAL), r);
}
