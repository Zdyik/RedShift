shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://shaders/planet_weather.gdshaderinc"

// Exposure of a moving droplet or a cooling steel particle. The length
// collapses to a point when the particle approaches the camera head-on.
varying flat vec3 light;
varying flat float hot;
void vertex(){
	hot=COLOR.r;
	float phase=INSTANCE_CUSTOM.w;
	float seed=COLOR.g;
	vec3 p=MODELVIEW_MATRIX[3].xyz;
	vec3 velocity=mat3(MODELVIEW_MATRIX)*INSTANCE_CUSTOM.xyz;
	vec2 motion=velocity.xy-velocity.z*p.xy/min(-.1,p.z);
	float speed=length(motion);
	vec2 axis=speed<.001 ? vec2(1.,0.) : motion/speed;
	float width=.004+.006*seed+.004*hot;
	float radius=max(width,min(15.,abs(p.z))*.00165);
	float half_length=radius+speed*mix(.005,.011,hot);
	float fade=1.-smoothstep(.12,1.,phase);
	float wet=clamp(.84*planet_weather.y+.46*planet_weather.x,0.,1.);
	vec3 water=vec3(.31,.56,.76)*wet*(.3+.7*seed);
	vec3 fire=mix(vec3(5.,1.85,.44),vec3(1.4,.17,.025),phase);
	light=mix(water,fire,hot)*fade*width/radius*smoothstep(.2,1.,-p.z);
	p.xy+=VERTEX.x*axis*half_length+VERTEX.y*vec2(-axis.y,axis.x)*radius;
	VERTEX=p;
	NORMAL=vec3(0.,0.,1.);
}

void fragment(){
	float u=UV.x;
	float y=2.*UV.y-1.;
	float taper=smoothstep(.0,.79,u)*(1.-smoothstep(.76,1.,u));
	float body=exp2(-17.*y*y)*taper;
	float halo=exp2(-5.*y*y)*taper;
	ALBEDO=light*(body+.23*halo+hot*exp2(-66.*(u-.72)*(u-.72))*body);
	ALPHA=1.;
}
