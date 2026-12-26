shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D concrete_floor_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_r : repeat_enable, filter_linear_mipmap;

varying vec3 pebble;
varying vec3 axis;
varying flat vec3 tint;
void vertex(){
	pebble=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	pebble.xz+=MODEL_MATRIX[3].xz;
	axis=NORMAL;
	tint=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	vec2 uv=local_chart(pebble,axis)*.44;
	float s=texture(concrete_floor_d,uv).g;
	float moss=texture(concrete_floor_d,uv*.31+.4).g;
	float wet=1.-smoothstep(.035,.135,pebble.y+.124*(moss-.24));
	float grain=clamp(.42+2.37*s,.5,1.85);
	float lichen=smoothstep(.18,.30,moss+.54*(s-.24))*smoothstep(.08,.76,axis.y);
	ALBEDO=mix(tint,vec3(.068,.106,.024),lichen*.8)*grain*(1.-wet*.43);
	AO=mix(.47,1.,smoothstep(-.025,.21,pebble.y));
	AO_LIGHT_AFFECT=.41;
	NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(concrete_floor_n,uv).rg,.91-.67*wet);
	ROUGHNESS=filtered_roughness(texture(concrete_floor_r,uv).r-.57*wet,NORMAL);
	SPECULAR=.36;
}
