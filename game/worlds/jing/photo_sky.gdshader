shader_type sky;
uniform sampler2D day : filter_linear, repeat_enable;
uniform sampler2D evening : filter_linear, repeat_enable;
uniform int hour;
uniform float azimuth;
uniform vec3 sunward;

void sky() {
	vec3 d = EYEDIR;
	float u = (atan(d.x,-d.z)-azimuth)/TAU;
	float v = acos(clamp(d.y,-1.,1.))/PI;
	float view_v = min(v,.499);
	float sun = clamp(dot(d,sunward),0.,1.);
	vec3 radiance;
	if (hour==0) {
		// Remap the HDR solar latitude to the afternoon sun. Keep both
		// horizon and zenith fixed and sample the uncompressed cloud pole.
		float lat = acos(sunward.y)/PI;
		float solar_v = view_v<lat ? view_v*.1738/lat : .1738+(view_v-lat)*.3262/(.5-lat);
		float shift = smoothstep(.24,.98,cos(u*TAU));
		radiance = texture(day,vec2(u+.6001,mix(view_v,solar_v,shift))).rgb;
		// The directional light supplies the solar disc for the scene.
		// Cap it in the diffuse/reflection convolution to avoid counting it twice.
		float peak = max(.0001,max(radiance.g,max(radiance.r,radiance.b)));
		radiance *= min(1.,(AT_CUBEMAP_PASS ? 3.2 : 72.)/peak);
		// Retain the texture in the exposed cloud banks. Keep the panorama
		// used for indirect light separate from the bright solar halo.
		radiance *= vec3(1.02,1.10,1.19);
		if (!AT_CUBEMAP_PASS) {
			float corona = pow(sun,18.);
			radiance *= .92+.18*corona;
			radiance += vec3(.106,.096,.078)*pow(sun,92.);
		}
	} else if (hour==2) {
		vec3 cloud = texture(evening,vec2(u+.08,view_v)).rgb;
		radiance = vec3(.008,.019,.04)*(.5+cloud.b*.28)+vec3(.021,.049,.098)*pow(sun,48.);
		radiance += vec3(.018,.025,.037)*exp(-10.*max(d.y,0.));
		radiance += vec3(.82,.9,1.) * smoothstep(.999905,.999938,sun)*2.9;
	} else {
		radiance = texture(evening,vec2(u+.6084,view_v)).rgb;
		radiance *= hour==1 ? vec3(.48,.37,.29) : vec3(.49,.50,.49);
		if (hour==3) {
			float blush = pow(sun,6.);
			vec3 cool = radiance*vec3(.68,.96,1.17);
			radiance = mix(cool,vec3(.58,.69,.77),.39);
			radiance += vec3(.39,.216,.086)*blush;
		}
		if (!AT_CUBEMAP_PASS) radiance += vec3(1.,.65,.43)*smoothstep(.99996,.99999,sun)*12.;
	}
	// A high, faint neighbouring planet keeps the setting alien. Haze washes
	// out its surface by day and it never acts as a second source of sunlight.
	vec3 disk = normalize(vec3(.655,.412,-1.));
	float facing = dot(d,disk);
	if (facing>.95 && !AT_CUBEMAP_PASS) {
		vec3 x = normalize(cross(disk,vec3(0,1,0)));
		vec2 p = vec2(dot(d,x),dot(d,cross(x,disk)))/.078;
		p = mat2(vec2(.94,-.34),vec2(.34,.94))*p;
		float r = length(p);
		float rings = length(p*vec2(1.,7.1));
		float shade = clamp(.52-.54*p.x+.23*p.y,0.,1.);
		float opacity = hour==2 ? .047 : .093;
		float arc = smoothstep(1.33,1.38,rings)*(1.-smoothstep(2.1,2.22,rings));
		float bands = .91+.08*sin(p.y*58.+1.7*sin(p.x*7.));
		radiance += vec3(1.,.94,.84)*opacity*((1.-smoothstep(.97,1.,r))*shade*bands+arc*(.21+.11*sin(rings*48.)));
	}
	radiance = mix(radiance,radiance*vec3(.15,.14,.115),smoothstep(.0,.18,-d.y));
	COLOR = radiance;
}
