shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "res://shaders/common.gdshaderinc"

uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 shop;
varying vec3 n;
varying flat float seed;
varying flat float sleeve;

void vertex() {
	seed=INSTANCE_CUSTOM.z;
	shop=VERTEX;
	n=NORMAL;
	sleeve=float(COLOR.b>.5 || (COLOR.r>.7 && COLOR.g<.2));
	// Each jacket has a small, fixed set between its two seats. Neither
	// end, the beads nor the angular screws can move off the socket.
	if (sleeve>.5) {
		float t=clamp((VERTEX.x-.18)/1.64,0.,1.);
		float s=seed*TAU;
		VERTEX.yz+=sin(t*PI)*vec2(-.003+.0023*sin(s+7.4*t),.0032*cos(s-3.*t));
	}
}

void fragment() {
	// The circumferential chart wraps under the tube. Repair marks and
	// runs use shop dimensions and survive floating-origin shifts.
	vec2 chart=mix(local_chart(shop,n),vec2(UV.y,.29*UV.x),sleeve);
	vec2 offset=vec2(seed*5.21,seed*2.197);
	vec2 patina=chart*1.29+offset;
	vec3 oxide=texture(flaking,patina).rgb;
	vec3 arm=texture(flaking_arm,patina).rgb;
	vec3 steel=texture(scraped,chart*vec2(.79,1.8)+offset.yx).rgb;
	float film=texture(deposits,chart*2.42+offset).r;
	float run=texture(deposits,chart*vec2(5.24,.84)+offset.yx).r;
	float scratch=texture(scratches,chart*vec2(1.12,3.3)+offset).r;
	float width=max(.00001,length(fwidth(chart)));
	float close=1.-smoothstep(.0013,.008,width);
	float upward=max(0.,n.y);
	float foot=1.-smoothstep(.08,.29,shop.y);
	float welded=COLOR.b;
	float to_joint=min(abs(shop.x-.153),abs(shop.x-1.847));
	float fire=sleeve*(1.-smoothstep(.009,.043+.049*film,to_joint));
	float socket=sleeve*(1.-smoothstep(.086,.122,min(shop.x,2.-shop.x)));
	float pocket=max(foot*.77,COLOR.g)+.32*fire+.22*socket;
	float buff=COLOR.r*(.17+.83*smoothstep(.16,.82,n.y))*(1.-.72*fire);
	float rub=clamp(buff*(.6+film+steel.r*1.9)+close*.76*scratch,0.,1.);
	float attack=(oxide.r-oxide.b)*.91+run*.18+film*.24+.19*pocket-.18*rub;
	float rust=smoothstep(.337,.483,attack)*(1.-.43*welded);
	// A repair has a dark heat-affected strip on each side and a raised
	// run of successive, partly remelted pools along the physical bead.
	float across=to_joint/.011;
	float beat=UV.x*210.+across*across*2.87+sin(UV.x*31.+seed*8.)*1.65
		+.71*sin(UV.x*77.+2.1*seed)+film;
	float ripple=welded*close*(.52+.48*sin(beat))*(.63+run+film*.56);
	float wet=clamp(.21*passing_mist(.026)+planet_weather.y*.62+planet_weather.x*.18,0.,1.);
	vec3 mill=vec3(.045,.05,.049)*(.63+3.1*steel.g+film*.55);
	vec3 metal=mix(mill,vec3(.26,.251,.218)*(.61+steel.r*2.42),.61*rub);
	metal=mix(metal,vec3(.031,.021,.017),fire*.66);
	metal=mix(metal,vec3(.127,.102,.084)*(.67+steel.g+ripple*.42),welded);
	vec3 scale=oxide*vec3(.422,.256,.157)*(.61+run);
	ALBEDO=mix(metal,scale,rust)*(1.-.31*pocket-.23*wet);
	METALLIC=clamp(.54+.34*rub+.17*welded-.5*pocket,.21,.94)*(1.-.94*rust);
	AO=clamp(arm.r-.23*pocket,.5,1.);
	NORMAL=relief_normal(VERTEX,NORMAL,patina,texture(flaking_n,patina).rg,
		(.68+.65*rust-.27*rub)*(.38+close*.62));
	NORMAL=bump_dd(VERTEX,NORMAL,ripple,.00059);
	float rough=mix(.551-.27*rub-.025*welded+.16*film,arm.g*.87,rust);
	ROUGHNESS=filtered_roughness(clamp(rough-wet*(.14+.064*upward),.19,.89),NORMAL);
}
