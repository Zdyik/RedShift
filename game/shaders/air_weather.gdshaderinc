// The cycle is shared with distant atmosphere, not tied to the lifetime
// of a given lamp or volume. Negative time is an isolated lighting fixture.
global uniform vec4 air_weather;
float air_seconds(float fallback){
	return air_weather.x<0.?fallback:air_weather.x;
}
// Use integer harmonics of the rebase step. Neighbouring banks shear
// as the front passes. The projection within each bank delays its far edge.
float bank_phase(vec2 centre,float region){
	float stride=region>2.5?192.:512.;
	vec2 uv=mod(centre,vec2(stride))*(6.28318530718/stride);
	vec2 k=region>2.5?vec2(2.,1.):vec2(5.,3.);
	return .046*sin(dot(uv,k)+region)+.017*cos(dot(uv,k.yx*2.));
}
float passing_mist(float delay){
	if(air_weather.x<0.)return 1.;
	float u=fract(air_weather.y-delay);
	return air_weather.z*smoothstep(.073,.39,u)*(1.-smoothstep(.46,.80,u));
}
