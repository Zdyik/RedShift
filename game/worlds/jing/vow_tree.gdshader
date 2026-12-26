shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform bool photo = false;
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sprays : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec4 ink;

void vertex() {
	ink = CUSTOM0;
	p = VERTEX;
	float sway = sin(p.x*.62+TIME*.86)+sin(p.z*.23+TIME*1.43);
	if (ink.w>.6) {
		float h = mod(ink.y*17.-TIME*.81,17.);
		VERTEX.y += h;
		VERTEX.x += 1.65*sin(h+p.z*.26)+2.3*cos(TIME*.24);
		VERTEX.z += sin(h*.63+p.x*.24)+1.2*cos(TIME*.28);
	} else if (ink.w>.11 && ink.w<.24) {
		VERTEX.x += .18*sway;
		VERTEX.z += .081*cos(p.y*1.6+TIME*1.4);
		if(ink.w>.2) VERTEX.x += .14*sin(p.y*2.3+TIME*4.);
	}
}
void fragment() {
	vec3 paint = pow(COLOR.rgb,vec3(2.2));
	vec2 st = vec2(p.x+p.z*.79,p.y);
	float cavity = 1.;
	if(photo && ink.w>.29 && ink.w<.4) {
		vec2 uv = UV+vec2(.06*sin(UV.y*2.3+p.x*.54),0.);
		vec3 wood = texture(bark,uv).rgb;
		float ridge = vnoise3(p*vec3(3.1,.55,3.1));
		float damp = 1.-smoothstep(.07,3.6,p.y+1.69*ridge);
		float moss = smoothstep(.39,.72,damp*.54+ridge*.57+.14*vnoise3(p*12.));
		vec3 crust = texture(grain,p.xz*.73+p.y*.34).rgb;
		paint = mix(wood*(.51+.67*ridge)+paint*.16,crust*vec3(.38,.56,.21),moss);
		cavity = .61+.35*ridge;
		NORMAL = relief_normal(VERTEX,NORMAL,uv,texture(bark_n,uv).rg,.87);
	} else if(photo && ink.w>.11 && ink.w<.14) {
		vec4 mask = texture(sprays,UV,-.37);
		if(mask.a < .36) discard;
		paint *= .24+.84*mask.r/max(.01,mask.a);
		paint = mix(paint,vec3(.046,.029,.016),mask.g);
		BACKLIGHT = paint*vec3(.41,.26,.22);
	} else if(ink.w>.29 && ink.w<.4) {
		paint *= .53+texture(grain,st*vec2(.71,.091)).rgb*1.85;
		paint *= .84+.16*sin(st.x*16.+sin(p.y*.8+st.x)*1.7);
	} else if (ink.w>.11 && ink.w<.19) {
		paint *= .54+texture(grain,st*vec2(.37,.29)).r*1.81;
		paint += vec3(.19,.066,.074)*pow(1.-abs(dot(NORMAL,VIEW)),2.);
	}
	if (photo && ink.w<.1 && ink.y<.1) paint *= .54+texture(bark,UV*.91).g*3.1;
	AO = cavity;
	ALBEDO = paint;
	ROUGHNESS = ink.x;
	METALLIC = ink.w>.6 ? 0. : ink.y;
	EMISSION = paint * ink.z * (photo ? 2. : 12.);
}
