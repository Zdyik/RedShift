shader_type spatial;
// Bridge-local Y starts at the walking surface, 11.5 cm above the mean water.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
varying vec3 pt;
varying flat vec3 finish;
void vertex(){
	pt=VERTEX;
	finish=CUSTOM0.xyz;
}
void fragment(){
	vec2 uv=UV*.91+vec2(.07*sign(pt.x),.137);
	float scale=1.-smoothstep(.013,.126,length(fwidth(UV)));
	float grain=texture(metal_plate_02_d,uv).g;
	float patina=texture(metal_plate_02_r,uv).r;
	vec2 xy=texture(metal_plate_02_n,uv).rg;
	float palm=smoothstep(.95,1.05,pt.y)*smoothstep(.46,.81,finish.y);
	float salt=vnoise2(vec2(pt.z*4.4,pt.y*17.));
	float streak=vnoise2(vec2(pt.z*48.,pt.y*2.2));
	float line=pt.y+.095+.034*(salt-.5)+.013*(streak-.5);
	float wet=1.-smoothstep(-.016,.038,line);
	float scale_mark=1.-smoothstep(.002,.015,abs(line-.032));
	float brass=smoothstep(.49,.8,finish.y);
	float joint=1.-smoothstep(.06,.16,abs(mod(pt.z+.89,1.78)-.89));
	float verdigris=brass*joint*(1.-palm)*smoothstep(.23,.67,.49*salt+.38*patina+.32*streak);
	vec3 body=pow(COLOR.rgb,vec3(2.2))*(.76+.89*grain+.17*streak);
	body=mix(body,vec3(.041,.114,.10),verdigris*.64);
	body*=1.-.52*wet-.14*joint;
	body+=vec3(.064,.071,.062)*scale_mark*(.16+.84*streak);
	NORMAL=relief_normal(VERTEX,NORMAL,uv,xy,scale*(.54-.32*palm));
	float polish=clamp(finish.x+.29*(patina-.52)-.11*palm-.15*wet,.155,.85);
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	vec3 gloss=skylight(reflected,polish*5.67+.38);
	ALBEDO=body;
	METALLIC=finish.y*(1.-.62*verdigris);
	ROUGHNESS=filtered_roughness(polish,NORMAL);
	AO=1.-.21*joint-.22*wet;
	AO_LIGHT_AFFECT=.64;
	EMISSION=gloss*(mix(vec3(.018),body,METALLIC)*.74+fres*.14)
		+vec3(.007,.036,.042)*wet+body*finish.z*8.;
}
