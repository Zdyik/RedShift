// Under a bank of low maritime cloud the solar disc is hidden. Preserve
// the photographed structure of the cloud, not the colour of sunset.
uniform sampler2D storm : filter_linear, repeat_enable;
uniform sampler2D overcast : filter_linear, repeat_enable;
uniform float coal_cloud = 0.;
const vec3 LUMA = vec3(.2126,.7152,.0722);
vec3 surface_sky(vec3 d, bool convolution) {
	float y = max(0.,d.y);
	float longitude = atan(d.x,-d.z)/TAU;
	float latitude = acos(clamp(y,0.,1.))/PI;
	vec3 low = texture(storm,vec2(longitude+.714,latitude*.91+.013)).rgb;
	// A lower cloud deck: move the broken mid-sky down into the narrow
	// strip seen above the terraces. Keep the zenith free of a texture seam.
	float bank_uv = latitude*(.69+.31*(1.-smoothstep(.09,.33,latitude)));
	vec3 veil = texture(overcast,vec2(longitude+.43,bank_uv)).rgb;
	float base = max(.001,dot(low,LUMA));
	float silver = dot(veil,LUMA);
	float trans = smoothstep(.11,.79,base/(.96+base));
	float amount = smoothstep(.08,.96,silver);
	// Superimpose the lower stratum at a different angular scale. Opening
	// up mid-grey values retains the broken edges of the overcast.
	vec3 bank = texture(storm,vec2(longitude-.067,latitude*.985)).rgb;
	float shelf = smoothstep(.27,1.72,dot(bank,LUMA));
	float source = max(0.,dot(d,normalize(vec3(-.58,.56,-.68))));
	float open_sky = pow(source,13.);
	vec3 cloud = mix(vec3(.047,.071,.093),vec3(.269,.315,.352),trans);
	cloud *= (.42+amount*.85)*(.54+.72*shelf);
	cloud *= mix(.58,1.21,smoothstep(.12,.79,trans));
	cloud += vec3(.106,.105,.092)*open_sky*(.31+.79*amount);
	// Sky below the horizon is used in the reflection convolution.
	vec3 layer = mix(vec3(.145,.173,.186),cloud*mix(.81,.56,smoothstep(.15,.61,y)),smoothstep(.025,.265,y));
	if(coal_cloud>0.){
		// A lower bank crosses the brighter upper sky. Both strata use
		// measured skylight, including in the cubemap and reflected rays.
		float lower=dot(texture(overcast,vec2(longitude+.09,latitude*.91)).rgb,LUMA);
		float fissure=smoothstep(.26,.79,trans*.62+shelf*.22+amount*.16);
		float rain=smoothstep(.12,.69,lower)*.63+.37*amount;
		float brume=1.-smoothstep(.015,.31,y);
		float edge=pow(max(.0,dot(d,normalize(vec3(-.43,.38,-.79)))),8.);
		float open=fissure*rain;
		vec3 lead=vec3(.020,.032,.037)+vec3(.053,.064,.060)*rain;
		lead+=vec3(.128,.143,.127)*open*(.49+1.16*edge);
		lead+=vec3(.154,.147,.105)*edge*pow(rain,4.)*(.4+.6*fissure);
		lead=mix(lead,vec3(.104,.132,.131),brume*.78);
		layer=mix(layer,lead,coal_cloud*.93);
	}
	if (convolution) {
		layer = mix(layer,vec3(.021,.024,.027),smoothstep(-.08,.31,-d.y));
	}
	return layer;
}
