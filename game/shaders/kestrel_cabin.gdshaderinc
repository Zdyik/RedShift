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
