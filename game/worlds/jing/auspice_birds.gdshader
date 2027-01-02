shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform bool phoenix=false;
uniform bool fine=true;
instance uniform float phase=0.;
instance uniform bool flight_batch=false;
varying flat int finish;
varying vec3 local_pos;
varying float seed;
varying float individual;

mat2 hinge(float angle){
	float s=sin(angle), c=cos(angle);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex(){
	finish=int(round(COLOR.a*255.));
	local_pos=VERTEX;
	seed=UV2.y;
	// Pose only depends on the instance clock. Pausing the atlas stops
	// the wing, toe and tail at the same instant as the root transform.
	vec4 flight=flight_batch?INSTANCE_CUSTOM:vec4(phase,1.,.49,1.);
	float t=flight.x;
	float power=clamp(flight.y,0.,1.);
	individual=flight.z;
	int bone=int(round(UV2.x));
	float wave=sin(t*.47+individual*5.1);
	if(flight.w<.5){
		VERTEX=vec3(0.);
	}else if(bone==1){
		// Fold the hand back and down on recovery. Rotate distal joints
		// first to preserve bone lengths, then move the whole arm.
		float side=sign(VERTEX.x);
		VERTEX.x*=side;
		NORMAL.x*=side;
		float x=VERTEX.x;
		float wrist=smoothstep(.71,1.08,x);
		float elbow=smoothstep(.36,.68,x);
		float tips=smoothstep(.91,1.56,x);
		float recovery=smoothstep(-.39,.89,cos(t-.14));
		float rake=power*recovery;
		float asymmetry=side*.043*wave;
		float stroke=.13+power*(.079+.682*sin(t)-.059*sin(2.*t))+.046*wave+asymmetry;
		float hand=(-.067-.045*wave+power*(.114*sin(t-.59)-.504*recovery))*wrist;
		float curl=(.074+.231*sin(t-1.09)*power+.031*wave)*tips;
		float pitch=power*(.167*cos(t+.12)-.389*recovery*wrist);
		mat2 airfoil=hinge(pitch*smoothstep(.106,.566,x));
		VERTEX.yz=airfoil*(VERTEX.yz-vec2(.06,-.086))+vec2(.06,-.086);
		NORMAL.yz=airfoil*NORMAL.yz;
		mat2 tip=hinge(curl);
		VERTEX.xy=tip*(VERTEX.xy-vec2(1.17,.014))+vec2(1.17,.014);
		NORMAL.xy=tip*NORMAL.xy;
		mat2 sweep=hinge(wrist*(.034+.226*rake));
		VERTEX.xz=sweep*(VERTEX.xz-vec2(.872,-.108))+vec2(.872,-.108);
		NORMAL.xz=sweep*NORMAL.xz;
		mat2 bend=hinge(hand);
		VERTEX.xy=bend*(VERTEX.xy-vec2(.872,.062))+vec2(.872,.062);
		NORMAL.xy=bend*NORMAL.xy;
		mat2 forearm=hinge(elbow*(.068*cos(t-1.18)*power-.207*rake));
		VERTEX.xy=forearm*(VERTEX.xy-vec2(.49,.082))+vec2(.49,.082);
		NORMAL.xy=forearm*NORMAL.xy;
		mat2 shoulder=hinge(stroke*smoothstep(.058,.204,x));
		VERTEX.xy=shoulder*(VERTEX.xy-vec2(.111,.049))+vec2(.111,.049);
		NORMAL.xy=shoulder*NORMAL.xy;
		VERTEX.y+=tips*.011*sin(seed*12.+t*2.)*power;
		VERTEX.x*=side;
		NORMAL.x*=side;
	}else if(bone==2){
		float aft=max(.0,VERTEX.z-.27);
		float train=t*.63-aft*2.41+seed*1.71;
		float twitch=sin(t-aft*2.38);
		float drag=power*.042*twitch+.054*wave;
		VERTEX.y+=aft*(drag+.041*sin(train));
		VERTEX.x+=aft*(.047*cos(train*.64)+.024*wave);
		NORMAL.yz=hinge(.077*cos(train)*aft)*NORMAL.yz;
	}else if(bone==3){
		float neck=smoothstep(.27,.62,-VERTEX.z);
		float steer=.056*sin(t*.31+individual*6.)*neck;
		mat2 yaw=hinge(steer);
		VERTEX.xz=yaw*(VERTEX.xz+vec2(.0,.252))-vec2(.0,.252);
		NORMAL.xz=yaw*NORMAL.xz;
		VERTEX.y+=neck*(.011*wave+.017*power*sin(t-.64));
	}else if(bone==4){
		VERTEX.y+=smoothstep(.27,1.,VERTEX.z)*(.014*wave+.017*power*sin(t-1.37));
	}
}
void fragment(){
	if(dot(NORMAL,VIEW)<0.) NORMAL=-NORMAL;
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	float grit=.69;
	float spec=.34;
	float ambient=1.;
	float zoom=1.-smoothstep(8.,42.,length(VERTEX));
	paint*=(.886+.107*individual)*(phoenix?.83:.88);
	if(finish>=1 && finish<=4){
		float u=abs(UV.x);
		float along=UV.y;
		float gap=fwidth(UV.x);
		float ywarp=smoothstep(.0,1.,along);
		float shaft=(1.-smoothstep(.014,.038+gap,u))*(1.-smoothstep(.42,.92,along));
		float slip=along-u*(.115+.042*ywarp)+.009*sin(9.*along+seed*7.)*u;
		float frequency=finish==4?176.:(finish==2?95.:51.);
		// Resolve the barb detail only within its sampling budget. Broader
		// colour variation and occlusion from overlapping vanes survive.
		float resolve=1.-smoothstep(.23,.51,fwidth(slip)*frequency);
		float strand=sin(slip*TAU*frequency+4.72*seed)*resolve;
		// Separate a few barbs near the free edge only when there are
		// enough pixels to resolve them, leaving the centre web opaque.
		float cut=vnoise2(vec2(slip*frequency*.41,seed*31.));
		if(fine && gap<.17 && u>.79 && cut>.67+.47*(1.-u)+gap*1.9)
			discard;
		float edge=smoothstep(.69,.99,u);
		float streak=.5+.5*sin(slip*92.+seed*7.);
		float plumules=vnoise2(vec2(UV.x*5.+seed*3.,slip*frequency*.43));
		paint*=.817+.118*streak+.197*strand-.16*edge+.28*plumules;
		paint=mix(paint,paint*1.27+vec3(.062,.043,.022),shaft*.57);
		if(finish==3){
			float crescent=along+.12*u*u;
			float bar=smoothstep(.671,.721,crescent)*(1.-smoothstep(.756,.848,crescent));
			paint=mix(paint,vec3(.045,.017,.012),.88*bar);
		}else if(finish==4 && abs(fract(seed*3.+.5)-.5)<.015){
			vec2 eye=vec2(UV.x,(along-.829+.009*sin(seed*12.))*18.);
			float r=length(eye);
			float spot=(1.-smoothstep(.35,.65,r))*.66;
			vec3 ocellus=mix(vec3(.018,.038,.041),vec3(.043,.247,.188),smoothstep(.14,.41,r));
			ocellus=mix(ocellus,vec3(.52,.297,.078),smoothstep(.39,.57,r));
			paint=mix(paint,ocellus,spot*.88);
		}
		ambient=.62+.38*smoothstep(.08,.74,along);
		grit=.48+.18*edge+.088*strand-.052*shaft;
		if(fine && zoom>.01){
			NORMAL=relief_normal(VERTEX,NORMAL,UV,vec2(.5+.093*strand,.5+.096*shaft),zoom*.57);
		}
		float gold=phoenix?.16:.12;
		BACKLIGHT=paint*vec3(.56,.44,.31)*(gold+.54*smoothstep(.46,.99,along)+.11*edge);
	}else if(finish==0){
		vec2 grain=vec2(UV.x*103.,UV.y*152.);
		float close=1.-smoothstep(.24,1.91,length(fwidth(grain)));
		float curl=vnoise2(grain*vec2(.35,.028));
		float fuzz=vnoise2(grain*vec2(1.,.1)+curl*1.78);
		paint*=.81+.31*curl+close*(.78*fuzz-.387);
		if(!phoenix && local_pos.z<-.72){
			float crown=1.-smoothstep(.11,.55,paint.g+.1*fuzz);
			float flush=smoothstep(.055,.142,paint.r-2.*paint.g);
			paint=mix(paint,vec3(.32,.012,.009)*(.61+.69*curl),crown*flush);
		}
		if(fine && zoom>.01){
			NORMAL=relief_normal(VERTEX,NORMAL,UV,vec2(.5+close*(fuzz-.5)*.26,.5),zoom*.6);
		}
		BACKLIGHT=paint*.044;
		grit=.71+.14*fuzz;
	}else if(finish==6){
		grit=.169;
		spec=.72;
	}else{
		float horn=vnoise2(UV*vec2(64.,92.));
		grit=.36+.22*horn;
		paint*=.82+.31*horn;
	}
	ALBEDO=paint;
	AO=ambient;
	ROUGHNESS=filtered_roughness(grit,NORMAL);
	SPECULAR=spec;
}
