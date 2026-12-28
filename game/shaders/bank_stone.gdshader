shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D stone_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D vein : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vein_h : repeat_enable, filter_linear_mipmap;
varying vec3 pebble;
varying vec3 axis;
varying flat vec3 tint;

void vertex(){
	pebble=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	pebble.xz+=MODEL_MATRIX[3].xz;
	axis=NORMAL;
	tint=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	// Blend the grain across the clipped faces. In local metres the stream
	// is 60 mm above the pebble pivot, even around the station's curve.
	vec3 p=pebble*.88;
	vec3 w=pow(abs(normalize(axis)),vec3(4.));
	w/=max(dot(w,vec3(1.)),.001);
	vec3 stone=texture(stone_d,p.zy).rgb*w.x+texture(stone_d,p.xz).rgb*w.y+texture(stone_d,p.xy).rgb*w.z;
	vec2 uv=local_chart(p,axis);
	float shade=dot(stone,vec3(.32,.51,.17));
	float film=1.-smoothstep(.045,.099,pebble.y+.068*(shade-.15));
	float tide=1.-smoothstep(.061,.218,pebble.y+.124*(shade-.24));
	float damp=.66*film+.34*tide;
	vec3 mineral=mix(vec3(shade)*tint*6.1,stone,.74+.19*smoothstep(-.1,.83,axis.y));
	// Small quartz deposits, angular cleavage and yellow-green tide stains.
	vec3 bed=pebble*.47;
	bed.y+=.07*bed.x-.123*bed.z;
	vec3 seam=texture(vein,bed.zy).rgb*w.x+texture(vein,bed.xz).rgb*w.y+texture(vein,bed.xy).rgb*w.z;
	float relief=texture(vein_h,bed.zy).r*w.x+texture(vein_h,bed.xz).r*w.y+texture(vein_h,bed.xy).r*w.z;
	float fracture=1.-smoothstep(.16,.47,relief);
	float silica=smoothstep(.31,.71,seam.g)*smoothstep(.41,.72,relief);
	vec3 exposed=mineral*(.69+.79*seam+.25*relief);
	exposed=mix(exposed,vec3(.346,.327,.304),silica*.49)*(1.-fracture*.43);
	vec3 algae=vec3(.044,.067,.021)*(.36+2.41*shade);
	exposed=mix(exposed,algae,(tide-film*.79)*smoothstep(.1,.26,shade)*.57);
	ALBEDO=exposed*(1.-damp*.43);
	AO=mix(.49,1.,smoothstep(-.025,.21,pebble.y));
	AO_LIGHT_AFFECT=.41;
	NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(stone_n,uv).rg,.96-.51*film);
	NORMAL=bump_dd(VERTEX,NORMAL,relief-fracture*.32,.017*(1.-.45*film));
	ROUGHNESS=filtered_roughness(mix(texture(stone_r,uv).r,.175,damp),NORMAL);
	SPECULAR=.28+damp*.16;
}
