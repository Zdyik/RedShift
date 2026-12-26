shader_type spatial;
render_mode unshaded;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
void vertex(){
	UV = vec2(VERTEX.x+.5,.5-VERTEX.y);
}
void fragment(){
	vec2 uv = clamp(UV,vec2(.009),vec2(.991));
	uv.x = (uv.x+round(COLOR.a*3.))*.25;
	vec3 ink = texture(atlas,uv).rgb;
	float row = UV.y*450.;
	float mask = 1.-smoothstep(.2,.7,fwidth(row));
	float bars = .89+.11*cos(row*6.283);
	float refresh = 1.-smoothstep(.0,.12,fract(UV.y*.54-TIME*.13+COLOR.a));
	ALBEDO = ink * mix(1.,bars,mask) * (1.64 + refresh*.22);
}
