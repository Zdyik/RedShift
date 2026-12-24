// The reflective pass samples the same puddle boundaries as the ceramic.
float street_water(vec2 q){
	float film=fbm2(q*vec2(.118,.156),3);
	float broken=vnoise2(q*vec2(1.8,2.75));
	return smoothstep(.423,.592,film+.082*(broken-.5));
}
