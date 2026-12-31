shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/local_air.gdshaderinc"
uniform sampler2D blade : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D coverage : filter_linear_mipmap_anisotropic;
uniform sampler2D veins : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D surface : filter_linear_mipmap;
uniform bool fern = false;
varying float shade;
varying float chlorophyll;
varying vec3 eye_ray;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float reach = fern ? smoothstep(.012,.35,VERTEX.y) : smoothstep(1.45,4.3,VERTEX.y);
	vec3 flow=air_wind(p.xz,TIME-.17*reach,0.);
	float flutter=sin(TIME*4.82+dot(VERTEX,vec3(3.3,5.9,-2.1)));
	vec2 drift=flow.xy*(1.+.47*flutter)*(fern?.039:.066);
	if(fern)drift+=air_wake3(MODEL_MATRIX[3].xyz,TIME).xz*.18;
	drift*=reach;
	float fringe = smoothstep(.18,fern?.74:1.64,length(VERTEX.xz));
	shade = mix(.39,1.,reach*.6+fringe*.4);
	// Light gaps in the same crown expose small clusters of young leaves.
	// Use rest-space position so this gradient stays on the wind-blown leaf.
	shade *= .95+.088*sin(VERTEX.x*6.1+VERTEX.z*5.9)*cos(VERTEX.y*4.4);
	chlorophyll = clamp(.43+.19*sin(dot(MODEL_MATRIX[0].xz,vec2(7.,29.)))+.45*shade,0.,1.);
	VERTEX += transpose(MODEL_NORMAL_MATRIX)*vec3(drift.x,0.,drift.y);
	eye_ray = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
}
void fragment() {
	float distance_fade = smoothstep(7.,fern?39.:78.,length(eye_ray));
	// Binary coverage in the opaque pass keeps depth, velocity and shadow
	// silhouettes tied to the same cutout, independent of the AA mode.
	float cut = mix(fern?.37:.34,fern?.26:.23,distance_fade);
	if(texture(coverage,UV,-.18).r<cut) discard;
	vec3 col = texture(blade,UV).rgb;
	vec3 arm = texture(surface,UV).rgb;
	vec3 tissue = mix(vec3(1.19,.91,.52),vec3(.79,1.14,.84),chlorophyll);
	ALBEDO = col*tissue*(.64+.53*shade);
	if(!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL_MAP = texture(veins,UV).rgb;
	NORMAL_MAP_DEPTH = mix(.66,.23,distance_fade);
	ROUGHNESS = clamp(arm.g+.085*distance_fade,.48,.94);
	AO = arm.r*mix(.14,1.,shade);
	AO_LIGHT_AFFECT = .25;
	SPECULAR = .22;
	BACKLIGHT = col*vec3(.89,.83,.39)*shade*arm.r;
}
