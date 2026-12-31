shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/local_air.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D frond : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D frond_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D frond_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying flat int part;
varying vec3 tint;
varying vec3 upper;
varying float height;
varying vec3 eye_ray;

void vertex() {
	part = int(COLOR.a * 255.0 + .5);
	height = VERTEX.y;
	// Vary age and moisture within a colony. Rotation and scale survive origin shifts.
	vec3 axis = MODEL_MATRIX[0].xyz;
	float seed = fract(dot(axis,vec3(5.71,3.36,-4.94)));
	tint = pow(COLOR.rgb,vec3(2.2)) * mix(vec3(.78,.87,.94),vec3(1.13,1.06,.86),seed);
	if (part != 2 && part != 3 && part != 4) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
		vec3 flow=air_wind(wp.xz,TIME-.21*max(height,0.),0.);
		float flutter=sin(4.34*TIME+seed*TAU+3.31*VERTEX.x);
		vec2 bend=flow.xy*(.057+.033*flutter);
		bend+=air_wake3(MODEL_MATRIX[3].xyz,TIME).xz*.49;
		VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(bend.x,-.36*dot(bend,bend),bend.y)*max(height,0.);
	}
	upper = MODELVIEW_NORMAL_MATRIX * NORMAL;
	eye_ray = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
}

void fragment() {
	vec3 n = normalize(upper);
	vec3 albedo = tint;
	float near_view = 1. - smoothstep(4.,16.,length(eye_ray));
	float transmission = .28;
	float rough = .48;
	if (part <= 2) {
		bool fern = (part==0);
		float mask = fern ? texture(frond_a,UV,-.34).r : texture(leaf_a,UV,-.32).r;
		if (mask < mix(.27,.49,near_view)) discard;
		vec3 sample_color = fern ? texture(frond,UV).rgb : texture(leaf,UV).rgb;
		vec2 normal_xy = fern ? texture(frond_n,UV).rg : texture(leaf_n,UV).rg;
		float lightness = dot(sample_color, vec3(.26,.67,.07));
		if (part == 2) {
			albedo *= .12 + 4.45*lightness;
			transmission = .08;
			rough = .35 + .57*lightness;
		} else {
			albedo *= mix(sample_color,vec3(lightness),fern ? .17 : .42) * (fern ? 2.13 : 1.95);
			transmission = fern ? .72 : .51;
			rough = .35 + .43*lightness;
		}
		n = relief_normal(VERTEX,n,UV,normal_xy,near_view*.94);
	} else if (part <= 4) {
		bool bed = part==3;
		vec3 grain = bed ? texture(moss,UV).rgb : texture(skin,UV).rgb;
		vec2 relief = bed ? texture(moss_n,UV).rg : texture(skin_n,UV).rg;
		albedo *= grain * (bed ? 1.17 : .91);
		n = relief_normal(VERTEX,n,UV,relief,near_view);
		transmission = .02;
		rough = bed ? .66 : .54;
	} else {
		// A tight interior crop along the midrib provides the cuticle and its relief.
		vec2 chart = vec2(.257 + (UV.x-.5)*.053, .272 - UV.y*.165);
		vec3 grain = texture(leaf,chart).rgb;
		albedo *= clamp(.66 + 2.35*grain.g,.64,1.44);
		n = relief_normal(VERTEX,n,chart,texture(leaf_n,chart).rg,.52*near_view);
		if (part == 6) {
			// Slightly paler rolled edges and fine longitudinal fibres along each bract.
			float edge = abs(UV.x*2.-1.);
			float vein = UV.x*94. + 2.1*sin(UV.y*4.);
			float strength = 1.-smoothstep(.24,2.55,fwidth(vein));
			albedo *= 1.+.20*smoothstep(.84,1.,edge)+.09*sin(vein)*strength;
			rough = .32 + .13*edge;
			transmission = .56;
		}
	}
	NORMAL = n;
	ALBEDO = albedo;
	SPECULAR = .29;
	ROUGHNESS = filtered_roughness(rough,n);
	BACKLIGHT = albedo * vec3(1.05,.94,.66) * transmission;
	AO = .52 + .48*smoothstep(-.02,.23,height);
	AO_LIGHT_AFFECT = .42;
}
