shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/fall_air.gdshaderinc"
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform float night=0.;
varying flat vec4 parcel;
varying flat vec3 solar;

void vertex(){
	// Coarse droplets keep falling. The smallest are entrained into the
	// crosswind, stretching the lower cloud onto the neighbouring islands.
	float drop=INSTANCE_CUSTOM.x;
	float reach=INSTANCE_CUSTOM.y;
	vec3 seed=hash33(vec3(float(INSTANCE_ID),INSTANCE_CUSTOM.z,15.22));
	float t=fract(TIME/(5.7+3.2*seed.x)+seed.y);
	float weight=smoothstep(.0,.24,t)*(1.-smoothstep(.52,1.,t));
	float depth=drop*(.203+.43*seed.z+.27*t-.095*t*t);
	float age=sqrt(depth*.204);
	float radius=(8.1+17.1*t+seed.z*7.2)*sqrt(reach);
	mat3 frame=mat3(MODEL_MATRIX);
	vec2 plume=fall_drift(MODEL_MATRIX[3].xyz,frame,age,TIME);
	vec2 gust=air_wind(MODEL_MATRIX[3].xz,TIME-1.3*t,0.).xy;
	vec3 shift=vec3(gust.x,.0,gust.y)*t*(5.5+9.5*t);
	vec3 local=vec3((seed.x-.5)*(5.+17.*t),-depth,.61+3.7*reach*age);
	local.xz+=plume*(1.+t*.81);
	vec4 view=MODELVIEW_MATRIX*vec4(local,1.)+VIEW_MATRIX*vec4(shift,0.);
	weight*=smoothstep(3.,21.,-view.z)*(1.-smoothstep(790.,1120.,-view.z));
	// Stretch the plume in the projected direction of the horizontal
	// wind and buoyant return instead of aligning it with the horizon.
	vec2 wind=(VIEW_MATRIX*vec4(gust.x,.07+.18*t,gust.y,0.)).xy;
	// Stretch along an unoriented axis. At a head-on angle the quad
	// rounds out, without a sudden half-turn of its procedural texture.
	float stretch=.19+.48*t+.38*length(wind);
	vec2 drift=wind*dot(wind,VERTEX.xy)*stretch/(.041+dot(wind,wind));
	view.xy+=(VERTEX.xy*.72+drift)*radius*min(1.,weight*24.);
	VERTEX=view.xyz;
	MODELVIEW_MATRIX=mat4(1.);
	parcel=vec4(weight,radius,seed.x,seed.z);
	// Night is the same four-stop illumination value as the bridge lamps.
	solar=night<.08 ? vec3(.811,.523,.263) : night<.42 ? vec3(.769,.183,-.645) : vec3(-.785,.183,-.592);
}

void fragment(){
	vec2 q=UV*2.-1.;
	float r=dot(q,q);
	if(r>=1. || parcel.x<.003)discard;
	vec2 drift=vec2(-.118,.053)*TIME;
	float billow=fbm2(q*vec2(3.1,2.24)+drift+parcel.zw*44.1,3);
	float depth=textureLod(depth_map,SCREEN_UV,.0).r;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float free_air=smoothstep(.0,parcel.y*.21,VERTEX.z-back.z/max(.000001,back.w));
	float scatter=pow(1.-r,1.82)*smoothstep(.17,.83,billow);
	vec3 sun=mix(vec3(.614,.739,.81),vec3(.849,.554,.354),smoothstep(.14,.64,night));
	float toward=dot(mat3(INV_VIEW_MATRIX)*VIEW,solar);
	float light=(1.-smoothstep(.65,1.,night))*(1.-smoothstep(.23,.94,planet_weather.z));
	vec3 glint=fall_bow(toward)*light*.48;
	vec3 air=sun*(.87+.31*billow+pow(max(.0,-toward),5.)*.89*light);
	ALBEDO=mix(air,vec3(.036,.065,.11),smoothstep(.65,1.,night))+glint+.32*planet_weather.w;
	ALPHA=(.21+.19*parcel.w)*parcel.x*scatter*free_air;
}
