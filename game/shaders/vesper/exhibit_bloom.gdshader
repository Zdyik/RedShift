shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/air_weather.gdshaderinc"
#include "res://shaders/vesper/exhibit_motion.gdshaderinc"
varying flat vec3 energy;
varying vec2 radial;
varying flat float pin;

void vertex(){
	float t=air_seconds(TIME)+delay;
	// Stratified samples are attached to the moving parts. Larger, weaker
	// kernels expose the air around them. A minority drift in the crosswind.
	float seed=UV2.x;
	float cycle=fract(t*(.43+.37*seed)+UV2.y);
	float time_on=sin(cycle*PI);
	float drift=smoothstep(.69,.99,seed)*cycle;
	vec3 p=VERTEX;
	vec3 rest;
	vec3 n=vec3(0.,1.,0.);
	pose_at(p,n,rest,t-.105*drift,int(round(UV.y*32.)),UV.x);
	float arrival=fract(t/6.-p.y*.76+.5)-.5;
	float pulse=exp2(-abs(arrival)*14.);
	float source=.65+.35*sin(p.y*11.+p.x*6.+t*.88+delay);
	p.y+=.018*sin(t*1.04719755);
	p.y+=.031*cycle*drift;
	vec4 eye=MODELVIEW_MATRIX*vec4(p,1.);
	// Use world wind, independent of the bearing of this display.
	vec2 flow=planet_wind.xy*(.24+.1*sin(t*1.7+seed*31.));
	eye.xyz+=mat3(VIEW_MATRIX)*vec3(flow.x,0.,flow.y)*drift;
	float d=length(eye.xyz);
	float scale=length(MODEL_MATRIX[0].xyz);
	float metres_per_pixel=2.*abs(eye.z)/(VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]);
	float fade=smoothstep(5.,24.,d)*(1.-smoothstep(230.,479.,d));
	float size=scale*mix(.004,.014,UV2.y);
	float fog=step(seed,.38);
	size*=1.+fog*7.;
	float radius=max(2.1*metres_per_pixel,size);
	float coverage=size/radius;
	int corner=VERTEX_ID%3;
	radial=corner==0?vec2(-1.732,-1.):(corner==1?vec2(1.732,-1.):vec2(0.,2.));
	eye.xy+=radial*radius;
	POSITION=PROJECTION_MATRIX*eye;
	pin=(.043+.47*seed*seed)*(1.-fog);
	float strength=fade*coverage*coverage*source*(.28+1.25*pulse)*time_on*time_on;
	float extinction=atmospheric_transmission(d);
	vec3 colour=mix(ink,vec3(1.),.11*seed);
	float mist=.67+.39*air_weather.w+.33*planet_weather.x;
	float calibration=channel==0?.39:(channel==4?.66:1.);
	energy=colour*strength*extinction*mix(.86,.19,fog)*mist*calibration;
}

void fragment(){
	float r2=dot(radial,radial);
	float lobe=exp2(-6.5*r2);
	float spot=exp2(-58.*r2);
	ALBEDO=energy;
	ALPHA=.072*lobe+pin*spot;
}
