shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D vein : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
varying float height;
varying float wetness;
void vertex(){
	height = VERTEX.y;
	wetness = fract(MODEL_MATRIX[0].x*11.73);
	float d = distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz, MODEL_MATRIX[3].xyz);
	VERTEX.y -= .32*smoothstep(25.,37.,d);
}
void fragment(){
	vec3 bark = texture(skin,UV).rgb;
	vec2 mask = texture(arm,UV).rg;
	float dry = smoothstep(.01,.151,height+.017*mask.x);
	float moss = (1.-dry)*smoothstep(.05,.14,bark.g+wetness*.05);
	ALBEDO = mix(bark*vec3(1.05,.97,.84), vec3(.053,.079,.028)*(.35+bark.g*4.),.54*moss)*(.48+.52*dry);
	AO = mask.x*(.41+.59*dry);
	AO_LIGHT_AFFECT=.37;
	SPECULAR=.27;
	ROUGHNESS=clamp(mask.y-.16*(1.-dry),.46,.96);
	NORMAL_MAP=texture(vein,UV).rgb;
}
