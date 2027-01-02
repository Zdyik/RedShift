// The sky, water and cloud base share one orientation and weather clock.
// Only the broad veil contributes to irradiance. Fine stars are directional.
float jing_speck(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1091,.1031,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float jing_curl(vec2 p){
	vec2 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(jing_speck(i),jing_speck(i+vec2(1,0)),f.x),
		mix(jing_speck(i+vec2(0,1)),jing_speck(i+1.),f.x),f.y);
}
float jing_silk(vec2 p){
	mat2 sweep=mat2(vec2(1.83,.85),vec2(-.85,1.83));
	return .56*jing_curl(p)+.28*jing_curl(sweep*p)+.16*jing_curl(sweep*sweep*p);
}
vec3 jing_heavens(vec3 sky_in,vec3 d,int watch,float solar,bool irradiance){
	if(d.y<-.01)return sky_in;
	vec2 dome=d.xz/(1.+d.y);
	float high=smoothstep(.008,.247,d.y);
	float strength=1.-smoothstep(.32,.87,planet_weather.z);
	if(watch==2){
		vec3 axis=normalize(vec3(.341,.813,-.44));
		float tilt=dot(d,axis);
		vec2 polar=mat2(vec2(.843,-.538),vec2(.538,.843))*dome;
		float lace=jing_silk(polar*13.);
		float band=abs(tilt+.204*(lace-.58));
		float veil=exp(-18.*band*band);
		float river=veil*(.16+.7*smoothstep(.22,.74,lace));
		vec3 sky=sky_in+vec3(.014,.042,.071)*river*high;
		if(irradiance || strength<.001) return sky;
		float time=air_seconds(0.);
		vec2 lane=polar*vec2(2.5,11.)+vec2(.009*time,0.);
		float warp=jing_silk(lane);
		float wave=jing_silk(lane*vec2(2.3,3.2)+vec2(.163,1.93)*warp);
		float silvery=exp(-137.*band*band)*smoothstep(.25,.76,wave+.27*lace);
		sky+=vec3(.067,.093,.146)*silvery*high;
		float curl=polar.y+.124*sin(polar.x*6.7+time*.044)+.18*(warp-.51);
		float jing_windband=exp(-190.*(curl+.41)*(curl+.41))*smoothstep(.26,.78,wave);
		sky+=mix(vec3(.009,.129,.107),vec3(.064,.039,.126),warp)*jing_windband*high;
		for(int layer=0;layer<2;layer++){
			vec2 p=dome*(layer==0?87.:207.);
			vec2 i=floor(p);
			float star=jing_speck(i+4.8);
			vec2 center=.2+.6*fract(star*vec2(275.32,174.71));
			vec2 diff=fract(p)-center;
			float density=.025+river*.084;
			float extent=layer==0?.042:.095;
			float point=exp(-dot(diff,diff)/(extent*extent));
			float visible=smoothstep(1.-density,1.,star)*high;
			sky+=mix(vec3(.57,.77,1.),vec3(1.,.81,.55),jing_speck(i+7.))*
				visible*point*(layer==0?1.45:.39);
		}
		return sky;
	}
	// Fine silk across the upper sky. Give clouds a cooler shadow floor
	// and let the solar edge pick up the mineral reds of the low sun.
	float lum=dot(sky_in,vec3(.2126,.7152,.0722));
	float edge=smoothstep(.11,.8,lum);
	vec3 tint=watch==0?vec3(.58,.844,1.051):(watch==3?vec3(.631,.837,1.05):vec3(.56,.637,1.06));
	vec3 sky=sky_in*mix(tint,vec3(1.078,1.022,.961),edge*.79+.21*solar);
	if(!irradiance && strength>.01){
		// Patchy ice filaments, with a bounded aspect ratio all the way
		// to the zenith. The old polar bands read like fixed speed lines.
		vec2 drift=vec2(.895,.446)*air_seconds(0.)*.00048;
		vec2 p=mat2(vec2(.91,.415),vec2(-.415,.91))*(dome-drift);
		float curl=jing_silk(p*6.);
		vec2 q=(p+.039*vec2(curl,jing_silk(p*8.7)))*vec2(12.,22.);
		float edge_light=smoothstep(.51,.83,jing_silk(q))*.79+.21*jing_silk(q*3.39);
		float wisps=edge_light*smoothstep(.46,.79,curl)*smoothstep(.22,.57,high);
		sky+=mix(vec3(.12,.14,.17),vec3(.24,.16,.11),solar)*wisps;
	}
	return mix(sky_in,sky,(.38+.62*high)*strength);
}
