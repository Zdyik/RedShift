#include "res://shaders/planet_weather.gdshaderinc"
// Fit the walking line, leaf guard and overflow sumps to the *edge* of a
// real cassette. A shift of the tower above never moves the drain below.
void rain_walk(vec2 border,float pixel,vec3 vertex,vec3 eye,inout vec3 normal,
		inout vec3 base,inout vec3 reflected,inout float rough,
		inout float metal,inout float ao){
	bool turns=border.x<border.y;
	float offset=min(border.x,border.y);
	float run=turns?meters.y:meters.x;
	float width=turns?span.y:span.x;
	float aa=max(.0008,pixel);
	float sharp=1.-smoothstep(.047,.197,aa);
	vec2 uv=meters*.306+part*3.51;
	vec3 mineral=texture(plinth_stone,uv).rgb;
	float sand=texture(masonry_ao,uv).r;
	float abrasion=texture(scuffs,uv*2.17).r;
	float wet_noise=.63*vnoise2(meters*vec2(.65,.379)+part*78.)+
			.37*vnoise2(meters*1.72+seed)+.23*(abrasion-.59);
	bool service=kind==29;
	bool garden=kind==30;
	float channel=service?.339:.31;
	float division=width/max(2.,round(width/9.6));
	float inlet=abs(fract(run/division)-.5)*division;
	float trough=line_aa(abs(offset-channel),.121,aa);
	float rim=line_aa(abs(abs(offset-channel)-.122),.022,aa);
	float well=line_aa(inlet,.411,aa)*line_aa(abs(offset-channel),.171,aa);
	float slot=line_aa(abs(fract(run*12.)-.5)/12.,.021,aa);
	float splash=exp(-abs(offset-channel)*2.04)*(.19+.76*wet_noise);
	float dark=max(trough*.57+slot*trough*.36,well*.83);
	// Passable central strip of modular pavers. Stagger the head joints.
	float lead=service?.62:1.238;
	float breadth=garden?1.11:1.542;
	float path=offset-lead;
	float lane=line_aa(abs(path-breadth*.5),breadth*.5,aa);
	vec2 size=service?vec2(1.96,.771):vec2(1.2,breadth*.5);
	vec2 job=vec2(run,path)/size;
	job.x+=.5*mod(floor(job.y),2.);
	vec2 split=(.5-abs(fract(job)-.5))*size;
	float variation=hash12(floor(job)+part);
	float joint=line_aa(min(split.x,split.y),.012,aa);
	float course=line_aa(abs(path),.047,aa);
	float lip=line_aa(abs(path-breadth),.032,aa);
	float edging=max(course,lip);
	vec3 gravel=(.034+mineral*.47)*vec3(.68,.704,.717)*(.77+.43*abrasion);
	vec3 stone=(vec3(.081,.069,.061)+.659*mineral)*(.87+.32*variation);
	if(service){
		// Slotted, non-slip walkway to the coolers. Worn paint remains
		// along the leading edge while the treads show bare alloy.
		float ribs=line_aa(abs(fract(run*8.)-.5)/8.,.027,aa);
		stone=(vec3(.089,.114,.132)+mineral*.118)*(1.-.51*ribs*sharp);
		stone*=.81+.27*variation;
	}else if(garden){
		stone*=vec3(1.23,1.048,.798);
	}
	base=mix(gravel,stone*(1.-.69*joint),lane);
	base=mix(base,service?vec3(.519,.259,.06):vec3(.271,.186,.104),
			edging*clamp(.19+abrasion*.91,.0,1.));
	base=mix(base,vec3(.133,.134,.117),rim*(1.-well));
	base*=1.-.94*dark;
	float film=smoothstep(.523,.721,wet_noise+splash*.298+.09*joint+.148*(1.-sand))*planet_weather.y;
	float deposit=exp(-inlet*.92)*splash;
	base=mix(base,vec3(.117,.064,.031),deposit*.52);
	base*=1.-.37*film-.22*splash;
	ao=clamp((.6+.4*sand)*(1.-.51*dark-.43*joint*lane-.36*deposit),.14,1.);
	metal=max(trough,.19*edging+(service?.56*lane:.0));
	rough=mix(.58+.21*(abrasion-.43)-.19*metal,.148+.083*abrasion,film);
	normal=relief_normal(vertex,normal,uv,texture(masonry_n,uv).xy,
			(.38+.42*(1.-lane))*sharp*(1.-.79*film));
	float grazing=pow(1.-clamp(dot(eye,normal),.0,1.),3.);
	reflected=base*vec3(.174,.213,.259)+vec3(.041,.061,.091)*film*
			(.22+.87*grazing)*(1.-.93*dark);
}
