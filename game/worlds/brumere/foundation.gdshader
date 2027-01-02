shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "workshop_sheet.gdshaderinc"
uniform sampler2D freestone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D worn_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
varying vec3 side;
varying flat float seed;

void vertex(){
	seed=INSTANCE_CUSTOM.z;
	pos=VERTEX;
	side=NORMAL;
	// Drop or knock back a few exposed stones. Use their original
	// roughness key so even split normals stay together along each cut.
	if(UV2.x<.5 && VERTEX.y>.14){
		float low=1.-step(.3,VERTEX.y);
		float movement=hash12(vec2(seed,UV2.y));
		VERTEX.y-=(.005+.009*low)*movement;
		VERTEX.z+=.017*low*(.5-movement);
	}
}

void fragment(){
	vec2 p=local_chart(pos,normalize(side));
	vec2 uv=p*.97+seed*2.8;
	float detail=1.-smoothstep(6.,22.,length(VERTEX));
	float dust=texture(silt,uv*2.38).r;
	float pits=texture(grime,uv*1.92).g;
	float contact=1.-smoothstep(.121,.147+.06*pits,pos.y);
	float water=pore_wetness(.41+.37*dust+.16*contact);
	float under=max(-side.y,0.);
	if(UV2.x<.5){
		vec3 cut=workshop_sheet(freestone,p*vec2(.91,-1.19),vec2(41.,19.)*seed);
		float salt=smoothstep(.23,.57,pits+.49*dust);
		float stain=1.-smoothstep(.13,.189+.138*dust+.082*pits,pos.y);
		float moss=smoothstep(.22,.59,.74*dust+.71*pits)*stain;
		float root=1.-smoothstep(.12,.22,pos.z);
		float wet=water*(.31+.52*stain);
		vec3 rock=vec3(.253,.219,.183)*UV2.y*(.57+1.67*pits+.38*dust)*cut;
		rock*=mix(vec3(1.),vec3(.42,.51,.34),moss);
		rock*=1.-.24*stain-.28*under-.22*wet;
		rock+=vec3(.114,.112,.083)*salt*detail*(1.-.78*contact);
		ALBEDO=rock;
		NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(worn_n,uv*1.92).rg,detail*(1.43-.49*wet));
		NORMAL=bump_dd(VERTEX,NORMAL,detail*(.0027*cut.g+.006*pits-.004*moss),1.);
		ROUGHNESS=filtered_roughness(.81-.37*wet-.15*salt,NORMAL);
		AO=(1.-.43*contact)*(1.-.27*root*stain);
	}else{
		bool bore=UV2.x>1.5 && UV2.x<2.5;
		float lip=step(2.5,UV2.x);
		float edge=smoothstep(.35,.98,side.y);
		vec3 peel=texture(flaking,uv*1.47).rgb;
		float patch=texture(silt,uv*.85+vec2(3.8,1.71)).g;
		float scale=smoothstep(.319,.499,peel.r-peel.b+.16*dust+.086*patch+.036*contact-.023*edge);
		float scratch=texture(scraped,uv*1.8).g;
		float polish=clamp(.17*edge+.21*lip+.45*scratch,.0,.92)*(1.-scale);
		vec3 ox=vec3(.032,.022,.016)+peel*vec3(.211,.176,.147);
		vec3 metal=mix(vec3(.061,.056,.053)*(.66+2.2*pits),vec3(.235,.219,.198),polish);
		float wet=water*(.38+.53*edge);
		float shade=bore ? .056+.28*smoothstep(.139,.219,pos.z)*step(.14,pos.y) : 1.-.32*under;
		ALBEDO=mix(metal,ox,scale)*shade*(1.-.25*wet);
		METALLIC=bore ? .0 : (.39+.51*polish)*(1.-.93*scale);
		NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(flaking_n,uv*1.47).rg,detail*(.41+.52*scale));
		ROUGHNESS=filtered_roughness(bore ? .92 : .495+.23*scale+.082*patch-.17*polish-.112*wet,NORMAL);
		AO=shade*(1.-.26*contact);
	}
	AO_LIGHT_AFFECT=.33;
}
