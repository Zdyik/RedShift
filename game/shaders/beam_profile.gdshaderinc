// Convolve a narrow radiance distribution with the projected pixel footprint.
// At distance its peak falls as it spreads. Never turn the whole strip white.
float beam_lobe(float v, float sigma, float footprint) {
	float variance = sigma*sigma + .08333*footprint*footprint;
	return sigma*inversesqrt(variance)*exp(-.5*v*v/variance);
}
vec3 beam_scatter(vec3 hue, float v, float px, float axial, float density, float waist) {
	float peak = max(.0001,max(hue.r,max(hue.g,hue.b)));
	float core = beam_lobe(v,.081*waist,px);
	float sheath = beam_lobe(v,.168*waist,px);
	float scatter = beam_lobe(v,.384,px)*(1.-smoothstep(.67,.998,v));
	vec3 centre = mix(hue,vec3(peak),.28*core);
	return (centre*core*1.62+hue*(.305*sheath+.074*scatter)*density)*axial;
}
