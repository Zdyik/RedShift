shader_type spatial;
render_mode cull_disabled;
// Diffuse footprint for the signed distance field only. A voxel sees a mix
// of stalks and soil, not the bare soil normally hidden by individual blades.
// Linear reflectances for exposed earth, masonry and the four plant habitats.
void fragment() {
	vec4 cover=COLOR;
	float total=dot(cover,vec4(1.));
	vec3 plants=cover.r*vec3(.090,.131,.072)
		+cover.g*vec3(.065,.090,.057)
		+cover.b*vec3(.096,.103,.075)
		+cover.a*vec3(.088,.107,.072);
	vec3 bed=mix(vec3(.095,.078,.056),vec3(.121,.119,.113),smoothstep(.05,.8,UV.y));
	bed=mix(vec3(.067,.061,.058),bed,smoothstep(1.8,4.1,UV.x));
	vec3 mixed=mix(bed,plants/max(.001,total),min(.94,total));
	ALBEDO = mixed;
	ROUGHNESS=1.;
}
