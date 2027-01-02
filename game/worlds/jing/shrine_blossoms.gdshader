shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/air_field.gdshaderinc"
uniform int hour=0;
varying flat int kind;
varying vec3 petal;

void vertex(){
	kind=int(round(CUSTOM0.w*32.));
	petal=pow(COLOR.rgb,vec3(2.2));
	if(kind==3){
		// Buoyant air carries petals upward in short spirals. Each one
		// passes through the ground or fades into the canopy as it loops.
		vec2 seed=fract(UV2*vec2(.7167,.8399));
		float t=fract(TIME*(.073+.052*seed.x)+seed.y);
		vec3 flow=air_wind(MODEL_MATRIX[3].xz+UV2,TIME,0.);
		float lift=smoothstep(.0,.28,t)*(1.-smoothstep(.62,1.,t));
		float size=smoothstep(.0,.072,t)*(1.-smoothstep(.79,.994,t));
		float a=t*(.52+.62*seed.x);
		float tilt=TIME*3.4+seed.x*5.+flow.z;
		mat2 tumble=mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)));
		mat2 spin=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xz-=UV2;
		VERTEX*=size;
		VERTEX.xy=tumble*VERTEX.xy;
		NORMAL.xy=tumble*NORMAL.xy;
		VERTEX.xz=spin*(UV2+VERTEX.xz)+flow.xy*(.27+1.39*lift);
		VERTEX.y+=10.5*t-.52+lift*(.69*flow.z+.36*sin(a*39.+seed.y*6.));
		NORMAL.xz=spin*NORMAL.xz;
	}else{
		float seed=INSTANCE_CUSTOM.y*5.67;
		float bend=smoothstep(.0,3.4,length(VERTEX));
		vec3 flow=air_wind(MODEL_MATRIX[3].xz,TIME-bend*.39,0.);
		vec3 current=vec3(flow.x,.0,flow.y);
		vec3 push=transpose(MODEL_NORMAL_MATRIX)*current;
		float beat=sin(TIME*2.29+seed-bend*1.94);
		VERTEX+=bend*(push*.241+vec3(0.,.059*beat,.0));
		petal*=mix(vec3(.83,.63,.73),vec3(1.06,1.08,.92),INSTANCE_CUSTOM.z);
	}
}
void fragment(){
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	vec3 albedo=petal;
	if(kind==1||kind==3){
		float vein=.07*sin(29.*UV.x+3.5*cos(11.*UV.y));
		albedo*=mix(vec3(.74,.24,.31),vec3(1.,.99,.94),smoothstep(.0,.69,UV.y))*(.98+vein);
		BACKLIGHT=albedo*vec3(.75,.36,.29);
		EMISSION=albedo*(hour==2?.103:hour==1?.22:.178);
	}
	ALBEDO=albedo;
	ROUGHNESS=.756;
}
