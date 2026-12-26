shader_type spatial;
render_mode cull_disabled;
uniform sampler2D linen : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

void vertex(){
	float t = UV.y;
	float x = UV.x;
	float wind = TIME * 1.32 + float(INSTANCE_ID) * 1.37;
	float phase = x * 18. + t*1.8 + t * sin(wind - t * 3.72);
	float flutter = cos(x * 4. + wind * 1.3 - t * 5.4);
	float fold = .074 * sin(phase) + .022 * sin(2. * phase + .6);
	VERTEX.z += (.32 + t) * fold + .137 * t * flutter;
	VERTEX.x += t * (.088 + .044 * sin(phase*.4 + wind));
	VERTEX.y += t * (.035 * flutter + abs(x-.5) * .24);
	NORMAL = normalize(vec3(-.64*cos(phase)-.22*cos(phase*2.+.6),.12*flutter,1.));
}

void fragment(){
	vec2 h = (UV-.5) * vec2(1.78,3.1);
	vec2 p = h + vec2(0.,.14);
	float r = length(p);
	float a = atan(p.y,p.x+.0001);
	float w = max(.0008,length(fwidth(p))*.56);
	vec2 hem = vec2(.89,1.55)-abs(h);
	float d = min(hem.x,hem.y);
	float border = min(abs(d-.052),abs(d-.11)-.009);
	float inner = min(abs(r-.335),abs(r-.423)-.01);
	float cog = max(abs(r-.47)-.062,cos(24.*a)*.12);
	float rays = r*(.37+abs(sin(a*4.)));
	float star = min(abs(r-.12),max(abs(rays-.21),.125-r));
	float finial = abs(abs(p.x)+abs(p.y)*.68-.714);
	float crest = min(min(inner,star),min(cog,finial));
	float gilded = 1.-smoothstep(.008,.014+w,min(border,crest));
	float fibre = texture(linen,UV*vec2(1.8,3.1)).r;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = mix(COLOR.rgb,vec3(.39,.25,.112),gilded)*(.58+1.6*fibre);
	ROUGHNESS = .94-.42*gilded;
	METALLIC = gilded*.38;
}
