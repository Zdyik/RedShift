shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D pile : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D threads : hint_normal,repeat_enable,filter_linear_mipmap;
varying vec2 loom;

void vertex(){
	loom=VERTEX.xz;
}

float thread_line(float d,float width,float px){
	return (1.-smoothstep(width*.47,width+px,abs(d)))*min(1.,width*1.5/px);
}

void fragment(){
	vec2 p=loom;
	float px=max(.001,length(fwidth(p)));
	vec2 edge=vec2(12.48,2.87)-abs(p-vec2(15.1,0.));
	float selvage=min(edge.x,edge.y);
	float detail=1.-smoothstep(.035,.18,px);
	float border=1.-smoothstep(.38,.412,selvage);
	float braid=thread_line(abs(selvage-.231)-.162,.018,px);
	vec2 stitch=vec2(abs(fract((p.x-10.8)/.416)-.5)*.416,abs(edge.y-.229));
	braid+=thread_line(.161-stitch.x-stitch.y,.014,px)*smoothstep(.36,.52,edge.x)*border;
	// A woven compass beneath the organ pipes. Eight meridians and
	// a graded limb repeat the brass reliefs on either side of the bar.
	vec2 compass=p-vec2(10.8,0.);
	float radius=length(compass);
	float medallion=1.-smoothstep(2.04,2.11,radius);
	float angle=atan(compass.y,compass.x+.00001);
	float step_angle=abs(fract(angle*1.27323954+.5)-.5)*.78539816;
	vec2 point=radius*vec2(cos(step_angle),sin(step_angle));
	float star=point.x*.155+point.y-.26;
	float gilt=thread_line(star,.015,px)*(1.-smoothstep(1.65,1.7,radius));
	gilt+=thread_line(abs(radius-1.921)-.146,.023,px);
	gilt+=thread_line(abs(radius-.392)-.068,.018,px);
	gilt+=thread_line(fract(angle*15.27887+.5)-.5,.061,px*8.)*thread_line(radius-1.921,.106,px);
	vec3 yarn=mix(vec3(.066,.013,.015),vec3(.018,.024,.028),max(border,medallion));
	yarn=mix(yarn,vec3(.123,.045,.022),1.-smoothstep(0.,.058,star));
	yarn=mix(yarn,vec3(.249,.123,.048),.78*clamp(gilt+braid,0.,1.));
	vec2 uv=p*1.264;
	vec3 wool=texture(pile,uv).rgb;
	float nap=vnoise2(p*vec2(.83,3.17));
	float walk=1.-smoothstep(.31,1.69,abs(p.y-.24*nap));
	float lint=clamp(wool.g*1.8-.4,-.32,.43);
	ALBEDO=yarn*(.876+.19*nap+lint*detail+.095*walk)*(1.-.21*smoothstep(25.,27.6,p.x));
	ROUGHNESS=.877-.121*walk+.074*lint;
	SPECULAR=.245;
	AO=.77+.23*smoothstep(0.,.051,selvage);
	NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(threads,uv).rg,.65*detail);
}
