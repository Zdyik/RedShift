shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/water_field.gdshaderinc"
#include "gorge.gdshaderinc"
uniform sampler2D trajectories : filter_linear, repeat_disable;
varying float shape;
varying flat float seed;

void vertex(){
	float id=float(INSTANCE_ID);
	float tick=TIME/3.15+hash12(vec2(id,3.67));
	float age=fract(tick);
	vec4 path=textureLod(trajectories,(vec2(age*63.,id)+.5)/vec2(64.,512.),0.);
	vec3 rnd=hash33(vec3(id,VERTEX.y,floor(tick)));
	vec2 dir=normalize(path.zw+vec2(.0001,.0));
	vec2 cross_flow=vec2(dir.y,-dir.x);
	float swirl=sin(4.76*TIME+TAU*rnd.z);
	float growth=smoothstep(.0,.082,age)*(1.-smoothstep(.69,1.,age));
	float scale=(.004+.014*rnd.y*rnd.y)*(.87+.19*swirl)*growth;
	vec2 q=path.xy+cross_flow*((rnd.x-.5)*.155+.016*swirl+VERTEX.x*scale)
		+dir*((rnd.z-.5)*.28+VERTEX.z*scale*1.38);
	vec4 flow=chute_sample(q);
	vec2 pos=ACROSS*q.x+DOWNSTREAM*q.y;
	float level=chute_height(q,TIME,flow)+wake_height(pos+RAPID_CENTER);
	VERTEX=vec3(pos.x,level+.011,pos.y);
	NORMAL=vec3(.0,1.,.0);
	shape=growth*(.43+.36*rnd.y)*chute_weight(q);
	seed=rnd.x*21.;
}

void fragment(){
	float cells=vnoise2(UV*6.+seed);
	float rim=length(UV)+.44*(cells-.5);
	ALBEDO=vec3(.52,.65,.66)*(.72+.42*cells);
	ALPHA=shape*(1.-smoothstep(.46,.93,rim))*(.37+.63*smoothstep(.22,.58,rim));
	ROUGHNESS=.33;
	SPECULAR=.21;
}
