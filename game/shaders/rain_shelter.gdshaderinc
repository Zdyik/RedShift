// The rain volume and nearby paving sample the same top surface.
// Crossfade at the edge of the 24 m ring to avoid a moving wet square.
uniform sampler2D rain_roofs : hint_default_black, filter_nearest, repeat_enable;
float rain_exposure(vec3 survey, float distance_m){
	if(distance_m>=11. || (max(planet_weather.x,planet_wind.z)<.001 &&
			planet_weather.y<=.04 && planet_runoff.w<=.006))return 1.;
	// Filter the four exposure tests, not the heights. A single rail
	// should not cut a hard one-metre square out of a flooded street.
	vec2 p=survey.xz-.5;
	vec2 cell=floor(p)+.5;
	vec2 f=smoothstep(vec2(.0),vec2(1.),fract(p));
	vec4 roof=vec4(textureLod(rain_roofs,cell/24.,0.).r,
			textureLod(rain_roofs,(cell+vec2(1.,0.))/24.,0.).r,
			textureLod(rain_roofs,(cell+vec2(0.,1.))/24.,0.).r,
			textureLod(rain_roofs,(cell+1.)/24.,0.).r);
	vec4 mask=smoothstep(vec4(.32),vec4(1.25),roof-survey.y);
	float shade=mix(mix(mask.x,mask.y,f.x),mix(mask.z,mask.w,f.x),f.y);
	return 1.-shade*(1.-smoothstep(8.,11.,distance_m));
}
