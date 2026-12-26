shader_type spatial;
render_mode cull_disabled;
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
	if(ink.w>.29 && ink.w<.4) {
		paint *= .53+texture(grain,st*vec2(.71,.091)).rgb*1.85;
		paint *= .84+.16*sin(st.x*16.+sin(p.y*.8+st.x)*1.7);
	} else if (ink.w>.11 && ink.w<.19) {
		paint *= .54+texture(grain,st*vec2(.37,.29)).r*1.81;
		paint += vec3(.19,.066,.074)*pow(1.-abs(dot(NORMAL,VIEW)),2.);
	}
	ALBEDO = paint;
	ROUGHNESS = ink.x;
	METALLIC = ink.w>.6 ? 0. : ink.y;
	EMISSION = paint * ink.z * 12.;
}
