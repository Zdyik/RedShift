shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/local_air.gdshaderinc"
uniform sampler2D panicles : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool photo = false;
varying vec3 soft;
varying vec2 tint;
varying float vanish;

void vertex() {
	vec3 pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float seed=INSTANCE_CUSTOM.y;
	float flex=1.-UV.y;
	vec3 flow=air_wind(pos.xz,TIME-.24*flex-.09*seed,0.);
	float wave=flow.z*2.-1.;
	float ripple=sin(4.34*TIME+seed*TAU-flex*1.6+dot(VERTEX.xz,vec2(2.7,1.9)));
	vec2 shift=flow.xy*(.181+.057*ripple*flex);
	shift+=air_wake3(MODEL_MATRIX[3].xyz,TIME).xz*.35;
	shift*=flex*flex;
	VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(shift.x,-.48*dot(shift,shift),shift.y);
	// The light's view origin can lie hundreds of metres outside the field.
	float distance_to_eye = distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	vanish = photo ? smoothstep(53.+seed*5.,83.+seed*4.,distance_to_eye) : smoothstep(33.+seed*5.,54.+seed*3.,distance_to_eye);
	VERTEX.y -= vanish*(VERTEX.y+.186);
	soft = MODELVIEW_NORMAL_MATRIX*NORMAL;
	tint = vec2(INSTANCE_CUSTOM.r,.72+.34*seed+.102*wave);
}

void fragment() {
	if (vanish>.998) discard;
	vec4 ink = texture(panicles,UV);
	if (ink.a<.32) discard;
	vec2 pigment = ink.rg/max(ink.a,.01);
	vec3 blade = mix(vec3(.104,.166,.022),vec3(.222,.178,.018),tint.x);
	vec3 seed = mix(vec3(.482,.352,.038),vec3(.743,.433,.065),tint.x);
	if (photo) {
		blade = mix(vec3(.061,.096,.026),vec3(.165,.121,.037),tint.x);
		seed = mix(vec3(.321,.239,.067),vec3(.492,.286,.069),tint.x);
		seed *= .89+.19*sin(UV.y*361.+UV.x*147.);
	}
	vec3 c = mix(blade,seed,pigment.y);
	c *= (1.12-.96*UV.y)*(.22+1.04*pigment.r)*tint.y;
	NORMAL = normalize(soft);
	ALBEDO = c;
	ROUGHNESS = .78;
	SPECULAR = .14;
	BACKLIGHT = c*vec3(.32,.26,.12);
	AO = photo ? .48+.52*(1.-UV.y) : 1.;
	EMISSION = photo ? vec3(0.) : .065*c;
}
