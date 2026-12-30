// Poly Haven paint and lime plaster. Only the colour images are sRGB.
// Sample the mask in part space, never screen space or the moving origin.
uniform sampler2D scoring : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flake : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaked_wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flake_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D spall : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D spall_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D spall_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D spall_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pits : repeat_enable, filter_linear_mipmap;
uniform sampler2D pits_n : hint_normal, repeat_enable, filter_linear_mipmap;

// An oxide film dulls the metal in hollows. Repeated rubbing thins that
// film at the rim, so that only the exposed casting catches a warm glint.
void cast_metal(vec2 q,float contact,float deposit,float fade,
		inout vec3 color,inout float gloss_roughness,inout float metallic,inout float height) {
	float grit = texture(pits,q*1.37).r;
	float cuts = texture(scoring,q).r;
	float freckles = texture(spall_arm,q*.83).r;
	float pools = vnoise2(q*6.84+grit*.53);
	float bloom = texture(spall_arm,q*3.7).g;
	float spots = vnoise2(q*29.7+grit*1.4);
	float scale = smoothstep(.47,.99,.66*pools+.45*grit+.33*(1.-freckles)+.32*deposit-.42*contact+.37*(spots-.5)+.23*(bloom-.65));
	vec3 bronze = mix(color*.71,vec3(.44,.247,.077),.23+.39*contact);
	vec3 oxide = mix(vec3(.016,.022,.014),vec3(.045,.105,.082),smoothstep(.43,1.19,pools*.64+grit*.32+spots*.45));
	vec3 finish_color = mix(bronze,oxide,scale)*(.53+.48*freckles+.21*cuts);
	color = mix(color,finish_color*(1.-.38*deposit),fade);
	gloss_roughness = mix(gloss_roughness,clamp(.39+scale*.34+grit*.15-.22*contact,.24,.91),fade);
	metallic = mix(metallic,.82-scale*.73,fade);
	height += fade*(.00091*grit-.00078*cuts+.0016*freckles+.00052*scale);
}

float near_cut(vec4 d) {
	return min(min(d.x,d.y),min(d.z,d.w));
}
float outer_cut(vec4 d) {
	return near_cut(mix(d,vec4(1.),lessThan(d,vec4(0.))));
}
float inner_cut(vec4 d) {
	return near_cut(mix(vec4(1.),-d-.25,lessThan(d,vec4(0.))));
}

// Distance along the pendulum's striking arc, a wider oil stain where
// fingers grip the knocker, and a washed trail running down from the plate.
vec3 knocker_wear(vec2 st,float grain) {
	vec2 q = vec2(abs(st.x)-.189,st.y);
	float rim = length(q);
	float finger = 1.-smoothstep(.083,.254,rim+.032*grain);
	float arc = abs(length(q+vec2(.0,.106))-.099);
	float strike = (1.-smoothstep(.002,.019,arc+.009*grain))*(1.-smoothstep(-.174,-.10,q.y));
	float stain = (1.-smoothstep(.008,.069,abs(q.x+.018*grain)))
		*smoothstep(-.68,-.21,q.y)*(1.-smoothstep(-.18,-.14,q.y));
	return vec3(strike,finger,stain);
}
