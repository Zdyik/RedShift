shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/local_air.gdshaderinc"

uniform sampler2D branch : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D blade : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D coverage : filter_linear_mipmap_anisotropic;
uniform sampler2D veins : hint_normal, filter_linear_mipmap_anisotropic;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 flow=air_wind(p.xz,TIME-.32*UV2.y,0.);
	float flutter=sin(3.81*TIME+dot(VERTEX,vec3(4.,3.,5.)));
	vec2 drift=flow.xy*(.071*UV2.y*UV2.y+.027*UV2.x*flutter);
	VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(drift.x,0.,drift.y);
}
void fragment(){
	if(UV2.x>.5){
		float dist=smoothstep(26.,145.,length(VERTEX));
		if(texture(coverage,UV,-.14).r<mix(.38,.28,dist))discard;
		vec3 tint=texture(blade,UV,-.14).rgb*vec3(.71,1.04,.83);
		tint*=.67+.55*UV2.y;
		if(!FRONT_FACING)NORMAL=-NORMAL;
		NORMAL_MAP=texture(veins,UV).rgb;
		NORMAL_MAP_DEPTH=.58-.37*dist;
		ALBEDO=tint;
		BACKLIGHT=tint*vec3(.64,.54,.29);
		ROUGHNESS=.69;
	}else{
		ALBEDO=texture(branch,UV).rgb*vec3(.59,.51,.46);
		ROUGHNESS=.88;
	}
	AO=.53+.42*UV2.y;
	SPECULAR=.21;
}
