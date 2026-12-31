shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2DArray town_rooms : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ashlar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying flat int piece;
varying flat float edition;
varying flat float lot;
varying vec3 model;
varying vec2 chart;
varying vec3 view_model;

void vertex(){
	piece=int(UV2.x+.5);
	edition=INSTANCE_CUSTOM.x;
	lot=INSTANCE_CUSTOM.z;
	model=VERTEX;
	if(piece<10){
		// Preserve the surveyed pitch, half-width and arch of each stock.
		// Returns fold behind the glass when the detailed sash takes over.
		float level=UV2.y;
		float y=VERTEX.y-4.*level;
		if(edition==2.) VERTEX.x*=1.30522;
		if(edition==3. && y>2.7){
			float t=min(1.,abs(VERTEX.x)/.249);
			float drop=.872*(1.-sqrt(max(0.,1.-pow(t,1.43))));
			VERTEX.y+=.3+.18*t*t-drop;
			if(piece==1 && y>3.397) VERTEX.y-=.117;
			if(piece==3) VERTEX.y-=.124;
		}
		vec3 base=(MODEL_MATRIX*vec4(VERTEX.xy,0.,1.)).xyz;
		float d=distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,base);
		// A camera can approach a block outside the player's simulation
		// ring. Keep a frame if its close casements have not streamed in.
		float fine=INSTANCE_CUSTOM.w*(1.-smoothstep(25.,36.,d));
		float coverage=(1.-fine)*(1.-smoothstep(142.,179.,d));
		VERTEX.z=mix(-.023,VERTEX.z,coverage);
		if(level>INSTANCE_CUSTOM.y) VERTEX=vec3(0.,4.,-.12);
	}else if(piece==13){
		// View in the coordinate frame of the entire oriel, including
		// both return windows. Do not project the room once per pane.
		vec3 from_eye=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		view_model=vec3(dot(from_eye,normalize(MODELVIEW_MATRIX[0].xyz)),
			dot(from_eye,normalize(MODELVIEW_MATRIX[1].xyz)),
			dot(from_eye,normalize(MODELVIEW_MATRIX[2].xyz)));
	}
	vec3 metres=model;
	metres.x*=length(MODEL_MATRIX[0].xyz);
	chart=local_chart(metres,NORMAL);
}

void fragment(){
	vec2 q=chart+lot*6.1;
	float pore=texture(grime,q*.78).g;
	float runoff=texture(deposits,q*vec2(.7,.081)).r;
	float rain=smoothstep(.11,.49,pore+.45*runoff);
	vec3 col;
	float metal=.0;
	float rough=.69;
	vec3 glow=vec3(.0);
	if(piece<10){
		vec3 rock=texture(ashlar,q*vec2(.67,-.67)).rgb;
		vec3 blocks=texture(brick,q*vec2(.71,-.71)).rgb;
		vec3 stone=vec3(.194,.165,.136)*(.67+1.23*rock+.63*pore);
		if(edition==3.) stone*=.64;
		float rebate=smoothstep(.019,.186,model.z);
		col=stone;
		if(piece==0) col=mix(blocks*.82,stone,(edition==1. || edition==3.) ? .89 : .21);
		if(piece==1){
			// Fan the bricks out from the intrados to the wider weather
			// edge. The brick length crosses the ring, not the opening.
			float height=mod(model.y,4.)-3.372+.18*pow(abs(model.x)/.276,2.);
			float arc=model.x/(.249+.054*clamp(height/.313,0.,1.));
			float course=abs(fract(arc*5.5+.5)-.5);
			float joint=1.-smoothstep(.018,.067+fwidth(course),.5-course);
			vec3 header=texture(brick,vec2(.08+height*.46,arc*.39)+lot).rgb;
			vec3 voussoir=(edition==0. || edition==2.) ? header*1.18 : stone;
			col=voussoir*(1.-.37*joint);
		}
		if(piece==4) col=edition==1. ? stone*.61 : vec3(.033,.03,.027);
		col*=(.36+.64*rebate)*(1.-.27*rain);
		AO=.59+.41*rebate;
	}else if(piece==13){
		// Unroll the two canted returns first. Rays travelling almost
		// parallel to the front sash must not smear a single texel across
		// the whole room when viewed from the end of the street.
		float along=model.x+sign(model.x)*max(.0,1.219-model.z)*.687;
		vec2 front=vec2(.5+along/4.45,1.-(model.y-.55)/3.38);
		vec3 gaze=normalize(view_model);
		vec2 travel=vec2(gaze.x,-gaze.y)*vec2(.125,.086);
		vec2 inset=vec2(.76,.84)*(front-.5)+.5+travel;
		float room=floor(COLOR.a*4.);
		vec3 inside=texture(town_rooms,vec3(inset,room)).rgb;
		float on=smoothstep(.55,.86,fract(lot*17.813));
		float lit=.48+.36*smoothstep(.0,.353,min(front.x,1.-front.x));
		float gleam=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
		float dirt=smoothstep(.22,.71,runoff+pore);
		float haze=.65+.35*smoothstep(.0,.19,min(front.y,1.-front.y));
		col=vec3(.022,.033,.034)*(.84+.28*dirt)+inside*.094;
		glow=inside*mix(vec3(.054,.078,.10),vec3(1.,.784,.51),on)*lit*haze*(1.-.56*gleam-.23*dirt);
		glow+=vec3(.031,.045,.05)*(.17+.88*gleam);
		float drops=texture(deposits,q*vec2(2.15,.81)).g;
		glow*=1.+.31*drops-.224*runoff;
		rough=.163+.17*dirt;
		metal=.15;
	}else if(piece==14){
		col=vec3(.105,.088,.068)*(.77+texture(ashlar,q*.53).rgb+pore);
		rough=.73-.16*rain;
	}else{
		vec3 rubbed=texture(scraped,q*.419).rgb;
		vec3 paint=piece==11 ? vec3(.242,.156,.075) : (piece==12 ? vec3(.036,.061,.05) : vec3(.045,.048,.046));
		float tarnish=smoothstep(.25,.56,rubbed.r+runoff*.41+pore*.73);
		col=mix(paint*(.72+rubbed+pore*.7),vec3(.092,.054,.029),tarnish*.47);
		float lip=max(.0,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
		col+=lip*(.032+.064*rain)*vec3(.82,.79,.73);
		rough=.393-.12*rain+.21*tarnish;
		metal=(piece==11 ? .72 : .41)-.19*tarnish;
		float fine=1.-smoothstep(16.,61.,length(VERTEX));
		NORMAL=relief_normal(VERTEX,NORMAL,q,texture(oxide_n,q*.73).rg,fine*.56);
	}
	ALBEDO=col;
	EMISSION=glow;
	METALLIC=metal;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
}
