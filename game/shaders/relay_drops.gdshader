// Starts at the event cell on the actual market facet. Work backwards from
// the impact so that wind and camera motion cannot detach the splash.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_shelter.gdshaderinc"
#include "res://shaders/rain_events.gdshaderinc"
uniform vec3 eye_polar;
varying flat vec3 radiance;
varying flat float rebound;
void vertex(){
	int id=INSTANCE_ID;
	int width=id<484 ? 22 : 12;
	int bead=id<484 ? 0 : 1+(id-484)/144;
	vec2 cell=floor(vec2(eye_polar.x*3810.,eye_polar.z)*RAIN_GRID)
		+vec2(float(id%width),float(((id<484?id:id-484)/width)%width))-float(width/2);
	vec4 hit=rain_event(cell,TIME,true);
	vec2 q=(cell+hit.xy)/RAIN_GRID;
	float phi=q.x/3810.;
	const float pitch=.0261799388;
	float r=3809.8/cos(phi-round(phi/pitch)*pitch);
	float da=phi-eye_polar.x;
	vec3 v=vec3(r*sin(da),eye_polar.y-r*cos(da),q.y-eye_polar.z);
	float t=hit.z;
	float e=hit.w;
	float exposure=1.-market_extent(q)*smoothstep(.09,.69,market_roof(q,0.).g);
	float distance_m=length(v);
	exposure*=1.-smoothstep(4.5,6.55,distance_m);
	float bulb=vnoise2(q*.135);
	vec3 speed;
	rebound=step(0.,t);
	if(t<0.){
		speed=vec3(.062+.031*sin(TIME*.91+q.y*.22),-1.,-.022)*(5.7+3.6*e);
		v+=speed*t;
		exposure*=float(bead==0)*smoothstep(-.66,-.34,t);
	}else{
		float spin=hit.y*31.+float(bead)*2.39;
		float up=e*(.91+.12*cos(spin));
		speed=vec3(.56*sin(spin),up-9.81*t,.56*cos(spin));
		float lift=t*(up-4.905*t);
		v+=vec3(speed.x*t,lift,speed.z*t);
		exposure*=smoothstep(.0,.008,lift)*(1.-smoothstep(2.6,3.92,distance_m));
	}
	vec3 centre=mat3(MODELVIEW_MATRIX)*v;
	vec2 line=(mat3(MODELVIEW_MATRIX)*speed).xy;
	float projected=length(line);
	vec2 axis=projected>.0001?line/projected:vec2(0.,-1.);
	float diameter=mix(.0035+.002*e+.00086*distance_m,.006+.006*e,rebound);
	centre.xy+=axis*VERTEX.y*(diameter+projected*.015)+vec2(axis.y,-axis.x)*VERTEX.x*diameter;
	POSITION=PROJECTION_MATRIX*vec4(centre,1.);
	radiance=mix(vec3(.54,.79,1.),vec3(1.,.62,.43),bulb)*exposure*e
		*mix(.28,.62,rebound)*smoothstep(.32,1.4,distance_m);
}
void fragment(){
	float radial=1.-smoothstep(.04,.5,abs(UV.x-.5));
	float head=smoothstep(.04,.19,UV.y)*(1.-smoothstep(.2,.95,UV.y));
	float drop=1.-smoothstep(.11,.49,length(UV-.5));
	ALBEDO=radiance*radial*mix(head,drop,rebound);
}
