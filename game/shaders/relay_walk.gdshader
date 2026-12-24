shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_prop.gdshaderinc"
#include "res://shaders/relay_walk.gdshaderinc"
uniform float air = 0.;
uniform float bob = .035;
varying flat vec3 coat;
void vertex(){
	vec4 me=INSTANCE_CUSTOM;
	mine=me;
	PROP_PAINT(me.w);
	float pace=abs(me.z);
	float step_=TIME*pace*4.4+me.w*60.;
	if(kind>=25 && kind<=28){
		// Limbs: UV2 holds the height of the joint and how far it swings.
		float side=(kind==25 || kind==28)?1.:-1.;
		float a=pace>0.?sin(step_)*side*UV2.y*min(pace*.8,1.):.03*sin(TIME*.9+me.w*30.)*side;
		float reach=clamp((UV2.x-VERTEX.y)/max(UV2.x,.1),0.,1.);
		if(kind<=26 && pace>0.) a+=max(0.,cos(step_)*side)*.35*reach*reach;   // the knee
		VERTEX=spin(VERTEX,vec2(UV2.x,0.),a,3);
		NORMAL=spin(NORMAL,vec2(0.),a,3);
	} else prop_motion(kind,CUSTOM0.z*step(.01,pace),VERTEX,NORMAL,UV2,seed);
	VERTEX.y+=pace>0.?abs(cos(step_))*bob:.008*sin(TIME*1.3+me.w*50.)*VERTEX.y;
	vec3 fore;
	vec3 up;
	vec3 at_=ring_place(me,TIME,fore,up);
	vec3 right=cross(fore,up);
	mat3 m=mat3(right,up,-fore);
	float tall=.92+.16*fract(me.w*13.7);
	vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	vec3 to=eye-at_;
	to-=up*dot(to,up);
	float show=hide<=0.?1.:smoothstep(hide*.7,hide,length(to));
	VERTEX=at_+m*(VERTEX*tall)*show;
	NORMAL=m*NORMAL;
	// Coats: mostly dark and practical, one in five wants to be seen.
	float h=fract(me.w*7.31);
	vec3 plain=mix(vec3(.23,.26,.31),vec3(.46,.41,.35),fract(me.w*3.77));
	vec3 loud=mix(vec3(.40),.5+.42*cos(6.283*(fract(me.w*5.13)+vec3(0.,.33,.67))),.45);
	coat=h<.8?plain*(.7+.8*fract(me.w*11.9)):loud*.85;
}
void fragment(){
	Finish f=prop_finish(UV,UV2,clamp(dot(NORMAL,VIEW),0.,1.),coat,1.);
	ALBEDO=f.albedo;
	ROUGHNESS=f.rough;
	METALLIC=f.metal;
	EMISSION=f.glow;
	SPECULAR=.4;
	if(air>0.) EMISSION+=f.albedo*vec3(.20,.16,.34)*.5*air;
	if(air>0.){
		vec3 w=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float thick=air_thick(length(VERTEX))*air;
		EMISSION=mix(EMISSION,air_tint(3.,w.x),thick);
		ALBEDO*=1.-thick;
	}
}
