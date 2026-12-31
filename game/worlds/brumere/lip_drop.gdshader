shader_type spatial;
render_mode depth_draw_never, specular_schlick_ggx;
#include "swell.gdshaderinc"
#include "lamp_flow.gdshaderinc"
varying float coverage;

void vertex(){
	vec3 at=MODEL_MATRIX[3].xyz;
	vec2 p=mod(at.xz,512.)-mod(jetty,512.);
	float size=length(MODEL_MATRIX[0].xyz);
	if(at.y>2.){
		vec2 age=arrival_clock(p,TIME);
		float start=age.y-sqrt(SHED_HEIGHT/4.905);
		float air=max(.0,age.x-start);
		float tail=smoothstep(start-.13,start,age.x)*(1.-smoothstep(.0,.044,air));
		float growth=smoothstep(.0,start,age.x);
		float stretch=1.+1.26*tail;
		vec3 axis=vec3(inversesqrt(stretch),stretch,inversesqrt(stretch));
		NORMAL=normalize(NORMAL/axis);
		VERTEX*=axis*growth;
		VERTEX.y-=growth*(.83+tail)+4.905*air*air/size;
		coverage=(1.-smoothstep(5.3,7.7,distance(at,CAMERA_POSITION_WORLD)))*growth;
	}else{
		vec4 seed=INSTANCE_CUSTOM;
		float period=1.13+seed.y*2.63;
		float elapsed=mod(TIME+period*seed.z+.083*p.y,period);
		float air=max(.0,elapsed-period+.39);
		// Sample the wave that supplied the pendant, holding its volume
		// fixed throughout the fall. At low tide most pores remain pinned.
		float t=TIME-air;
		float sea=smoothstep(22900.,23900.,jetty.y+p.y);
		float source=swell_height(p,t-.36,1.,sea)+pile_runup(p,t-.36);
		float wet=smoothstep(.018,.29,source);
		float release=step(seed.x,.23+.75*wet);
		float grow=smoothstep(.0,period-.39,elapsed);
		float radius=mix(.38,1.17,grow)*(.76+.55*wet);
		float hang=smoothstep(period-.54,period-.39,elapsed)*release;
		float tail=hang*(1.-smoothstep(.0,.041,air));
		// Drop extension conserves volume until the neck lets go. A little
		// wobble remains after separation. Airborne distance uses g in m/s^2.
		float stretch=1.+tail*1.08+hang*.19*sin(air*94.)*exp(-air*6.);
		float neck=1.-tail*.33*VERTEX.y;
		vec3 axis=vec3(neck/sqrt(stretch),stretch,neck/sqrt(stretch));
		NORMAL=normalize(NORMAL/axis);
		VERTEX*=axis*radius;
		VERTEX.y-=radius*(.81+.86*tail)+release*4.905*air*air/size;
		VERTEX.xz+=tide*release*air*.046/size;
		coverage=1.-smoothstep(3.1,6.4,distance(at,CAMERA_POSITION_WORLD));
		coverage*=smoothstep(.0,.13,elapsed)*(1.-(1.-release)*smoothstep(period-.21,period,elapsed));
	}
}

void fragment(){
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float sky=smoothstep(-.095,.27,ray.y)*(1.-smoothstep(.28,.74,ray.y));
	float edge=pow(clamp(1.-dot(NORMAL,VIEW),.0,1.),3.);
	float focus=pow(max(.0,-(mat3(INV_VIEW_MATRIX)*NORMAL).y),6.);
	ALBEDO=vec3(.061,.096,.11);
	EMISSION=vec3(.64,.83,1.)*(sky*.37+.32*focus+.06*edge);
	SPECULAR=.36;
	ROUGHNESS=.09;
	ALPHA=coverage*(.52+.39*max(edge,sky));
}
