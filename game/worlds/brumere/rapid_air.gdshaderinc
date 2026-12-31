// Backtrace an aerated patch through the measured local velocity field.
// Two overlapping lifetimes (Vlachos, SIGGRAPH 2010) limit stretching at
// stagnation points. Change the seed only when the patch is invisible.
vec4 rapid_layer(vec2 q,vec4 field,float cycle,float t,float pixel){
	float age=(fract(cycle)-.5)*.87;
	vec2 midpoint=q-.5*age*field.xy;
	vec2 vel=chute_sample(midpoint).xy;
	vec2 place=q-age*vel;
	vec2 offset=hash22(vec2(floor(cycle),floor(cycle)*.657))*31.;
	vec2 label=place+offset;
	vec2 twist;
	float curl=psrdnoise(label*vec2(2.4,1.61),vec2(.0),t*1.55,twist);
	label+=vec2(-twist.y,twist.x)*.025;
	float froth=fleck_noise(label*vec2(8.74,4.23)+.57*curl);
	float air=fleck_noise(label*vec2(1.72,1.43)+froth*.25);
	float threads=fleck_noise(label*vec2(18.3,6.46)+.43*froth);
	float cluster=clamp(.48*air+.37*froth+.15*threads+.13*curl,.0,1.);
	float flecks=.0;
	if(pixel<.039){
		vec3 film=bubble_distances(label*39.7+froth*.49,pixel*22.);
		float edge=1.-smoothstep(.041,.24+pixel*8.,film.y);
		float bead=1.-smoothstep(.034,.128+.215*film.z+pixel*4.,film.x);
		float broken=smoothstep(.16,.66,threads*.42+froth*.58);
		flecks=(.36*edge*broken+.76*bead)*(1.-smoothstep(.007,.039,pixel));
	}
	vec2 chop=twist*(.016+.019*field.a);
	return vec4(cluster,flecks,chop);
}

vec4 rapid_air(vec2 q,vec4 field,float t,float pixel,float slope){
	float cycle=t/.87;
	vec4 a=rapid_layer(q,field,cycle,t,pixel);
	vec4 b=rapid_layer(q,field,cycle+.5,t,pixel);
	vec4 layer=mix(a,b,smoothstep(.0,.5,abs(fract(cycle)-.5)));
	float spray=field.a;
	float rush=smoothstep(1.41,3.6,length(field.xy));
	float crest=smoothstep(.23,.73,slope);
	// Short cross-currents on the pressure face. The incidence of the
	// stream against the head gradient, rather than a repeating world
	// pattern, determines where the finer crests are resolved.
	if(spray>.046 && pixel<.053){
		vec2 dir=normalize(field.xy+vec2(.0,.014));
		vec2 cross_flow=vec2(dir.y,-dir.x);
		vec4 ahead=chute_sample(q+dir*.16);
		vec4 lee=chute_sample(q+cross_flow*.21);
		float strike=smoothstep(-.052,.143,ahead.z-field.z+.054*(length(field.xy)-length(ahead.xy)));
		float shear=smoothstep(.29,1.62,length(lee.xy-field.xy));
		float energy=(1.-smoothstep(.013,.053,pixel))*spray*(.24+.64*strike+.51*shear);
		vec2 detail;
		vec2 jet=q*vec2(6.7,10.3)-vec2(1.32,12.71)*t;
		float rib=psrdnoise(jet+layer.x*.56,vec2(0.),t*1.78,detail);
		layer.zw+=energy*(dir*detail.y*.078+cross_flow*detail.x*.048);
		layer.x+=energy*(.38*max(.0,rib)-.059);
		layer.y+=energy*smoothstep(.47,.88,rib+layer.y*.42)*.31;
	}
	float air=clamp(.064+.72*spray+.13*rush+.19*crest,.0,1.);
	float streak=smoothstep(.78-.31*air,.96-.22*air,layer.x+.27*layer.y);
	float islands=air*streak;
	float specks=layer.y*smoothstep(.29,.64,layer.x)*(.29+.82*air);
	float deep=air*(.19+.46*smoothstep(.41,.68,layer.x));
	return vec4(clamp(.89*islands+.87*specks,.0,1.),deep,layer.zw);
}
