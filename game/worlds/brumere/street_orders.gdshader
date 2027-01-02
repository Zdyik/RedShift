shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "street_weather.gdshaderinc"
uniform sampler2DArray town_rooms : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ashlar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;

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
	}else if(piece>=15){
		// Each bay takes a slightly different set after years in the
		// weather. Preserve both end joints and keep its anchors plumb.
		float u=VERTEX.x*(COLOR.a<.75 ? 1.25 : .625);
		float free_span=clamp(1.-u*u,0.,1.)*smoothstep(.55,1.46,model.y);
		float phase=lot*TAU;
		VERTEX.y+=free_span*(-.013+.007*sin(phase+4.7*u)+.002*sin(18.*u-phase));
		VERTEX.z+=free_span*(.009*cos(3.*u+phase)+.0025*sin(12.*u+phase));
		VERTEX.x+=free_span*.006*sin(model.y*3.27+phase);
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
		// The putty traps a dirty penumbra along the actual sash and
		// post lines. Drops run down the glass in the unrolled chart.
		float x=abs(along);
		float stile=min(x,min(abs(x-.857),min(abs(x-1.516),2.177-x)));
		float bar=min(abs(model.y-1.993),abs(model.y-3.077));
		float rebate=smoothstep(.021,.092,min(stile,bar));
		vec2 streak_uv=vec2(along*1.87,-model.y*.176)+lot;
		float film=texture(deposits,streak_uv).g;
		float wet=rain_on_wall(mat3(INV_VIEW_MATRIX)*NORMAL);
		float run=smoothstep(.083,.53,film+.42*drops);
		glow*=mix(.54,1.,rebate)*(1.-run*(.14+.24*wet));
		glow+=vec3(.041,.055,.061)*run*(.08+wet)*(.25+.75*gleam);
		rough=.155+.18*dirt+.122*(1.-rebate)-.061*run*wet;
		AO=.56+.44*rebate;
		metal=.15;
	}else if(piece==14){
		// Rust follows the feet of balusters onto the stone apron. Keep
		// the deck damp along the back wall and under the narrow shoe.
		vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
		float wet=rain_on_wall(n);
		float under=max(-n.y,0.);
		float close=1.-smoothstep(9.,39.,length(VERTEX));
		float upright=abs(mod(model.x+.2,.4)-.2);
		float stay=abs(abs(model.x)-1.188);
		float front=smoothstep(1.137,1.376,model.z);
		float streak=texture(deposits,q*vec2(2.4,.23)).r;
		float drip=1.-smoothstep(.002,.052+.067*streak,upright+.023*(pore-.25));
		float rust=front*drip*smoothstep(.421,.559,model.y+.043*streak);
		float wall=1.-smoothstep(.156,.641,model.z);
		float beam=under*(1.-smoothstep(.071,.274,stay));
		float lip=1.-smoothstep(.0,.084,abs(model.y-.563));
		float cover=max(wall,max(beam,front*lip));
		// The trough drains onto the paving immediately below the
		// saddle irons. Retain the damp footprint during dry spells.
		float dx=abs(model.x-(COLOR.r*2.-1.)*.8);
		float runoff_zone=(1.-COLOR.g)*(1.-smoothstep(.247,.64,dx+.05*streak));
		float seep=runoff_zone*smoothstep(.58,1.19,model.z)*(.46+.54*drip)*(1.-under);
		wet=max(wet,seep*(.31+streak*.52));
		cover=max(cover,seep*.41);
		vec2 cut=q*.53;
		vec3 stone=texture(ashlar,cut).rgb;
		col=vec3(.125,.108,.085)*(.65+stone*1.34+pore);
		col=mix(col,vec3(.102,.049,.021)*(.73+pore),rust*.79);
		col*=(1.-.34*cover-.13*drip*front)*(1.-wet*(.24+.31*streak));
		rough=.748-.111*rain-.26*wet+.043*cover;
		AO=1.-.48*cover;
		NORMAL=relief_normal(VERTEX,NORMAL,cut,texture(stone_n,cut).rg,.74*close);
	}else if(piece>=15){
		// Follow the scan around wrought strip and the rolled cap. Salt
		// scale remains coarse in sheltered sockets and breaks up at a
		// palm-polished edge. Each repair discolours the steel beside it.
		vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
		float upward=max(.0,n.y);
		float wet=rain_on_wall(n);
		float close=1.-smoothstep(8.,42.,length(VERTEX));
		float contact=1.-smoothstep(.685,.87,model.y);
		float lath=abs(mod(model.x+.4,.8)-.4);
		float joint=abs(abs(model.y-1.1325)-.343);
		float repair=piece==19 ? 1. : (1.-smoothstep(.008,.05,joint))*(1.-smoothstep(.04,.073,lath));
		float grip=piece==17 ? .49+.51*upward : (piece==18 ? .58 : .08*upward);
		vec2 cut=vec2(lot,fract(31.87*lot));
		vec2 metal_uv=UV*1.71+cut+model.xy*.53;
		if(piece==16 || piece==17 || piece==19){
			metal_uv=UV*1.79+cut+.28*model.xy;
		}
		vec3 scale=texture(flaking,metal_uv).rgb;
		vec3 arm=texture(flaking_arm,metal_uv).rgb;
		float scoring=texture(scratches,metal_uv*vec2(.87,2.11)).r;
		float abrasion=smoothstep(.087,.39,scoring)*close;
		float oxidation=scale.r-scale.b+.167*runoff+.038*contact+.034*repair-.115*grip;
		float rust=smoothstep(.358,.47,oxidation)*(1.-.69*abrasion);
		float bright=clamp(grip*(.62+.4*runoff)+.67*abrasion+.12*repair,0.,1.);
		float iron_edge=smoothstep(.41,.96,upward);
		float shoulder=1.-smoothstep(.022,.103,abs(abs(model.y-1.1325)-.4545));
		float cavity=shoulder*(1.-smoothstep(.041,.127,lath));
		// Local sky occlusion underneath the overhanging leaves and
		// round the folded straps, shared by the cap and the upright.
		float dx=abs(model.x-(COLOR.r*2.-1.)*.8);
		float shade=(1.-COLOR.g)*(1.-smoothstep(.24,.58,dx+.08*pore));
		shade*=smoothstep(.77,1.49,model.y);
		cavity=max(cavity,shade*(.59+.41*(1.-smoothstep(.016,.069,abs(dx-.295)))));
		if(piece==16 || piece==15) bright+=.17*iron_edge*(1.-cavity);
		vec3 bare=piece==18 ? vec3(.351,.221,.11) : vec3(.267,.279,.286);
		vec3 blue=vec3(.067,.077,.077)*(.61+1.57*pore+runoff);
		vec3 mill=mix(blue,vec3(.142,.153,.17),repair*.72);
		vec3 coat=mix(mill,bare,bright)*(.77+.55*scale.r);
		vec3 ox=scale*vec3(.343,.289,.213)+vec3(.029,.021,.017);
		col=mix(coat,ox,rust)*(1.-.17*wet-.125*contact-.22*cavity);
		rough=mix(.436-.137*bright+.053*runoff,.83*arm.g,rust)-.109*wet-.034*iron_edge;
		metal=mix(.33+.55*bright,.049,rust);
		AO=arm.r*(1.-.136*contact-.113*repair-.21*cavity);
		vec2 slope=texture(flaking_n,metal_uv).rg;
		NORMAL=relief_normal(VERTEX,NORMAL,metal_uv,slope,(.42+rust*.77+.28*repair)*close);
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
