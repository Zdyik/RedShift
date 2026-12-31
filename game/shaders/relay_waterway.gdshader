shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/channel_surface.gdshaderinc"
uniform int region=0;
uniform float lane=0.; // zero for the distant scale-model waterways
uniform sampler2D bank_profile : hint_default_black, filter_linear, repeat_disable;
varying vec3 point;
varying vec3 up;
varying vec2 course;
// The planting beds are repeated on each facet, with two omissions
// at the station entrance. Their negative-z instances are turned by PI.
vec2 bed_at(float x,float side){
	float j=round(x/FACET_METRES);
	float local=x-j*FACET_METRES;
	float a=abs(local);
	float centre=a<13.?8.:(a<28.?18.:38.);
	if(centre==8. && lane<0. && side>0. && abs(j)<2.)return vec2(0.);
	float along=(local-centre*sign(local))*side;
	if(abs(along)>5.5)return vec2(0.);
	return textureLod(bank_profile,vec2(((along+6.)*64.+.5)/4096.,.5),0.).rg*vec2(1.6,1.);
}
void vertex(){
	point=VERTEX;
	up=NORMAL;
	course=VERTEX.xz;
	if(region==0 && lane!=0.){
		vec3 eye=(inverse(MODEL_MATRIX)*INV_VIEW_MATRIX[3]).xyz;
		float x=sheet_coordinate(round(VERTEX.x*256.),eye,3990.,false);
		float z=430.+31.*lane+VERTEX.z*6.;
		course=vec2(x,z);
		vec3 gravity;
		point=deck_position(x,z,3990.,.065,gravity);
		up=gravity;
		NORMAL=gravity;
		float shore=(1.-abs(VERTEX.z))*6.;
		float ripple=swell(course+vec2(lane*.49*TIME,0.),TIME).x;
		float delta=.69*ripple+1.32*wake_height(point.xz);
		VERTEX=point+gravity*delta*smoothstep(.0,.25,shore);
	}
}
void fragment(){
	vec2 p=point.xz;
	if(region==0){
		float width=lane==0.?8.5:6.;
		float across=(p.y-(lane==0.?58.:430.+31.*lane))/width;
		float bank=width*(1.-abs(across));
		float near=1.-smoothstep(.011,.062,length(fwidth(course)));
		float v=lane>0.?-.49:.49;
		float path=course.x*sign(v);
		vec2 stone=vec2(0.);
		float bend=.0;
		float gap=bank;
		float crossing=9.;
		if(lane!=0.){
			float along=abs(course.x-round(course.x/FACET_METRES)*FACET_METRES);
			crossing=min(along,abs(along-29.))-2.92;
			if(bank<2.4){
				stone=bed_at(course.x,sign(across));
				bend=bed_at(course.x-.127*sign(v),sign(across)).x-bed_at(course.x+.127*sign(v),sign(across)).x;
			}
			gap=min(bank-max(.085,stone.x),crossing);
		}
		// A sheared ribbon rounds each contraction in the stone edging.
		float curl=sin(path*2.6-TIME*2.1+across*4.)+.53*sin(path*4.29-TIME*3.05);
		float rim=1.-smoothstep(.02,.67,gap);
		float y=across+.017*curl*(.08+smoothstep(.36,1.,abs(across)))+sign(across)*rim*stone.x*.073;
		float speed=.49*TIME;
		float pixel=length(fwidth(course));
		float d=drift_fleck(path,y,width,speed,pixel,36.);
		d+=drift_fleck(path*.74+.2,y*.97,width,speed*.74,pixel,19.)*.62;
		float boundary=1.-smoothstep(.01,1.7,gap);
		vec2 foam_coord=vec2(path-speed,y*width);
		float race=vnoise2(foam_coord*vec2(2.63,11.)+vec2(.23,.57)*curl);
		float edge=vnoise2(foam_coord*vec2(23.,43.)+.76*race);
		float line=smoothstep(.64,.94,race)*smoothstep(.17,.72,edge);
		float froth=(d*(.86-.54*boundary)+(.12+.18*boundary+.52*max(.0,bend))*line)*near*smoothstep(.0,.15,gap);
		// The same floor used by the player's collision, at -112 mm.
		float depth=lane==0.?.37:mix(.055,.177,smoothstep(.0,.37,gap));
		vec3 n,body,shine;
		float rough;
		channel_light(point,normalize(up),course,vec2(v,0.),depth,gap,froth,
			.69,TIME,VIEW,VIEW_MATRIX*MODEL_MATRIX,false,n,body,shine,rough);
		if(lane!=0.){
			float shadow=(1.-smoothstep(.0,.19+.51*stone.y,gap))*near;
			float lip=exp(-34.*abs(gap))*near;
			float lateral=crossing<gap+.001?.0:sign(across);
			vec3 tilt=vec3(up.y,-up.x,0.)*clamp(bend,-.24,.24)*rim*sign(v);
			tilt.z=lateral*(.37*lip+.22*bend*rim*curl);
			n=normalize(n-mat3(VIEW_MATRIX*MODEL_MATRIX)*tilt*.12);
			body*=1.-.25*shadow;
			shine*=1.-.53*shadow;
			rough+=.055*shadow;
		}
		ALBEDO=body;
		EMISSION=shine;
		ROUGHNESS=rough;
		NORMAL=n;
		SPECULAR=.36;
	}else{
		float bands=pow(.5+.5*cos(p.y*6.6+sin(p.x*.61)*1.24+sin(p.y*1.38)),4.);
		vec3 col=mix(vec3(.26,.086,.033),vec3(.63,.306,.101),bands*.53);
		ALBEDO=col;
		ROUGHNESS=.86;
		METALLIC=.12;
		EMISSION=col*.08;
	}
}
