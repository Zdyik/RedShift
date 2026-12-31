shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
#include "spring_domain.gdshaderinc"
uniform sampler2D paths : filter_linear, repeat_disable;
varying vec2 sample_key;
varying float coverage;

void vertex(){
	// Five small islands split from each trail at slightly different times.
	float i=float(INSTANCE_ID);
	float group=floor(i/5.);
	vec3 seed=hash33(vec3(group,12.8,stream.w));
	vec3 turn=hash33(vec3(i,3.4,stream.w));
	float time=TIME/1.6+seed.x;
	float t=fract(time)-.047*turn.x;
	float index=mod(group+floor(time)*133.,768.);
	vec4 trace=textureLod(paths,vec2((t*96.+.5)/96.,(index+.5)/768.),0.);
	vec2 dir=normalize(trace.zw+vec2(.00001));
	vec2 side=vec2(dir.y,-dir.x);
	float size=.004+.016*turn.z*turn.z;
	vec2 p=trace.xy+side*(turn.y-.5)*(.053+.045*t);
	p+=side*VERTEX.x*size*1.45+dir*VERTEX.y*size*(1.32+min(2.3,length(trace.zw)));
	vec4 flow=section(p);
	vec4 air=entrainment(p);
	float y=spur_height(p,flow,air,TIME)+.0031;
	vec2 xz=chart_to_site(p);
	VERTEX=vec3(xz.x,y,xz.y);
	vec3 centre=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	coverage=smoothstep(.0,.067,t)*(1.-smoothstep(.5,.96,t));
	coverage*=smoothstep(.11,.45,length(trace.zw))*smoothstep(.007,.035,flow.w)
		*(1.-smoothstep(-.35,-.11,p.y))*(1.-smoothstep(8.,19.,-centre.z));
	coverage*=.28+.55*air.x;
	sample_key=UV*vec2(3.,6.)+seed.xy*37.+turn.y*11.;
	NORMAL=vec3(.0,1.,.0);
}
void fragment(){
	vec2 v=2.*UV-1.;
	float grain=vnoise2(sample_key+.25*TIME);
	float perforated=smoothstep(.18,.62,grain);
	float fade=1.-smoothstep(.14,.92,dot(v,v)+.39*(.5-grain));
	if(coverage*fade*perforated<.018)discard;
	ALBEDO=vec3(.57,.69,.70);
	ROUGHNESS=.47;
	EMISSION=vec3(.038,.053,.059)*perforated;
	ALPHA=coverage*fade*perforated;
}
