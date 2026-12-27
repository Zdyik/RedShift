// The glTF references a JPEG with no alpha. Restore the author's separate
// silhouette map so the leaf edges and notches also cut the shadow pass.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D leaf_diff : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_nor_gl : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_alpha : filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_rough : filter_linear_mipmap;
uniform bool trailing = false;
varying float local_y;
varying float exposure;
varying float age;

void vertex(){
	local_y = VERTEX.y;
	exposure=trailing?.87:smoothstep(.056,.49,length(VERTEX.xz)+.21*(VERTEX.y-.53));
	age=.5+.5*sin(29.1*VERTEX.x+13.7*VERTEX.z+4.8*VERTEX.y);
}

void fragment(){
	ALPHA = texture(leaf_alpha, UV).r;
	ALPHA_SCISSOR_THRESHOLD = mix(.46,.32,smoothstep(3.,14.,length(VERTEX)));
	vec3 tint = trailing ? COLOR.rgb : vec3(0.92, 1.0, 0.92);
	vec3 leaf = texture(leaf_diff, UV).rgb * tint;
	leaf*=mix(vec3(.79,.91,.98),vec3(1.13,1.,.81),age);
	ALBEDO = leaf*(.81+.22*exposure);
	NORMAL_MAP = texture(leaf_nor_gl, UV).rgb;
	NORMAL_MAP_DEPTH = 0.72;
	ROUGHNESS = clamp(texture(leaf_rough, UV).g, 0.37, 0.91);
	SPECULAR = 0.31;
	BACKLIGHT = leaf * vec3(0.45, 0.53, 0.24)*(.55+.52*exposure);
	AO = (trailing ? 0.95 : mix(0.70, 1.0, smoothstep(0.55, 1.31, local_y)))*(.76+.24*exposure);
}
