shader_type spatial;
render_mode cull_disabled;
uniform sampler2D linen : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D weave : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sheet0 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet1 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet2 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet3 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet4 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet5 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat int design;

void vertex(){
	design = int(round(COLOR.a*32.));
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

vec3 silk(int page, vec2 p, vec2 dx, vec2 dy){
	if (page == 0) return textureGrad(sheet0,p,dx,dy).rgb;
	if (page == 1) return textureGrad(sheet1,p,dx,dy).rgb;
	if (page == 2) return textureGrad(sheet2,p,dx,dy).rgb;
	if (page == 3) return textureGrad(sheet3,p,dx,dy).rgb;
	if (page == 4) return textureGrad(sheet4,p,dx,dy).rgb;
	return textureGrad(sheet5,p,dx,dy).rgb;
}

void fragment(){
	// The civic collections are cut in thirds. The five flying creatures
	// occupy one last, wider sheet, ordered like the destinations.
	int page = min(design/3,5);
	float cols = page==5 ? 5. : 3.;
	float col = float(design-page*3);
	vec2 scale = vec2(1./cols,1.);
	vec2 guard = clamp(fwidth(UV)*.69,vec2(.024,.006),vec2(.10));
	vec2 uv = (clamp(UV,guard,1.-guard)+vec2(col,0.))*scale;
	vec3 yarn = silk(page,uv,dFdx(UV)*scale,dFdy(UV)*scale);
	vec2 warp = UV*vec2(1.78,3.1);
	float thread = texture(linen,warp).r;
	float gold = smoothstep(.05,.28,yarn.r-yarn.b)*smoothstep(.067,.28,yarn.g);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = yarn*clamp(.76+thread*.86,.75,1.22);
	ROUGHNESS = .89-.42*gold;
	METALLIC = gold*.46;
	NORMAL_MAP = texture(weave,warp).rgb;
	NORMAL_MAP_DEPTH = .24+.14*gold;
}
