shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sawn : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform vec4 scale_key=vec4(1.,2.65,.074,.5);
instance uniform float sway=0.;
instance uniform float unlatched=0.;
varying vec3 part;
varying vec3 axis;

void vertex(){
	part=VERTEX;
	axis=NORMAL;
	if(UV2.x>12.5 && UV2.x<13.5){
		VERTEX.x-=unlatched*(scale_key.x>2. ? .192 : .09408);
	}
	if(UV2.x>10.5 && UV2.x<11.5){
		float f=scale_key.x>2. ? 1. : .49;
		float t=sign(UV2.y);
		vec2 hinge=vec2(abs(UV2.y),t*.181*f+max(t,0.)*scale_key.z);
		float angle=t*sway;
		mat2 turn=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		VERTEX.yz=hinge+turn*(VERTEX.yz-hinge);
		NORMAL.yz=turn*NORMAL.yz;
	}
}

// Radial projection of the rear scrolls. Each revolution contracts at
// the same rate as the forged stock. This darkens only the contact line.
float scroll_bed(vec2 q,float radius){
	q.y-=radius;
	float rho=length(q);
	if(rho>radius+.076)return 0.;
	float turn=fract(atan(q.x,-q.y+.00001)/TAU);
	float offset=rho-radius*(1.-turn*(.839/1.137));
	float d=min(abs(offset),abs(offset+radius*(.839/1.137)));
	return 1.-smoothstep(.013,.051+.058*radius,d);
}

void fragment(){
	float f=scale_key.x>2. ? 1. : .49;
	vec2 p=local_chart(part,normalize(axis));
	float grade=fract(scale_key.w+.37*step(.0,part.x));
	float close=1.-smoothstep(7.,36.,length(VERTEX));
	vec2 uv=p+grade;
	float dust=texture(deposits,p*vec2(.84,.31)+grade).r;
	float score=texture(scratches,p*vec2(.73,.99)+grade).g;
	float front=step(.5*scale_key.z,part.z);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	float rise=1.-smoothstep(.012,.29+.36*dust,part.y);
	float water=pore_wetness(dust*.68+.3*rise)*front;
	float edge=scale_key.x-abs(part.x);
	vec2 hand=vec2(edge-.69*f,part.y-(f>.8 ? mix(1.767,1.55,front) : 1.21));
	float use=1.-smoothstep(.04,.38*f,length(hand));
	int kind=int(round(UV2.x));
	float cut=0.;
	float rough;
	float shade=(1.-.37*rise)*(1.-.29*smoothstep(scale_key.y-.29,scale_key.y,part.y));
	vec3 colour;
	if(kind==15){
		colour=vec3(.004,.003,.002);
		rough=.87;
	}else if(kind==5 || kind==9 || kind==14){
		float shift=hash12(vec2(UV2.y,grade));
		vec2 grain=kind==14 ? p.yx : p;
		uv=grain*vec2(.614,.59)+vec2(shift,.31*shift);
		vec3 oak=texture(wood,uv).rgb;
		float rings=dot(oak,vec3(.4,.52,.08));
		float checking=texture(sawn,grain.yx*vec2(.53,.417)+shift).r;
		float fibres=texture(wood,uv*vec2(3.16,1.82)+grade).r;
		float varnish=texture(wood_r,uv).g;
		float wear=smoothstep(.23,.58,.57*dust+.66*score+.28*use+.17*fibres);
		float rails=min(abs(part.y-(f>.8 ? .807 : .498)),abs(scale_key.y-part.y-(f>.8 ? .728 : .423)));
		float joint=1.-smoothstep(.048*f,.127*f+.09*dust,rails);
		// Contact shade where the rear tie, mortise and straps bed into
		// the oak. All offsets stay in the leaf's moving local space.
		float bedding=max(joint,.81*(1.-smoothstep(.048,.147,length(hand))));
		if(front<.5 && f>.8){
			float tie=abs(dot(vec2(edge-.243,part.y-.868),vec2(-.801,.599)));
			float shoulder=1.-smoothstep(.061,.167,tie);
			shoulder*=smoothstep(.664,.81,part.y)*(1.-smoothstep(3.97,4.12,part.y));
			bedding=max(bedding,shoulder);
			if(kind==5)bedding=max(bedding,1.-smoothstep(.08,.196,abs(part.y-2.47)));
			float x=abs(part.x);
			if(rails<.74){
				float rad=part.y>3.962 || part.y<.807 ? .311 : .243;
				float bed=scroll_bed(vec2(.526-x,rails),rad);
				bed=max(bed,scroll_bed(vec2(x-.911,rails),rad*.511));
				if(part.y<3.962)bed=max(bed,scroll_bed(vec2(x-2.143,rails),.163));
				bedding=max(bedding,bed*.94);
			}
			// Tarnish and hand grease collect below the two strike plates.
			float lock=length(max(abs(vec2(edge-.16,part.y-1.59))-vec2(.16,.17),vec2(0.)));
			float tongue=length(max(abs(vec2(edge-.28,part.y-2.151))-vec2(.324,.044),vec2(0.)));
			bedding=max(bedding,1.-smoothstep(.0,.105,min(lock,tongue)));
		}
		float edge_dist=min(edge,abs(part.x));
		float tack=1.-smoothstep(.061*f,.135*f,edge_dist);
		float dirt=mix(.63,1.,smoothstep(.031,.24,abs(axis.z)));
		float polish=1.-smoothstep(.02,.094,edge_dist);
		vec3 tint=mix(vec3(1.,.91,.88),vec3(.73,.81,.85),grade*.64);
		colour=vec3(.068,.036,.026)*(.067+5.32*rings+.34*dust+2.08*checking+.89*fibres)*tint;
		colour*=.69+.39*shift+.19*float(kind!=5);
		// Wear breaks through the finish first on the exposed arrises.
		float bevel=kind!=5 ? 1.-abs(axis.z) : polish;
		float rubbed=bevel*(.53+.48*wear+.32*checking);
		colour*=(1.+.28*front+.391*rubbed)*dirt;
		colour+=vec3(.081,.055,.039)*wear*close*(.09+.61*rise+.51*use+.56*polish+.36*bevel);
		colour*=(1.-.22*water-.19*dust)*(1.-.54*bedding-.15*tack);
		rough=.436+.284*varnish+.126*dust-.131*water-.115*use-.084*rubbed+.084*bedding;
		NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(wood_n,uv).rg,.95*close);
		cut=(.0046*rings+.0034*checking+.0019*fibres-.0012*wear)*close;
		shade*=1.-.47*bedding-.28*tack;
	}else{
		uv=p*1.53+grade;
		vec3 mill=texture(scraped,uv*.52).rgb;
		vec2 scale_uv=uv*.649;
		vec3 rust=texture(flaking,scale_uv).rgb;
		float wear=smoothstep(.11,.46,.51*score+.23*use+.22*mill.g);
		float pit=1.-smoothstep(.077,.494,rust.r+.144*wear-.109*dust-.083*rise);
		float polish=clamp(.34*wear+.26*use+.29*mill.g,0.,1.);
		bool bronze=kind==3 || (kind==11 && front>.5) || kind==13;
		vec3 base=bronze ? vec3(.324,.197,.086) : vec3(.084,.096,.12);
		vec3 patina=bronze ? vec3(.059,.094,.073) : vec3(.096,.046,.025);
		colour=mix(base*(.46+1.12*mill+.29*rust.r),patina*(.55+.89*dust),pit*.72);
		colour+=polish*(bronze ? vec3(.143,.106,.054) : vec3(.061,.057,.054));
		if(kind==12 || kind==13)colour*=1.27;
		if(kind==4 && f>.8 && front<.5){
			// Washer shadows where the bolts bear on the flats.
			float x=abs(part.x);
			float dx=.20555*(fract((x-.123)/.20555+.5)-.5);
			float dy=min(abs(part.y-.807),abs(part.y-3.962));
			float washers=length(vec2(dx,dy));
			if(UV2.y>.708 && UV2.y<.712){
				vec2 q=vec2(edge-.243,part.y-.868);
				dx=dot(q,vec2(.599,.801));
				dy=dot(q,vec2(-.801,.599));
				washers=length(vec2(.4208*(fract(dx/.4208)-.5),dy));
			}
			float bed=1.-smoothstep(.022,.065,washers);
			colour*=1.-.69*bed;
			shade*=1.-.58*bed;
		}
		// Cool window reflections glancing off the forged outer edges.
		EMISSION=vec3(.045,.054,.064)*rim*(1.-.66*pit)*(.36+.58*polish);
		METALLIC=mix(.75+.18*polish,.14,pit);
		rough=.468+.23*pit-.172*polish-.104*water+(bronze ? .0 : .052);
		vec2 relief=mix(texture(oxide_n,uv).rg,texture(flaking_n,scale_uv).rg,.33+.47*pit);
		NORMAL=relief_normal(VERTEX,NORMAL,uv,relief,close*(.68+.66*pit));
		cut=close*(.00121*mill.r-.0013*pit-.00042*score);
	}
	NORMAL=bump_dd(VERTEX,NORMAL,cut,1.);
	ALBEDO=colour;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	AO=shade;
	AO_LIGHT_AFFECT=.27;
}
