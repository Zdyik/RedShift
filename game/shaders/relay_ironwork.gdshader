// Cast iron in the splash zone: oxide in the pits, rubbed steel on the
// shoulders and washers, rough non-metallic rubber beneath the flange.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_slope : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 stock;
varying vec2 finish;
varying vec2 chart;
void vertex(){
	stock=COLOR.rgb;
	finish=CUSTOM0.xy;
	chart=VERTEX.xz+VERTEX.y*vec2(.24,.16);
}
void fragment(){
	float px=max(length(fwidth(chart)),.0001);
	float near=1.-smoothstep(.015,.08,px);
	vec2 uv=chart*.86;
	float grain=clamp((texture(metal_scan,uv).g-.067)*9.,-.6,.68);
	float salt=vnoise2(chart*vec2(6.4,12.6));
	float iron=smoothstep(.16,.66,finish.y);
	float abrasion=clamp((.57-finish.x)*3.15,0.,1.);
	float oxide=smoothstep(.58,.925,salt-grain*.44-.24*abrasion)*iron;
	float pits=smoothstep(.29,.57,-grain)*near;
	vec3 metal=pow(stock,vec3(2.2))*(.85+.24*salt+grain*.68);
	ALBEDO=mix(metal,vec3(.129,.047,.017)*(.83+.35*grain),oxide*.91);
	METALLIC=finish.y*(1.-.94*oxide);
	AO=clamp(.72+.28*iron-.21*pits-.27*oxide,.39,1.);
	AO_LIGHT_AFFECT=.41;
	float relief=near*(salt*.00092-pits*.00063);
	NORMAL=bump_dd(VERTEX,NORMAL,relief,1.);
	NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(metal_slope,uv).rg,near*iron*(.71-.42*abrasion));
	float rough=finish.x+grain*.155+oxide*.22-.106*abrasion;
	ROUGHNESS=filtered_roughness(clamp(rough,.22,.89),NORMAL);
	SPECULAR=.4;
}
