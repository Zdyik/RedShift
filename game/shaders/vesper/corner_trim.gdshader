// Continuous folded sheet or dressed masonry over the joint between two bays.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D cast_face : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cast_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D anodised : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D enamel_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuffs : filter_linear_mipmap_anisotropic, repeat_enable;
varying flat int family;
varying flat float variation;
varying flat float age;
varying flat float width;
varying vec2 run;
varying float edge;
varying float nick;

void vertex(){
	family=int(INSTANCE_CUSTOM.x);
	float serial=INSTANCE_CUSTOM.y;
	float level=INSTANCE_CUSTOM.z;
	age=INSTANCE_CUSTOM.w;
	width=length(MODEL_MATRIX[0].xyz);
	variation=hash12(vec2(serial+UV2.x,level));
	edge=min(VERTEX.x,VERTEX.z);
	nick=.0;
	if(UV2.x>.5 && UV2.x<3.5 && abs(UV.y)<.1){
		vec2 sample_key=hash22(vec2(serial+level,UV2.x*7.4));
		VERTEX.y+=(sample_key.x-.5)*.86;
		if(abs(UV.y)<.002 && (VERTEX.x>VERTEX.z)==(sample_key.y>.5)){
			float corner=1.-smoothstep(.05,.21,abs(edge-.649));
			nick=age*corner*smoothstep(.31,.89,variation);
			bool cast_piece=family==1 || family==3 || family==4 || family==5;
			VERTEX.xz*=1.-nick*(cast_piece?.062:.014);
		}
	}
	// Match the two adjacent reveals at the unprojected corner, including
	// the top and bottom of a storey. No camera-dependent material phase.
	vec3 base=(MODEL_MATRIX*vec4(0.,VERTEX.y,0.,1.)).xyz;
	float blend=1.-smoothstep(25.,38.,distance(base,CAMERA_POSITION_WORLD));
	run=vec2(UV.x*width,level*4.+VERTEX.y)+hash22(vec2(serial,5.))*9.;
	// Seating tolerances vary by piece, never by vertex or frame.
	float fit=UV2.x==.0?1.:1.+(variation-.5)*(.01+.022*age);
	VERTEX.xz=mix(vec2(-.066/width),VERTEX.xz*fit,blend);
}

void fragment(){
	bool masonry=family==1 || family==3 || family==4 || family==5;
	bool band=UV2.x>3.5;
	bool seal=UV2.x<.5;
	bool stone=masonry && !band && !seal;
	float reach=1.-smoothstep(.007,.069,length(fwidth(run)));
	vec2 chart=(run+vec2(variation*4.,variation)) * vec2(1.,-1.) * (stone?.37:.64);
	float tooth=texture(scuffs,chart*1.47).r;
	float damp=1.-smoothstep(.21,.66,texture(scuffs,run*vec2(.73,.073)).r);
	float drain=smoothstep(.0,.25,UV.y+.25);
	float joint=1.-smoothstep(.0,.085,UV2.y-abs(UV.y));
	float seat=1.-smoothstep(-.014,.13,edge);
	float slot=1.-smoothstep(.015,.051,abs(edge-.029));
	float high=max(1.-smoothstep(.012,.138,abs(edge-.60)),joint);
	// Aggregate loss on raised edges. Damp deposits persist just below
	// each projecting band while the worn shoulders catch clean sky light.
	float chip=max(nick,high*age*(1.-seat)*smoothstep(.57,.79,tooth+.17*variation))*reach;
	float stain=damp*age*(.42+.31*drain*joint+.27*seat);
	vec3 c;
	vec2 slope;
	float rough,metal;
	if(stone){
		vec3 stone_tone=family==1?vec3(.71,.82,.91):(family==4?vec3(.92,.98,.89):
			(family==3?vec3(.81,.76,.69):vec3(.76,.61,.48)));
		c=texture(cast_face,chart).rgb*stone_tone*(.76+.21*variation);
		c=mix(c,c*.57+vec3(.092,.084,.069),chip);
		slope=texture(cast_n,chart).rg;
		metal=.029;
		rough=.71+.14*damp;
	}else{
		bool copper=family==3 || family==5 || family==8;
		vec3 enamel=copper?vec3(.179,.079,.042):(family==2?vec3(.149,.168,.185):vec3(.067,.091,.109));
		c=enamel*(.66+1.63*texture(anodised,chart).rgb);
		c=mix(c,vec3(.182,.138,.096),chip*.63);
		slope=texture(enamel_n,chart).rg;
		metal=.48+.22*chip;
		rough=.31+.18*damp+.14*tooth;
	}
	float ao=seal?.33:1.-.29*seat-.34*slot-.17*joint;
	if(band){
		float hole=length(vec2((edge-.337)*width,UV.y));
		float aa=max(.001,fwidth(hole));
		float socket=(1.-smoothstep(.022,.027+aa,hole))*reach;
		float stud=(1.-smoothstep(.013,.017+aa,hole))*reach;
		ao*=1.-.59*socket+.39*stud;
		c=mix(c,vec3(.23,.22,.19),stud*.84);
		rough=mix(rough,.29,stud);
	}
	c*=seal?.23:(.81+.40*tooth)*(1.-.37*stain)*(.64+.36*ao);
	NORMAL=relief_normal(VERTEX,NORMAL,chart,slope,reach*(stone?1.18:.57));
	ALBEDO=c;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	METALLIC=metal;
	AO=ao;
	AO_LIGHT_AFFECT=.62;
	EMISSION=c*vec3(.14,.174,.226)*ao;
}
