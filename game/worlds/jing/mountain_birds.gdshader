shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform bool bluebird=false;
uniform bool fine=true;
instance uniform bool flight_batch=false;
instance uniform float phase=0.;
varying flat int finish;
varying float feather;
varying flat float specimen;

mat2 hinge(float a){
	float sn=sin(a),cs=cos(a);
	return mat2(vec2(cs,sn),vec2(-sn,cs));
}
void vertex(){
	// UV2 stores the attachment and individual feather seed. The clock is
	// supplied by the flight slot, so pauses freeze the whole bird.
	int bone=int(round(UV2.x));
	finish=int(round(COLOR.a*255.));
	feather=UV2.y;
	vec4 flight=flight_batch?INSTANCE_CUSTOM:vec4(phase,1.,.49,1.);
	float t=flight.x;
	float power=clamp(flight.y,.0,1.);
	specimen=flight.z;
	float drift=sin(t*.31+6.13*specimen);
	if(flight.w<.5){
		VERTEX=vec3(0.);
	}else if(bone==1){
		// Mirror both arms to the same frame. Fold and twist the hand,
		// then carry it through the forearm and shoulder rotations.
		float s=sign(VERTEX.x);
		VERTEX.x*=s;
		NORMAL.x*=s;
		float x=VERTEX.x/(bluebird?.825:1.);
		float root=smoothstep(.066,.216,x);
		float elbow=smoothstep(.32,.625,x);
		float hand=smoothstep(.651,1.004,x);
		float outer=smoothstep(1.02,1.49,x);
		float upstroke=power*smoothstep(-.27,.94,cos(t-.12));
		float bias=.044*drift*s+.027*cos(.38*t+feather*.78);
		float sweep=hand*((bluebird?.357:.223)*upstroke+.022);
		float pitch=power*.177*cos(t-.17)-hand*upstroke*.309;
		float flex=outer*(.021+.16*power*sin(t-1.17)+.043*drift);
		float bend=hand*((bluebird?-.063:-.088)+power*.117*sin(t-.67)-.472*upstroke);
		float stroke=(bluebird?.093:.142)+bias+power*(.034+(bluebird?.89:.602)*sin(t)-.072*sin(2.*t));
		mat2 twist=hinge(pitch*smoothstep(.16,.53,x));
		vec2 pivot=vec2(.052,-.104);
		VERTEX.yz=twist*(VERTEX.yz-pivot)+pivot;
		NORMAL.yz=twist*NORMAL.yz;
		mat2 tip=hinge(flex);
		vec2 knuckle=vec2(bluebird?.94:1.16,.047);
		VERTEX.xy=tip*(VERTEX.xy-knuckle)+knuckle;
		NORMAL.xy=tip*NORMAL.xy;
		vec3 wrist=vec3(bluebird?.685:.832,.074,-.161);
		mat2 rack=hinge(sweep);
		VERTEX.xz=rack*(VERTEX.xz-wrist.xz)+wrist.xz;
		NORMAL.xz=rack*NORMAL.xz;
		mat2 fold=hinge(bend);
		VERTEX.xy=fold*(VERTEX.xy-wrist.xy)+wrist.xy;
		NORMAL.xy=fold*NORMAL.xy;
		mat2 arm=hinge(elbow*(-.184*upstroke+.07*power*cos(t-1.23)));
		vec2 joint=vec2(bluebird?.381:.45,.079);
		VERTEX.xy=arm*(VERTEX.xy-joint)+joint;
		NORMAL.xy=arm*NORMAL.xy;
		mat2 shoulder=hinge(root*stroke);
		vec2 pin=vec2(bluebird?.089:.125,.041);
		VERTEX.xy=shoulder*(VERTEX.xy-pin)+pin;
		NORMAL.xy=shoulder*NORMAL.xy;
		VERTEX.y+=outer*.012*power*sin(13.71*feather+1.23*t);
		VERTEX.x*=s;
		NORMAL.x*=s;
	}else if(bone==2){
		// The eagle trims a short fan. Qingluan carries a slower wave
		// down the long vanes. Both share the same motion at the root.
		float aft=max(.0,VERTEX.z-.213);
		float soft=bluebird?smoothstep(.18,1.21,aft):.0;
		float swing=.064*drift+.089*power*cos(t-.67-.82*aft);
		float bend=.54*t-3.11*aft+soft*feather*1.81;
		float ripple=.039*power*sin(t-.73-1.98*aft);
		VERTEX.x*=1.+.219*power*sin(t-.69)*smoothstep(.1,.57,aft);
		VERTEX.x+=aft*(.042*drift+soft*.053*cos(.68*bend));
		VERTEX.y+=aft*(mix(swing,ripple+.072*sin(bend),soft));
		NORMAL.yz=hinge(-swing+soft*.161*aft*cos(bend))*NORMAL.yz;
	}else if(bone==3){
		float w=smoothstep(.183,.407,-VERTEX.z);
		mat2 turn=hinge(w*(.074*sin(.218*t+specimen*5.72)+.017*drift));
		VERTEX.xz=turn*(VERTEX.xz+vec2(0.,.192))-vec2(0.,.192);
		NORMAL.xz=turn*NORMAL.xz;
		VERTEX.y+=w*(.011*drift+.014*power*sin(t-.73));
		if(finish==9 && bluebird){
			VERTEX.y+=UV.y*UV.y*(.03*power*sin(t-.96*UV.y)+.011*cos(feather*21.+t*.69));
		}
	}else if(bone==4){
		VERTEX.y+=smoothstep(.11,.34,VERTEX.z)*.012*power*sin(t-.96);
	}
}
void fragment(){
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	paint*=.927+.162*specimen;
	float rough=.72;
	float reflectance=.31;
	float occlusion=1.;
	float close=1.-smoothstep(8.,46.,length(VERTEX));
	bool vane=(finish>=1 && finish<=4)||(finish>=8 && finish<=10);
	if(vane){
		float u=abs(UV.x);
		float v=UV.y;
		float grid=fwidth(UV.x);
		float rachis=(1.-smoothstep(.009,.031+grid,u))*(1.-smoothstep(.57,.94,v));
		float streamwise=v-u*(.111+.049*v)+.024*u*sin(8.9*v+feather*7.);
		float freq=finish==4?178.:(finish==2||finish==3?88.:49.);
		float phase_step=fwidth(streamwise)*freq;
		float res=1.-smoothstep(.23,.49,phase_step);
		float fibres=sin(freq*TAU*streamwise+5.11*feather)*res;
		float tufts=vnoise2(vec2(4.*UV.x+feather*19.,streamwise*freq*.37));
		float gap=vnoise2(vec2(streamwise*freq*.47,feather*63.));
		if(fine && grid<.141 && u>.76 && gap>.72+.61*(1.-u)+grid*1.53)discard;
		float hem=smoothstep(.73,1.,u);
		float tip=smoothstep(.87,1.,v);
		float side=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.);
		float streak=.5+.5*sin(92.*streamwise+feather*12.);
		paint*=.741+.226*fibres+.162*streak+.35*tufts-.162*hem;
		if(bluebird && (finish==2 || finish==3 || finish==4 || finish==8 || finish==10)){
			// An iridescent narrow blue edge, attenuated when a vane
			// becomes too small to keep its stripe separate.
			float bar=1.-smoothstep(.024,.32+grid,abs(UV.x+.37));
			bar*=1.-smoothstep(.31,.96,grid);
			vec3 gleam=mix(vec3(.006,.166,.348),vec3(.019,.446,.409),side+.1*tufts);
			paint=mix(paint,gleam,(.19+.67*bar)*(.39+.52*v)*(1.-.48*tip));
			paint+=side*vec3(.003,.029,.053);
		}else if(!bluebird && (finish==2 || finish==3 || finish==10)){
			float crescent=v+.057*u+.025*tufts+.041*feather;
			float fade=1.-smoothstep(.047,.144,fwidth(crescent));
			float mottling=vnoise2(vec2(UV.x*2.79+feather*73.,v*19.));
			float stripe=.5+.5*cos(crescent*34.7+1.234*feather);
			paint*=1.+(.38*(stripe-.51)+.52*(mottling-.52))*fade;
			float pale=(1.-smoothstep(.476,.641,crescent))*(finish==10?.95:.43);
			paint=mix(paint,vec3(.294,.218,.145),pale*(.48+.42*tufts));
			paint+=vec3(.077,.045,.015)*tip*tufts;
		}
		paint=mix(paint,paint*1.14+vec3(.079,.064,.039),rachis*.51);
		occlusion=.57+.43*smoothstep(.061,.69,v);
		rough=(bluebird?.439:.544)+hem*.119+fibres*.1-.073*rachis;
		if(fine && close>.01)NORMAL=relief_normal(VERTEX,NORMAL,UV,vec2(.5+.085*fibres,.5+.091*rachis),close*.73);
		BACKLIGHT=paint*vec3(.68,.54,.41)*(.196+.613*smoothstep(.49,.985,v)+.121*hem);
		if(!bluebird && (finish==2 || finish==3)){
			BACKLIGHT+=vec3(.039,.024,.011)*(.4+.6*tufts)*(1.-tip);
		}
	}else if(finish==0){
		vec2 grain=UV*vec2(116.,165.);
		float noise=vnoise2(grain*vec2(.271,.062));
		float fuzz=vnoise2(grain*vec2(1.,.132)+noise*2.42)-.5;
		float weight=1.-smoothstep(.46,1.68,length(fwidth(grain)));
		paint*=.81+.41*noise+weight*.72*fuzz;
		if(fine && close>.01)NORMAL=relief_normal(VERTEX,NORMAL,UV,vec2(.5+fuzz*weight*.29,.5),close*.67);
		BACKLIGHT=paint*.073;
	}else if(finish==6){
		rough=.196;
		reflectance=.32;
	}else{
		float wear=vnoise2(UV*vec2(49.,91.));
		rough=.331+.17*wear;
		paint*=.84+.254*wear;
	}
	ALBEDO=paint;
	AO=occlusion;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	SPECULAR=reflectance;
}
