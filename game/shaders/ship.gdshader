// Hard-surface paint for Blender-built ships and station parts.
// masks (baked in Blender): R = ambient occlusion, G = convex edges, B = cavity/crevices.
// COLOR.r = per-plate tone (each armour plate gets its own value).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/kestrel_cabin.gdshaderinc"

#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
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
uniform sampler2D masks : hint_default_white, filter_linear_mipmap, repeat_disable;

varying vec3 op;   // object-space position
varying vec3 on;   // object-space normal

void vertex() {
	op = VERTEX;
	on = NORMAL;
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
	vec3 col = base_col * mix(0.84, 1.04, tone) * mix(0.92, 1.05, big);
	// grime collects in crevices, occluded areas and streaks downward from seams
	float streak = fbm2(vec2(op.x * 2.6 + op.z * 1.3, op.y * 0.22), 4);
	streak = smoothstep(0.45, 0.85, streak) * (1.0 - n3.y);
	float grime = clamp((1.0 - ao) * 1.1 + (1.0 - cav) * 1.4 + streak * streak_amt - 0.18 + (mid - 0.5) * 0.5, 0.0, 1.0) * grime_amt;
	col = mix(col, grime_col, grime * 0.65);
	// edge wear: paint chipped back to metal along convex edges, broken up by noise
	float chip_mask = edge * (0.55 + 0.9 * mid) + (fine - 0.5) * 0.25;
	float wear = smoothstep(0.45, 0.7, chip_mask) * wear_amt;
	col = mix(col, chip_col, wear);
	ALBEDO = col;
	METALLIC = mix(metallic, 0.85, wear);
	ROUGHNESS = clamp(mix(roughness, 0.32, wear) + grime * 0.25 + (fine - 0.5) * 0.09 + (mill-.5)*metallic*.13 + (tone - 0.9) * 0.6, 0.05, 1.0);
	AO = mix(1.0, ao * mix(0.75, 1.0, cav), ao_strength);
	AO_LIGHT_AFFECT = 0.35;
	if (cabin_gain > 0.) EMISSION = cabin_bounce(op,on,col)*AO;
	// micro surface: fine orange-peel / wear bump so highlights break up
	float h = fine * 0.56 + mid * 0.42 + mill*.26*metallic - wear * 0.6;
	NORMAL = bump_dd(VERTEX, NORMAL, h, micro * 0.002);
	SPECULAR = 0.5;

	vec2 scan_uv=local_chart(op,on)*.29;
	float response=clamp(.76,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_02_d,scan_uv).g-0.064;
	ALBEDO*=1.+response*clamp(variation*3.3,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_02_n,scan_uv).rg,response*.23);
	float micro_r=texture(metal_plate_02_r,scan_uv).r-0.661;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.47*micro_r,NORMAL);
}
