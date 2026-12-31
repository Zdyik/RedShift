// Cedar Rise garden stream. Local z runs bank to bank, x along the park.
shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/channel_surface.gdshaderinc"
uniform float flow=.84;
uniform float lit=0.;
uniform sampler2D bank_profile : hint_default_black, filter_linear, repeat_disable;
varying vec3 point;
varying vec3 up;
varying vec2 course;
varying float cross_section;
// The black channel is a sheer, unobstructed edge. Each row covers 64 m.
vec2 bank_at(float x,float side){
	float i=(x+720.)*64.;
	float row=floor(i/4096.)+(side<0.?24.:0.);
	return textureLod(bank_profile,vec2(mod(i,4096.)+.5,row+.5)/vec2(4096.,48.),0.).rg*vec2(1.6,1.);
}
void vertex(){
	vec3 eye=(inverse(MODEL_MATRIX)*INV_VIEW_MATRIX[3]).xyz;
	float x=sheet_coordinate(round(VERTEX.x*512.),eye,3760.,true);
	float z=462.+14.*sin(.017*x)+5.*sin(.043*x);
	float width=2.4+.9*sin(x*.031+1.)+.5*sin(x*.083);
	cross_section=VERTEX.z;
	course=vec2(x,z+cross_section*width);
	vec3 gravity;
	point=deck_position(x,course.y,3760.,.16,gravity);
	up=gravity;
	NORMAL=gravity;
	float ripple=swell(course-vec2(flow*TIME,0.),TIME).x;
	float delta=1.16*ripple+1.32*wake_height(point.xz);
	VERTEX=point+gravity*delta*smoothstep(.0,.21,(1.-abs(cross_section))*width);
}
void fragment(){
	float x=course.x;
	float width=2.4+.9*sin(x*.031+1.)+.5*sin(x*.083);
	float path=volume_x(x);
	float shore=(1.-abs(cross_section))*width;
	float pixel=length(fwidth(course));
	float near=1.-smoothstep(.017,.083,pixel);
	float side=sign(cross_section);
	vec2 stone=bank_at(x,side);
	float upstream=bank_at(x-.116,side).r;
	float downstream=bank_at(x+.116,side).r;
	float gap=shore-stone.x;
	float bank=1.-smoothstep(.04,1.2,gap);
	float press=near*smoothstep(.01,.23,downstream-upstream)*bank;
	float lee=near*smoothstep(.01,.29,upstream-downstream)*bank;
	float run=flow*TIME;
	// Streamline labels bend around the scalloped shingle and spread
	// into the current again. The same volume passes every cross section.
	float stones=side*(.44*stone.x+.31*upstream+.25*downstream);
	float swirl=sin(4.4*path-3.79*TIME+cross_section*4.);
	float y=cross_section+(.41*bank*bank*stones+(.033*(bank+.18)+.046*lee)*swirl)/width;
	float braid=vnoise2(vec2(path-run,16.*y)+.32*swirl);
	float eddy=vnoise2(vec2(2.3*(path-.53*run),27.*y));
	float white=drift_fleck(path,y,2.4,run,pixel,24.);
	white+=drift_fleck(path+.64,y,2.4,run,pixel,12.)*.67;
	float trail=smoothstep(.57,.86,braid)*.28+smoothstep(.52,.84,eddy)*(.13*bank+.31*lee);
	float froth=near*(white*(.74-.32*bank)+trail*.48)*smoothstep(.0,.18,gap);
	float depth=mix(.47,.055,bank)+.038*(vnoise2(course*2.)-.5);
	vec3 n,body,shine;
	float rough;
	channel_light(point,normalize(up),course,vec2(flow,0.),depth,gap,froth,
		1.16,TIME,VIEW,VIEW_MATRIX*MODEL_MATRIX,true,n,body,shine,rough);
	// Wet crevices occlude the sky. A shallow upturned lip leads the
	// flow around stones and the sheltered side carries the return eddy.
	float edge=(1.-smoothstep(.0,.24+.31*stone.y,gap))*near;
	float lip=exp(-max(gap,.0)*28.)*near;
	vec3 tilt=mat3(VIEW_MATRIX*MODEL_MATRIX)*vec3(up.y*(press-lee),-up.x*(press-lee),side*(.39*lee*swirl+.72*lip));
	n=normalize(n-tilt*.094);
	body*=1.-.28*edge;
	shine*=1.-.58*edge;
	rough+=.061*edge;
	ALBEDO=body;
	EMISSION=shine+vec3(.003,.011,.005)*lit;
	ROUGHNESS=rough;
	NORMAL=n;
	SPECULAR=.36;
}
