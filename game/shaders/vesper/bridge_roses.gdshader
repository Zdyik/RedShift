shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://shaders/vesper/street_air.gdshaderinc"
uniform sampler2D clusters : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D petals : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_masks : repeat_disable, filter_linear_mipmap;
uniform sampler2D plate : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
instance uniform bool close_detail=false;
varying flat int kind;
varying flat vec4 lot;
varying vec3 local;
varying vec3 normal;
varying flat int tile;
varying float crown;
varying vec3 tint;
varying float exposure;

void vertex(){
	kind=int(round(CUSTOM0.a*32.));
	lot=INSTANCE_CUSTOM;
	tint=pow(COLOR.rgb,vec3(2.2));
	local=VERTEX;
	normal=NORMAL;
	tile=0;
	exposure=CUSTOM0.b*12.;
	float seed=lot.r;
	// Stable across 192m origin shifts. The stiff woody base never sways.
	if(kind>=3 && kind!=6){
		float height=max(0.,VERTEX.y-.948);
		float side=sin(VERTEX.x*8.9+seed*TAU);
		float habit=.96+.191*sin(seed*53.)+.082*side;
		vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 flow=air_wind(at.xz,TIME-.13-.17*height,3.);
		float along=dot(street_phase(at.xz),vec2(32.,14.))+seed*TAU;
		float sway=sin(along-2.67*TIME+height*1.3);
		float ripple=sin(along*3.-6.35*TIME+height*4.2);
		vec2 bend=flow.xy*(.077+.037*sway)+vec2(-flow.y,flow.x)*(.035*height*ripple);
		VERTEX.y+=height*(habit-1.);
		VERTEX.xz+=height*(street_plane(MODEL_MATRIX,bend)+vec2(.112*cos(seed*26.+VERTEX.x*3.),.123*cos(seed*47.)));
		// The near-only stems settle inside the persistent rose canopy
		// before their patch is culled, including the ends of a bend.
		if(close_detail){
			float d=length(at-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
			VERTEX.y-=height*.72*smoothstep(11.,24.,d);
		}
		if(kind==4){
			VERTEX.z+=height*.17*sin(seed*37.+UV2.x*28.);
			int chart=int(floor(UV2.x));
			float rand=fract(fract(UV2.x)*33.47+seed*9.);
			tile=chart;
			if(chart<2){
				tile=rand<.18+lot.g*.49?1:0;
				if(rand>.91)tile=2;
			}
		}else if(kind==5 || kind==8){
			float rand=fract(UV2.y*.365+seed*9.);
			tile=rand<lot.g*.61?3:(rand<.51?2:(rand<.79?0:1));
		}
	}
	crown=clamp((VERTEX.y-.91)*2.17,.0,1.);
}
void fragment(){
	float gloss=.4;
	float occ=1.;
	vec3 rgb=tint;
	vec3 energy=vec3(.0);
	float wet=.0;
	float lamp=lot.b;
	float metal=.0;
	if(kind==4 || kind==5 || kind>=7){
		vec2 origin=vec2(float(tile%2),float(tile/2))*.5;
		vec2 chart=UV;
		if(kind==4 && tile!=3 && lot.r>.48)chart.x=1.-chart.x;
		vec2 uv=origin+.5*mix(vec2(.013),vec2(.985),chart);
		vec4 sample_color;
		if(kind==7){
			sample_color=vec4(texture(leaf,UV).rgb*vec3(.87,1.25,.93),texture(leaf_masks,UV).r);
		}else if(kind==4){
			sample_color=texture(clusters,uv);
		}else{
			sample_color=texture(petals,uv);
		}
		if(sample_color.a<.43)discard;
		rgb=sample_color.rgb;
		float flower=smoothstep(.0,.135,rgb.r-rgb.g);
		vec3 pink=mix(vec3(.92,.91,1.),vec3(.96,1.16,1.01),lot.g);
		pink*=mix(vec3(.84,.76,.86),vec3(1.,1.04,1.06),lot.r);
		vec3 foliage=mix(vec3(.45,.77,.57),vec3(.92,1.11,1.01),lot.r);
		rgb*=mix(foliage,pink,flower);
		// A few long beds share a cultivar, with different stages of
		// flowering rather than identical spacing and value.
		float season=smoothstep(.28,.83,lot.g);
		rgb=mix(rgb,vec3(rgb.r*.99,rgb.g*.65+rgb.r*.256,rgb.b*.43+rgb.r*.134),flower*season);
		occ=.38+.62*smoothstep(.0,.68,crown);
		if(kind==5){occ*=.52+.48*smoothstep(-.62,.13,normal.y);}
		if(kind==8){occ*=.47+.53*smoothstep(.23,.293,UV.y);}
		vec3 up=mat3(VIEW_MATRIX)*vec3(.0,1.,.0);
		vec3 face=dot(NORMAL,VIEW)<.0?-NORMAL:NORMAL;
		NORMAL=normalize(face+up*(kind==5?.16:.39));
		float detail=texture(plate,chart*vec2(1.72,.91)+lot.rr).r;
		gloss=.52+.13*flower-.34*detail-.12*lot.b;
		wet=smoothstep(.13,.23,detail)*smoothstep(.24,.7,crown)*.17;
		// Soft sky and reflected store light, with the warm return from
		// each real lantern. No solid-colour emission on petals.
		float li=clamp(dot(NORMAL,up)*.43+.53,.0,1.);
		energy=rgb*occ*(vec3(.14,.177,.235)+vec3(.817,.654,.445)*lamp*(.27+.8*li));
		rgb*=occ;
		RADIANCE=vec4(vec3(.035,.062,.091),.76);
	}else if(kind==6){
		energy=rgb*exposure;
		rgb*=.28;
		gloss=.24;
	}else if(kind==2 || kind==3){
		rgb=kind==2?texture(soil,local.xz*1.37).rgb*.47:tint;
		gloss=.81;
		occ=.54;
	}else{
		vec2 coord=vec2(local.x,local.y);
		if(abs(normal.y)>.61)coord=local.xz;
		if(abs(normal.x)>.61)coord=local.zy;
		vec3 steel=texture(plate,coord*vec2(.92,1.21)+lot.ra).rgb;
		vec3 drip=texture(plate,coord*vec2(1.74,.29)+lot.rr).rgb;
		float grain=smoothstep(.02,.17,steel.r);
		float streak=1.-smoothstep(.036,.139,drip.g);
		rgb*=.34+1.29*grain;
		rgb=mix(rgb,vec3(.161,.063,.019),streak*(.09+.29*lot.a));
		metal=.56-.27*streak;
		gloss=.27+.31*streak+.12*grain;
		if(kind==0){
			occ=(.61+.39*smoothstep(.0,.13,.916-local.y))*(.54+.46*smoothstep(.039,.101,abs(abs(local.x)-.601)));
			rgb*=occ;
		}
		energy=rgb*lamp*.32*vec3(1.,.72,.47);
		RADIANCE=vec4(vec3(.061,.078,.08),.72);
	}
	ALBEDO=rgb;
	METALLIC=metal;
	ROUGHNESS=clamp(gloss,.19,.91);
	CLEARCOAT=wet*planet_weather.y;
	CLEARCOAT_ROUGHNESS=.25;
	AO=occ;
	EMISSION=energy;
}
