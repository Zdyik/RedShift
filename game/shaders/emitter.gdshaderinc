// Linear radiance through a finite opal cover. UV and half-size in metres.
// RelayForge uses 1000 in x on a turned surface, and (999,999) on a roundover.
// No derivatives inside material-ID branches. Filter the pitch before sampling
// phase so head movement cannot turn the individual dies into blinking pixels.
vec3 led_lens(vec3 flux, vec2 pos, vec2 half_size, float pixel, float cosine, float phase) {
	float mu = clamp(cosine,0.,1.);
	float angle = .47+.53*sqrt(mu);
	float px = max(.00005,pixel);
	float rim = 1.;
	float focus = 0.;
	float light = 1.;
	vec2 h = max(half_size,vec2(.0005));
	if (max(h.x,h.y)>900. || min(half_size.x,half_size.y)<=.0) {
		// No flat end plates along a curved diffuser. Attenuate its shoulders.
		float end = h.y-abs(pos.y);
		float roll = smoothstep(-.45*px,.019+px,end);
		float flute = cos(pos.x*470.)*(1.-smoothstep(.002,.007,px));
		rim = .32+.68*roll;
		light = .46+.77*mu+.088*flute;
		focus = mu*mu;
	} else {
		vec2 p = h.x<h.y ? pos.yx : pos;
		h = vec2(max(h.x,h.y),min(h.x,h.y));
		float visible = 1.-smoothstep(.28,1.55,px/h.y);
		float inset = min(h.y*.21,.019);
		vec2 margin = h-abs(p);
		float edge = min(margin.x,margin.y);
		float gasket = smoothstep(.27*inset-.39*px,inset+.58*px,edge);
		// Larger panels have several rows behind the same sheet of glass.
		float rows = clamp(floor(h.y/.058+.45),1.,22.);
		float pitch = clamp(1.14*h.y/rows,.009,.087);
		float count = max(1.,floor(2.*h.x/pitch+.5));
		float across = p.y*rows/h.y;
		float along = p.x*count/h.x;
		float v = fract(.5*(across+rows)) * 2.-1.;
		float u = fract(.5*(along+count)) * 2.-1.;
		float resolve = 1.-smoothstep(.16,.66,px*count/(2.*h.x));
		float cell = exp(-4.2*u*u-5.8*v*v);
		float chip = mix(.16,cell,resolve);
		float tube = mix(.62,exp(-1.85*v*v),1.-smoothstep(.22,.94,px*rows/h.y));
		float fall = clamp(1.-.24*dot(p/h,p/h),.4,1.);
		float section = abs(fract(p.x*.832+phase)-.5)*1.202;
		float fastener = (1.-smoothstep(.004,.009+px,section))*min(1.,.012/px)*smoothstep(.42,.79,h.x);
		float flutes = cos(p.y*1360.)*(1.-smoothstep(.0007,.0021,px));
		float drift = .96+.045*cos(p.x*5.21+phase*18.)+.026*cos(p.x*17.39-phase*31.);
		rim = mix(1.,(.044+.956*gasket)*(1.-.88*fastener),visible);
		focus = visible*chip;
		light = mix(.91,(.53+.92*tube+1.38*chip+.059*flutes)*fall*drift,visible);
	}
	float peak = max(flux.r,max(flux.g,flux.b));
	// Forward scattering at a visible emitter. Keep the source hue under
	// exposure, including very narrow-band red and blue navigation lights.
	vec3 colour = mix(flux,vec3(peak),.116*focus);
	return colour*rim*angle*light / (1.+.083*max(.0,peak*light-2.35));
}
