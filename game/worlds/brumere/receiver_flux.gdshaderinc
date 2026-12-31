// The texture describes the flux of small capillary waves. Transport it
// by the resolved gravity waves, then account for the change in beam area
// caused by our interactive wave patch. Called from both sides of the water.
float receiver_flux(vec2 p,float t,float footprint,float depth_m){
	float salt=smoothstep(22900.,23900.,p.y);
	vec4 phase=swell_phase(p-jetty,t);
	vec4 a=cos(phase)*(1.+.58*sin(phase))*AMPLITUDE;
	vec2 slope=vec2(dot(a,KX),dot(a,KZ))*mix(.083,1.,salt);
	if(salt<.56) slope+=ordinary_waves(p,t,lake_fade(salt,.0)).yz;
	float gain=1.;
	float path=min(2.35,depth_m)*.25;
	vec2 d=abs(p-wake_domain.xy)*wake_domain.z;
	if(wake_domain.z>.0 && max(d.x,d.y)<.49){
		float step_m=1./(wake_domain.z*float(textureSize(wake_map,0).x));
		vec2 k=vec2(step_m,0.);
		vec2 dx=(wake_slope(p+k)-wake_slope(p-k))*(.5/step_m);
		vec2 dz=(wake_slope(p+k.yx)-wake_slope(p-k.yx))*(.5/step_m);
		// Small-slope Snell approximation for air to water. Convergence
		// focuses light, divergence casts a moving shadow below the trough.
		float area=(1.+path*dx.x)*(1.+path*dz.y)-path*path*dx.y*dz.x;
		gain=mix(1.,clamp(1./max(.29,abs(area)),.39,2.72),.69);
		slope+=wake_slope(p);
	}
	float flux=dive_focus(p-path*slope,t,footprint,depth_m);
	return clamp(gain*(1.+.94*flux)-1.,-.76,2.58);
}
