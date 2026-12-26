shader_type spatial;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D paper : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 face;
varying flat float offset;
void vertex(){
	face = vec2(VERTEX.x*sign(NORMAL.z),-VERTEX.y)+.5;
	offset = COLOR.a;
}
void fragment(){
	vec2 q = face*.985+.0075;
	vec3 ink = texture(sheet,vec2(q.x*.25+offset,q.y)).rgb;
	vec2 fibre = texture(paper,q*vec2(1.,2.)).rg*2.-1.;
	float rain = smoothstep(.49,.96,q.y+.077*sin(q.x*19.));
	float wet = (.31+.41*rain)*(.91+.31*fibre.x);
	ALBEDO = ink*(1.-.28*rain);
	ROUGHNESS = .91-.59*wet;
	NORMAL = normalize(NORMAL+vec3(fibre,0.)*.18);
}
