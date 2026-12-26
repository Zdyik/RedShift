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
uniform bool liner = false;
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
	float big = fbm3(op * 0.22, 2);
	float mid = fbm3(op * 2.1, 2);
	float footprint = length(fwidth(op));
	float resolved = 1.-smoothstep(.008,.046,footprint);
	float fine = mix(.5,vnoise3(op*34.),resolved);
	float mill = mix(.5,vnoise3(op*vec3(56.,4.,17.)),resolved);
	vec3 col = base_col * mix(0.84, 1.04, tone) * mix(0.92, 1.05, big);
	// grime collects in crevices, occluded areas and streaks downward from seams
	float streak = fbm2(vec2(op.x * 2.6 + op.z * 1.3, op.y * 0.22), 3);
	streak = smoothstep(0.45, 0.85, streak) * (1.0 - n3.y);
	float grime = clamp((1.0 - ao) * 1.1 + (1.0 - cav) * 1.4 + streak * streak_amt - 0.18 + (mid - 0.5) * 0.5, 0.0, 1.0) * grime_amt;
	col = mix(col, grime_col, grime * 0.65);
	// edge wear: paint chipped back to metal along convex edges, broken up by noise
	float chip_mask = edge * (0.55 + 0.9 * mid) + (fine - 0.5) * 0.25;
	float wear = smoothstep(0.45, 0.7, chip_mask) * wear_amt;
	col = mix(col, chip_col, wear);
	vec2 chart=local_chart(op,on);
	float seam=0.;
	float sill=0.;
	float socket=0.;
	if(liner) {
		// The removable liner stops at each deck. A rolled return shadows
		// the gap, with recessed fasteners on the corners of each sheet.
		vec2 pitch=vec2(1.24,1.9);
		vec2 tile=(chart+vec2(.62,-.059))/pitch;
		vec2 edge_m=(.5-abs(fract(tile)-.5))*pitch;
		float d=min(edge_m.x,edge_m.y);
		float aa=max(.0002,footprint);
		float fade=1.-smoothstep(.025,.105,aa);
		seam=(1.-smoothstep(.004,.008+aa,d))*min(1.,.014/aa);
		sill=(1.-smoothstep(.005,.012+aa,abs(d-.033)))*fade;
		float pin=length(edge_m-vec2(.071));
		float cap=(1.-smoothstep(.016,.021+aa,pin))*fade;
		socket=(1.-smoothstep(.004,.008+aa,pin))*fade;
		float film=(1.-smoothstep(.0,.11,d))*(.087+.26*mid);
		col*=1.059-.116*hash12(floor(tile))-film-.53*seam+.126*sill;
		col=mix(col,vec3(.125,.134,.143),cap);
		col*=1.-.78*socket;
		wear=max(wear,cap*.89);
		ao*=1.-.45*seam-.27*socket;
	}
	ALBEDO = col;
	METALLIC = mix(metallic, 0.85, wear);
	ROUGHNESS = clamp(mix(roughness, 0.32, wear) + grime * 0.25 + (fine - 0.5) * 0.09 + (mill-.5)*metallic*.13 + (tone - 0.9) * 0.6, 0.05, 1.0);
	AO = mix(1.0, ao * mix(0.75, 1.0, cav), ao_strength);
	AO_LIGHT_AFFECT = 0.35;
	if (cabin_gain > 0.) EMISSION = cabin_bounce(op,on,col)*AO;
	// micro surface: fine orange-peel / wear bump so highlights break up
	float h = fine * 0.56 + mid * 0.42 + mill*.26*metallic - wear * 0.6;
	float relief=h*micro*.002-.0038*seam+.0017*sill-.002*socket;
	NORMAL=bump_dd(VERTEX,NORMAL,relief,1.);
	SPECULAR = 0.5;

	vec2 scan_uv=chart*(liner ? vec2(.139,.104) : vec2(.29));
	float response=.86*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_02_d,scan_uv).g-0.064;
	ALBEDO*=1.+response*clamp(variation*4.66,-.36,.46);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_02_n,scan_uv).rg,response*.36);
	float micro_r=texture(metal_plate_02_r,scan_uv).r-0.661;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.52*micro_r+.13*seam-.057*sill,NORMAL);
}
