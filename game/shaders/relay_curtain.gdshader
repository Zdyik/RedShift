shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_office.gdshaderinc"
uniform int residential=0;
varying vec3 pos;
varying vec3 face;
varying vec3 pigment;
varying flat vec4 lamp;
varying flat float variant;
varying flat int finish;
void vertex(){
	pos=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),1.,length(MODEL_MATRIX[2].xyz));
	face=NORMAL;
	pigment=COLOR.rgb;
	finish=int(CUSTOM0.w*32.+.5);
	lamp=INSTANCE_CUSTOM;
	variant=hash12(MODEL_MATRIX[3].xz*.073+MODEL_MATRIX[3].yy*.11);
}
void fragment(){
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float f=arch_fresnel(dot(NORMAL,VIEW));
	float far_=smoothstep(31.,170.,length(VERTEX));
	vec3 reflection=skylight(ray,1.18+far_*2.52);
	vec3 c=pigment*pigment;
	float gloss=.27;
	float metal=.68;
	vec3 lit=c*.1+reflection*.14*pigment;
	if(finish==6){
		float s=abs(face.x)>.57?pos.z:pos.x;
		vec2 p=vec2(s/1.83+.24,pos.y/3.8);
		vec2 slope=vec2(abs(face.x)>.57?-ray.z:-ray.x,-ray.y)*vec2(.81,.57);
		float id=variant+lamp.b*.17;
		lit=atelier(p,slope,lamp.rgb,reflection,f,id,1.-far_*.65);
		lit*=.71+.38*lamp.r;
		if(residential>0){
			vec3 cast=residential==1?vec3(1.06,.98,.82):(residential==2?vec3(.77,1.1,1.08):(residential==3?vec3(1.17,.91,.72):vec3(.82,.97,1.21)));
			float room=hash12(vec2(floor(p.x),variant*13.7));
			lit*=mix(vec3(1.),cast,.44+room*.46);
			vec2 uv=fract(p);
			float blind=step(.74,room)*smoothstep(.42+.46*variant,.46+.46*variant,uv.y);
			float slats=.68+.16*sin(uv.y*163.);
			lit=mix(lit,reflection*.29+cast*(.12+.13*lamp.r)*slats,blind*(1.-far_));
		}
		// When the detailed relief falls outside its draw range, retain
		// the building's pier spacing and its own masonry or glass colour.
		float blend=smoothstep(109.,218.,length(VERTEX));
		if(lamp.a>0. && blend>.0){
			float style=lamp.a-1.;
			vec3 shell=style<.5?vec3(.037,.044,.054):(style<1.5?vec3(.58,.60,.58):(style<2.5?vec3(.55,.50,.42):(style<3.5?vec3(.016,.034,.072):(style<4.5?vec3(.42,.48,.53):vec3(.045,.082,.065)))));
			vec2 borders=abs(fract(p)-.5);
			float pane=1.-smoothstep(.336,.452,max(borders.x,borders.y));
			lit=mix(lit,shell*.37,blend*(1.-pane));
		}
		c=vec3(.004,.015,.028);
		gloss=.14;
		metal=.17;
	}else if(finish==1){
		lit=pigment*.59;
	}else if(finish==31){
		lit=c*.19+reflection*(.061+.1*f);
		metal=.13;
	}
	SPECULAR=.211;
	ALBEDO=c;
	EMISSION=lit;
	METALLIC=metal;
	ROUGHNESS=gloss;
}
