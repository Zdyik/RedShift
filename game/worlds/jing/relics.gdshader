shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec4 stuff;
uniform bool photo = false;
uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 loc;
void vertex(){
	stuff = CUSTOM0;
	loc = VERTEX;
	if (photo && stuff.w>.31 && stuff.w<.43) {
		float depth = smoothstep(.7,12.,-loc.y);
		float phase = dot(loc.xz,vec2(.47,.21));
		VERTEX.xz *= 1.+(.168*sin(phase*2.1)+.083*sin(loc.y*1.84))*depth;
		VERTEX.y += 3.7*sin(phase*.89)*depth;
	}
	if (CUSTOM0.w > .46 && CUSTOM0.w < .56) {
		float seed = MODEL_MATRIX[3].x*.28+MODEL_MATRIX[3].z*.46;
		VERTEX.x += 3.*sin(TIME*.21+seed);
		VERTEX.y += 4.7*sin(TIME*.17+seed);
	}
}
void fragment(){
	vec3 tint=pow(COLOR.rgb,vec3(2.2));
	float metallic = stuff.y;
	if (stuff.w > .21 && stuff.w < .28) {
		tint *= .57+texture(rock,loc.xz*.225).rgb*1.85;
	} else if(stuff.w > .30 && stuff.w < .43){
		vec2 chart=vec2(loc.x+loc.z*.67,loc.y+loc.x*.12)*.17;
		tint *= .38 + texture(rock,chart).rgb*3.1;
		if (photo) {
			vec3 fissure = texture(cliff,vec2(loc.x+loc.z*.57,-loc.y)*vec2(.18,.085)).rgb;
			tint = mix(tint*.59,vec3(.84,.94,.97)*dot(fissure,vec3(.25,.63,.12)),.48);
		}
		vec2 relief=texture(rock_n,chart).xy-.5;
		NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(relief.x,relief.y,relief.x*.6,0.)).xyz*.85);
	} else {
		tint *= .94+.06*sin((loc.y+sin(loc.x*19.)*.01)*240.);
	}
	ALBEDO = tint;
	METALLIC = metallic;
	ROUGHNESS = stuff.x;
	EMISSION = tint * stuff.z * 12. * (.82+.18*sin(TIME*3.6+loc.y*4.));
	if(photo) EMISSION *= stuff.w>.46 ? .92 : .51;
}
