shader_type spatial;
#include "res://shaders/relay_draft.gdshaderinc"
// Exchange lanterns share a mesh. Vary the colour of the internal lamp,
// leaving the fabric, caps and painted armature in the same exposure.
uniform sampler2D fibre : source_color, repeat_enable, filter_linear_mipmap;
uniform bool market=false;
uniform bool festoon=false;
varying flat vec2 finish;
varying vec3 point;
varying flat float lot;
varying flat float power;
varying flat float straw;

// Two perpendicular, rigid rotations about the actual suspension eye.
mat3 lantern_tilt(vec2 angle){
	vec2 c=cos(angle),s=sin(angle);
	return mat3(vec3(c.x,s.x,0.),vec3(-s.x*c.y,c.x*c.y,-s.y),vec3(-s.x*s.y,c.x*s.y,c.y));
}

void vertex(){
	point=market?VERTEX:VERTEX+vec3(0.,.813,0.);
	straw=INSTANCE_CUSTOM.r;
	lot=fract(float(INSTANCE_ID)*.75487766+.22);
	power=CUSTOM0.z*12.;
	finish=CUSTOM0.xy;
	// The canal-market shades have separate, static caps and frames.
	// Never detach them. Only whole pendants receive the swinging pose.
	if(!market && (!festoon || UV2.y>=0.)){
		float t=(UV2.x-12.)/12.;
		vec3 hook=festoon?vec3(0.,6.53+1.83*t*t,8.48*t):vec3(0.);
		vec3 anchor=(MODEL_MATRIX*vec4(hook,1.)).xyz;
		vec3 flow=air_wind(anchor.xz,TIME-.31,2.);
		vec2 draft=deck_plane(MODEL_MATRIX,vec3(flow.x,0.,flow.y));
		float phase=dot(anchor.xz,vec2(.73,.39))+.37*anchor.y;
		float wave=sin(phase-2.81*TIME);
		vec3 travel=vec3(0.);
		if(festoon){
			travel.x=(1.-t*t)*draft.x*(.102+.032*wave);
			travel.y=travel.x*travel.x*.26;
		}
		if(!festoon || UV2.y>.5){
			bool small=festoon && UV2.y<1.5;
			float drop=festoon?(small?.186:.62+.11*sin(UV2.x*3.72)):.813;
			point=VERTEX-hook+vec3(0.,drop,0.);
			float pendulum=sin(phase*1.32-(small?6.1:3.68)*TIME+.63*wave);
			mat3 pose=lantern_tilt(draft*(.121+.069*pendulum+.039*wave));
			if((festoon && UV2.y>2.5) || (!festoon && power>.1 && power<.6)){
				vec3 knot=hook-vec3(0.,drop+(festoon?.505:.57),0.);
				mat3 tail=lantern_tilt(draft*(.16+.24*sin(phase-7.33*TIME+pendulum)));
				VERTEX=knot+tail*(VERTEX-knot);
				NORMAL=tail*NORMAL;
			}
			VERTEX=hook+pose*(VERTEX-hook);
			NORMAL=pose*NORMAL;
		}
		VERTEX+=travel;
	}
}

void fragment(){
	vec3 pigment=pow(COLOR.rgb,vec3(2.2));
	float y=point.y;
	float r=length(point.xz);
	float near=1.-smoothstep(.011,.055,length(fwidth(point)));
	ROUGHNESS=.49;
	METALLIC=.36;
	ALBEDO=pigment;
	EMISSION=pigment*power*.41;
	if(festoon){
		ROUGHNESS=finish.x;
		METALLIC=finish.y;
		EMISSION=pigment*power;
		if(power>1. && power<2.){
			float theta=atan(point.z,point.x);
			vec2 chart=vec2(theta*.47746,y*2.1);
			float pulp=texture(fibre,chart).g-.35;
			float ribs=1.-smoothstep(.02,.19,abs(fract(y/.065+.5)-.5));
			float seam=1.-smoothstep(.02,.16,abs(sin(theta*6.)));
			float shell=1.+near*(.48*pulp-.29*ribs-.21*seam);
			EMISSION*=shell*(1.16-.48*smoothstep(.12,.37,abs(y)));
			ALBEDO*=shell*.62;
		}
	}else if(market){
		// A thinner sidewall on the pale shades, with overlapping paper
		// gores. Gathered folds intercept more light close to each cap.
		float theta=atan(point.z,point.x);
		float fold=abs(fract(asin(clamp(y/1.15,-.99,.99))/.196+.5)-.5);
		float ribs=1.-smoothstep(.008,.179,fold);
		float seams=1.-smoothstep(.012,.113,abs(sin(theta*5.)));
		float centre=exp(-2.41*(y+.16*(lot-.5))*(y+.16*(lot-.5)));
		float nn=clamp(dot(VIEW,NORMAL),.0,1.);
		float pulp=texture(fibre,vec2(theta*.47746,y*1.47)+lot).g;
		float body=(.32+.82*centre)*(.43+.57*sqrt(nn));
		body*=1.-(.29*ribs+.31*seams)*near;
		body*=mix(1.,.79+clamp(pulp,.0,.49),near);
		vec3 shell=mix(vec3(.94,.072,.016),vec3(1.,.374,.136),straw);
		vec3 hot=mix(vec3(1.,.331,.094),vec3(1.,.702,.297),straw);
		EMISSION=mix(shell,hot,centre)*body*(1.47+.27*lot);
		ALBEDO=shell*.19;
		ROUGHNESS=.82;
		METALLIC=.0;
	}else if(power>2.){
		// A central source seen through the dyed paper, backed by bamboo
		// ribs. Opaque overlaps at the seam and caps intercept some light.
		float theta=atan(point.z,point.x);
		float path=max(.12,sqrt(r*r+(y+.041*lot)*(y+.041*lot)));
		float lamp=.149/(path*path);
		float ribs=1.-smoothstep(.029,.158,abs(fract(y/.096+.5)-.5));
		float side=1.-smoothstep(.006,.029,abs(sin(theta*3.)));
		float shoulder=1.-smoothstep(.295,.526,abs(y));
		float centre=exp(-17.*(y-.034)*(y-.034));
		float roll=clamp(dot(VIEW,NORMAL),.0,1.);
		float pulp=texture(fibre,vec2(theta*.512,y*1.24)+lot).g;
		float trans=(.69+.31*roll)*(.51+.49*shoulder)*(.93+.15*lot);
		trans*=1.-.29*ribs*near-.175*side*near;
		trans*=mix(1.,.81+clamp(pulp,.0,.5),near);
		vec3 dye=mix(vec3(1.,.129,.028),vec3(1.,.281,.081),lot);
		vec3 bulb=mix(dye,vec3(1.,.613,.213),.47*centre);
		EMISSION=bulb*trans*lamp*2.04;
		ROUGHNESS=.73;
		METALLIC=.0;
		ALBEDO=pigment*.19;
	}else{
		float spill=1.-smoothstep(.41,.71,abs(y));
		EMISSION+=vec3(.391,.084,.023)*spill*clamp(r*4.,.0,1.);
	}
}
