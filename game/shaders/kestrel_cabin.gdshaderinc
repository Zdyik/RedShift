// Linear irradiance stored as sqrt(RGB) on a half-metre grid. The interior
// liner and floors all use the same vessel-local coordinates.
uniform sampler3D cabin_rgb : filter_linear, repeat_disable;
uniform float cabin_gain = 0.0;
vec3 cabin_bounce(vec3 p, vec3 n, vec3 albedo) {
	vec3 st = (p + .18*n + vec3(8.25,0.,41.25))/vec3(16.5,9.,75.);
	vec3 light = texture(cabin_rgb,st).rgb;
	vec3 irradiance = min(light*light,vec3(.19));
	return irradiance * mix(albedo,sqrt(max(vec3(0.),albedo)),.54) * cabin_gain;
}

#ifdef KESTREL_PASSAGE
// xyz scales the illumination in day, night and emergency modes. w enables
// the original corridor layout. Both the floor and the three wall sections
// use vessel metres even when the ship moves or a material is replaced.
instance uniform vec4 passage_light : instance_index(11) = vec4(0.);

// Bays follow SPANS in art/passage.py. Return the offset from the lamp
// centre and half of the pitch, keeping the gaps at the hatches unlit.
vec2 passage_bay(float z) {
	vec3 span = z < -18.92 ? vec3(-24.68, -19.98, 2.) :
		(z < -5. ? vec3(-17.86, -6.06, 5.) :
		(z < 9.5 ? vec3(-3.94, 8.44, 5.) : vec3(10.56, 15.75, 2.)));
	float step_z = (span.y-span.x)/span.z;
	float center = clamp(floor((z-span.x)/step_z), 0., span.z-1.)+.5;
	return vec2(z-span.x-center*step_z,.5*step_z);
}
#endif
