shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/air_field.gdshaderinc"
#include "workshop.gdshaderinc"
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mould : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D silk : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D chips : repeat_enable, filter_linear_mipmap_anisotropic;
varying flat int kind;
varying flat vec2 casting;
varying flat vec2 seed;
varying vec3 p;
varying vec3 axis;

void vertex(){
	kind=int(round(CUSTOM0.w*32.));
	casting=CUSTOM0.xy;
	p=VERTEX;
	axis=NORMAL;
	seed=INSTANCE_CUSTOM.xy;
	if(UV.x>320.){
		float d=UV.x-512.-p.y;
		float a=TIME*1.92+UV.x;
		vec3 gust=air_wind(vec2(UV.x,UV.x*.73),TIME,0.);
		float angle=.067*sin(a)+.087*gust.z;
		vec2 side=vec2(.8,.6);
		float bend=sin(angle), contraction=cos(angle)-1.;
		VERTEX.xz+=(UV.y*contraction+d*bend)*side;
		VERTEX.y+=UV.y*bend-d*contraction;
		float along=dot(side,NORMAL.xz);
		NORMAL.xz+=(along*contraction-NORMAL.y*bend)*side;
		NORMAL.y+=along*bend+NORMAL.y*contraction;
	}else if(kind==6){
		// Phase on the 512 m weather grid. The knot is pinned, the light
		// cloth can sweep up in a gust or fall under its own weight.
		float u=UV2.x;
		vec3 wind=air_wind((MODEL_MATRIX*vec4(VERTEX,1.)).xz,TIME-u*.51,0.);
		float phase=TIME*3.82-8.91*u+UV2.y;
		float bow=sin(phase)+.31*sin(phase*2.07+UV.x*1.87);
		vec3 across=vec3(-wind.y,.0,wind.x);
		float lift=.36+.43*wind.z;
		VERTEX.xz+=wind.xy*(2.65+.153*bow)*u;
		VERTEX.y+=u*(1.44*lift+.167*bow);
		VERTEX+=across*u*(.537*bow+sin(UV2.y)*1.29);
		NORMAL=normalize(vec3(1.,.33*bow+.45*wind.z,.42*cos(phase)+.61*UV.x));
	}
}

void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 col=pow(COLOR.rgb,vec3(2.2));
	float rough=casting.x;
	float metal=casting.y;
	float fine=1.-smoothstep(.013,.116,length(fwidth(p)));
	float wet=pore_wetness(.39+.44*max(.0,axis.y));
	vec2 chart=local_chart(p,axis);
	float occ=1.;
	vec3 light=vec3(0.);
	float h=.0;
	if(kind==0){
		// A polished saddle in each bearing, dark scale on the sheltered
		// flanks. Scratches run around the stock, including over the weld.
		vec2 st=(UV.x>320.?chart:UV)*.69+seed*2.875;
		float run=texture(wear,st*vec2(2.7,.47)).r;
		vec3 forge=texture(oxide,st*.34).rgb;
		float bruise=vnoise3(p*7.81+vec3(seed,seed.x));
		float grain=texture(chips,st*1.09).g;
		float rub=smoothstep(.79,.98,abs(UV2.x))*(1.-smoothstep(-.91,-.15,UV2.y));
		float rust=smoothstep(.41,.88,bruise*.68+forge.r*.77+.21*seed.x)*(1.-rub);
		col*=.253+.39*run+.21*grain+.24*bruise+.123*seed.y;
		col=mix(col,forge*vec3(.52,.32,.26),.34*rust);
		col=mix(col,vec3(.283,.257,.211),.42*rub);
		rough+=.204*(run-.5)+.16*rust-.154*rub;
		metal-=.39*rust;
		h=.0034*run+.003*grain+.0027*forge.r+.006*bruise;
		occ=1.-.51*rub;
	}else if(kind==3 || kind==4){
		vec2 st=chart*.5;
		vec3 dust=texture(rock,st).rgb;
		col*=.41+2.66*dust;
		n=relief_normal(VERTEX,n,st,texture(rock_n,st).rg,.83*fine);
		float moss=smoothstep(.47,.85,.56*vnoise3(p*1.87)+dust.g+max(0.,.29-p.y*.12));
		col=mix(col,col*vec3(.46,.58,.21),moss);
		if(kind==4){
			vec4 mask=texture(mould,UV2);
			col*=.64+.41*mask.b+.48*mask.a;
			occ=.38+.62*mask.b;
			n=relief_normal(VERTEX,n,UV2,mask.rg,1.13*fine);
			h=.026*mask.a+.018*mask.b;
		}
	}else if(kind==6){
		vec2 st=UV*vec2(.218,.986)+vec2(.768,0.);
		vec3 fabric=texture(silk,st).rgb;
		float rip=texture(chips,UV*vec2(.39,.74)).r;
		float edge=abs(UV.x-.5);
		if(rip<.62*smoothstep(.6,.99,UV.y)*smoothstep(.23,.44,edge))discard;
		col*=.96+2.62*dot(fabric,vec3(.47,.37,.16));
		col=mix(col,vec3(.51,.21,.048),.64*(1.-smoothstep(.008,.028,abs(edge-.413))));
		BACKLIGHT=.64*col;
		light=.061*col;
	}else if(kind==7){
		light=vec3(3.15,1.34,.33);
	}else{
		vec2 st=chart*.96;
		float spot=texture(wear,st*1.6).r;
		float rub=kind==2?.85:.25;
		bronze_skin(st,rub,.91,col,rough,metal,h);
		float pit=texture(oxide,st*.71).g;
		col*=.55+.35*spot+.55*pit;
		h+=.00281*pit+.0021*spot;
		if(kind==5){
			vec4 mask=texture(mould,UV2);
			float wax=mask.a*fine;
			col=mix(col,vec3(.51,.288,.083)*(.59+.73*spot),clamp(1.49*wax,.0,.92));
			n=relief_normal(VERTEX,n,UV2,mask.rg,.74*fine);
			rough+=.047-.17*wax;
			h+=.012*mask.a+.006*mask.b;
			occ=.34+.66*mask.b;
		}
	}
	n=bump_dd(VERTEX,n,h,.63*fine);
	NORMAL=n;
	ALBEDO=col*(1.-.213*wet);
	EMISSION=light;
	AO=occ;
	ROUGHNESS=filtered_roughness(clamp(rough-.159*wet,.21,.917),n);
	METALLIC=clamp(metal,.0,.97);
}
