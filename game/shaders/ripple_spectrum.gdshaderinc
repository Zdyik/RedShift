#ifndef REDSHIFT_RIPPLE_SPECTRUM
#define REDSHIFT_RIPPLE_SPECTRUM
// Centimetre-scale gravity/capillary waves. A texel stores mean slope,
// the trace of the second moment and signed height, all in linear space.
// See tools/ripple_spectrum.cpp. Feed this local, advected metre coordinates.
uniform sampler2DArray ripple_frames : filter_linear_mipmap, repeat_enable;

vec4 ripple_band(vec2 p,float footprint,float seconds){
	// Where no feature exceeds the pixel footprint, all the subpixel
	// energy is represented by the BRDF. Avoid both texture reads there.
	if(footprint>=.155) return vec4(0.,0.,.082,0.);
	// Slowly refract the wind field to decorrelate adjacent 96 cm tiles.
	vec2 lens=vec2(dot(p,vec2(.92,1.28)),dot(p,vec2(-1.81,.76)));
	vec2 address=(p+.064*sin(lens+seconds*vec2(.36,-.42)))/.96;
	float frame=mod(seconds*60.,128.);
	float layer=floor(frame);
	float lod=clamp(log2(max(footprint,.0075)/.0075),0.,7.);
	vec4 a=textureLod(ripple_frames,vec3(address,layer),lod);
	vec4 b=textureLod(ripple_frames,vec3(address,mod(layer+1.,128.)),lod);
	vec4 value=mix(a,b,fract(frame));
	float fade=1.-smoothstep(.052,.155,footprint);
	vec2 band_tilt=(value.rg-.5)*(.512*fade);
	float moment=mix(.006724,value.b*.08,fade);
	// Temporal interpolation is also a low-pass filter. Put the residual
	// slope variance in the specular lobe instead of losing it at distance.
	float spread=sqrt(max(0.,moment-dot(band_tilt,band_tilt)));
	return vec4(band_tilt,spread,(value.a*2.-1.)*fade);
}
#endif
