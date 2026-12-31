// The local shop light in weather.gd and reflected signs use the same
// linear mix. The latter has a separate gain for the luminous surface.
vec3 shop_spill(vec3 ink) {
	return 1.34*mix(vec3(.92,.796,.67),clamp(ink,vec3(0.),vec3(1.)),.82);
}

vec3 shop_print(vec3 art,vec3 ink) {
	float y=dot(art,vec3(.213,.715,.072));
	// Let the individual shop colour show through the diffuser. Preserve
	// black print and the white core of bright channel lettering.
	vec3 pigment=clamp(ink,vec3(0.),vec3(1.));
	float key=smoothstep(.018,.31,y)*(1.-smoothstep(.59,1.82,y));
	vec3 lamp=art*(1.42+.75*smoothstep(.16,.9,y));
	lamp+=pigment*(.035+.46*key);
	return lamp/(1.+.36*max(.0,y-1.14));
}
