shader_type spatial;
uniform sampler2D hide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 material;
varying vec3 o;
void vertex(){
	material = CUSTOM0.xyz;
	o = VERTEX;
}
void fragment(){
	float grain = texture(hide,(o.xy+o.z*vec2(.19,.7))*6.).r;
	vec3 leather = pow(COLOR.rgb,vec3(2.2));
	ALBEDO = leather*(.76+grain*2.1);
	ROUGHNESS = clamp(material.x+.17-grain*.38,.19,.94);
	METALLIC = material.y;
	EMISSION = leather*vec3(1.,.59,.27)*material.z*3.;
}
