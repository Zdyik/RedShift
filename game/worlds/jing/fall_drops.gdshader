shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/fall_air.gdshaderinc"

#include "spring_domain.gdshaderinc"
#include "cascade_flight.gdshaderinc"
uniform vec3 sun_axis=vec3(.811,.523,.263);
uniform vec3 sky_tint=vec3(.69,.78,.86);
uniform float daylight=1.;
varying flat vec4 shard;

void vertex(){
	float id=float(INSTANCE_ID);
	vec3 seed=hash33(vec3(id,stream.w,19.));
	float duration=sqrt(.204*min(162.,stream.x))*(1.09+.38*seed.z);
	float phase=TIME/duration+seed.y;
	float u=fract(phase);
	vec3 opening=hash33(vec3(id,stream.w+1.3,floor(phase)));
	float age=u*duration;
	float lane=2.*opening.x-1.;
	float edge=abs(lane);
	float y=(.13+.24*opening.z)*age-(4.85-1.51*seed.x)*age*age;
	float x=lane*1.19;
	vec2 jet=spill_velocity(x,stream.w,age-TIME,section(vec2(x,.0)));
	float speed=jet.y+.91*(opening.y-.5);
	float lateral=jet.x+mix(.13,.56,seed.z)*lane+.75*(opening.z-.5)+.32*sin(4.51*(age-TIME)+lane*3.15+stream.w);
	vec2 p=vec2(x*stream.y+.014,.61+spill_edge(x,stream.w))+vec2(lateral,speed)*age;
	p+=fall_drift(MODEL_MATRIX[3].xyz,mat3(MODEL_MATRIX),age,TIME)*(.97+1.28*seed.x);
	vec3 centre=(MODELVIEW_MATRIX*vec4(p.x,y,p.y,1.)).xyz;
	vec3 velocity=mat3(MODELVIEW_MATRIX)*vec3(lateral,-(9.7-3.02*seed.x)*age,speed);
	vec2 axis=normalize(velocity.xy+vec2(.00001));
	float fade=smoothstep(.19,.61,age)*(1.-smoothstep(.43,.92,-y/stream.x));
	fade*=smoothstep(.0,.06,u)*(1.-smoothstep(.83,1.,u));
	fade*=smoothstep(.72,3.,-centre.z)*(1.-smoothstep(81.,155.,-centre.z));
	vec3 toward_eye=mat3(INV_VIEW_MATRIX)*normalize(-centre);
	float solar=pow(max(.0,-dot(sun_axis,toward_eye)),5.);
	float peak=pow(.5+.5*sin(age*6.7+seed.x*47.),7.);
	float glint=(.52+.68*solar+2.78*peak)*(.47+.77*opening.z);
	// Keep a subpixel thread's total energy, even when widened to sample it.
	float r=.008+.04*seed.z*seed.z;
	float width=max(r,max(.0001,-centre.z)*.00175);
	float length_m=r+min(.26,length(velocity.xy)*.009);
	vec2 side=vec2(axis.y,-axis.x);
	centre.xy+=(side*VERTEX.x*width+axis*VERTEX.y*length_m)*min(1.,fade*14.);
	VERTEX=centre;
	MODELVIEW_MATRIX=mat4(1.);
	float clear=1.-smoothstep(.29,.97,planet_weather.z);
	shard=vec4(sky_tint*(.89+glint*daylight*(.61+1.15*clear)),fade*(.55+.45*edge)*r/width);
}
void fragment(){
	vec2 xy=UV*2.-1.;
	float mass=max(.0,1.-dot(xy,xy));
	ALBEDO=shard.rgb;
	ALPHA=shard.a*mass*(.42+.58*mass);
}
