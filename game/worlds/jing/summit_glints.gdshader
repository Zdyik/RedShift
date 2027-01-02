shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/air_field.gdshaderinc"

uniform int hour=0;
varying flat vec3 radiance;
varying flat int role;

void vertex(){
	vec4 data=INSTANCE_CUSTOM;
	role=int(data.x+.5);
	float s=data.y;
	float t=data.z;
	float radius=data.w;
	float life=1.;
	float clock=TIME;
	vec3 offset=vec3(0.);
	float dusk=hour==2?1.:hour==1?.69:hour==3?.47:.26;
	vec3 tint=vec3(1.,.796,.41);
	float pulse=.53+.42*sin(clock*(1.73+.57*s)+26.*t+33.*s);
	float strength=.69+.33*dusk;
	float range_m=104.;
	if(role==0 || role==5){
		// A slowly unwinding spiral with a different rate at each radius.
		float u=fract(clock*(.083+.027*s)+t);
		float a=6.283185*(2.11*u+s)+clock*.38;
		vec2 side=vec2(cos(a),sin(a));
		life=smoothstep(.0,.17,u)*(1.-smoothstep(.7,1.,u));
		if(role==5){
			float width=data.w*(.053+.062*s+.014*sin(a));
			offset=vec3(side.x*width,(.03+u*.94)*data.w,side.y*width);
			radius=(.006+.011*s)*data.w;
			range_m=520.;
		}else{
			vec2 radial=side*(.3+.44*s+(4.39+1.48*s)*pow(1.-u,3.));
			offset=vec3(radial.x,.29+u*(6.1+2.9*s),radial.y);
		}
		tint=mix(vec3(.62,.78,1.),vec3(1.,.82,.49),smoothstep(.68,.93,s));
		strength*=(.13+.56*pulse*pulse)*(.56+.44*dusk);
	}else if(role==1 || role==2){
		float u=fract(clock*(.153+.076*s)+t);
		life=smoothstep(.0,.23,u)*(1.-smoothstep(.62,1.,u));
		vec3 breeze=air_wind(MODEL_MATRIX[3].xz,clock-s,0.);
		float a=u*7.3+t*5.8;
		offset=vec3(breeze.x,.0,breeze.y)*u*1.74+vec3(cos(a),0.,sin(a))*.51;
		offset.y=role==2?u*(3.8+2.1*s):u*(1.02+1.56*s)+.31*sin(3.*a);
		if(role==2)tint=vec3(1.49,.62,.136);
		else tint=mix(vec3(.96,.47,.58),vec3(1.,.861,.44),s);
		strength*=.43+pulse;
	}else if(role==3){
		// Short six-point stars sit just outside the bronze beads. Shift
		// toward the viewer by less than their radius for true occlusion.
		radius=data.w*(.64+.061*pulse);
		offset=(INV_VIEW_MATRIX*vec4(normalize(-MODELVIEW_MATRIX[3].xyz)*.39,0.)).xyz;
		range_m=465.;
		strength=(.41+.316*dusk)*(.68+.397*pulse);
	}else{
		// Match the four inclinations of the bronze sighting rings.
		float u=s;
		float theta=6.283185*(clock*(.031+.018*t)-u+t*1.31);
		float r=data.w+.105*sin(theta*9.+t*20.);
		offset=mat3(MODEL_MATRIX)*vec3(cos(theta)*r,.06*sin(theta*5.),sin(theta)*r);
		float wake=exp(-u*12.);
		radius=.072+.914*wake;
		range_m=365.;
		tint=mix(vec3(1.27,.777,.236),vec3(.411,.739,1.),smoothstep(.7,1.,t));
		strength=(.47+.48*dusk)*(.17+.9*wake);
	}
	vec4 view=MODELVIEW_MATRIX[3]+VIEW_MATRIX*vec4(offset,0.);
	float d=-view.z;
	float fade=smoothstep(.31,1.76,d)*(1.-smoothstep(.68*range_m,range_m,d));
	float coverage=clamp(radius/(.007*max(1.,d)),.0,1.);
	float extent=max(radius,.007*d);
	view.xy+=VERTEX.xy*extent;
	VERTEX=view.xyz;
	MODELVIEW_MATRIX=mat4(1.);
	radiance=tint*strength*fade*life*coverage*(1.-planet_weather.x*.64);
}
void fragment(){
	vec2 q=UV*2.-1.;
	float d=dot(q,q);
	if(d>=1.)discard;
	float bloom=7.4*exp(-204.*d)+.68*exp(-29.*d)+.093*exp(-3.6*d);
	if(role==0 || role==5){
		bloom=4.5*exp(-460.*q.x*q.x-29.*q.y*q.y)+.18*exp(-14.*d);
	}
	if(role==3){
		vec2 a=abs(q);
		float arms=exp(-59.*a.x)+exp(-59.*abs(.5*q.x+.866*q.y))+exp(-59.*abs(.5*q.x-.866*q.y));
		bloom=.14*exp(-3.27*d)+.53*exp(-24.*d)+arms*exp(-3.5*d)*.62;
	}
	ALBEDO=radiance*bloom;
	ALPHA=1.-smoothstep(.62,1.,d);
}
