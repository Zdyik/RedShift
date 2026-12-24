// Traffic that flies itself. Each ship's place is worked out from the clock in the vertex stage, so a lane of
// fifty costs one draw and no script time. INSTANCE_CUSTOM: place in the lane, pace, slot, seed.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_prop.gdshaderinc"
#include "res://shaders/relay_lane.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
varying flat vec3 livery;
void vertex(){
	vec4 me=INSTANCE_CUSTOM;
	PROP_PAINT(me.w);
	prop_motion(kind,CUSTOM0.z,VERTEX,NORMAL,UV2,seed);
	// Company colours: ten lines call at Kessari.
	float h=fract(me.w*10.);
	livery=mix(vec3(.85),.55+.45*cos(6.283*(floor(me.w*10.)*.1+vec3(.02,.36,.62))),.75)*(.55+.4*h);
	vec3 p;
	vec3 dir;
	vec3 up;
	float show=fly(me,TIME,p,dir,up);
	vec3 z=-dir;
	vec3 x=normalize(cross(up,z));
	mat3 m=mat3(x,cross(z,x),z);
	VERTEX=p+m*(VERTEX*size)*show;
	NORMAL=m*NORMAL;
}
void fragment(){
	Finish f=prop_finish(UV,UV2,clamp(dot(NORMAL,VIEW),0.,1.),livery,1.);
	ALBEDO=f.albedo;
	ROUGHNESS=f.rough;
	METALLIC=f.metal;
	EMISSION=f.glow;
	SPECULAR=.45;

	vec2 scan_uv=UV*.47;
	float response=clamp(kind==0 ? .78 : 0.,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_02_d,scan_uv).g-0.064;
	ALBEDO*=1.+response*clamp(variation*3.2,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_02_n,scan_uv).rg,response*.31);
	float micro_r=texture(metal_plate_02_r,scan_uv).r-0.661;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.42*micro_r,NORMAL);
}
