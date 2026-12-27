shader_type canvas_item;
render_mode unshaded;

// These stamps only cover the three small route selectors. Lighting is
// kept in screen space, like the local-system display on the flight deck.
uniform int destination = 0;

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	vec2 stride = vec2(17., 71.);
	vec4 key = dot(i,stride)+vec4(.0,17.,71.,88.);
	vec4 w = fract(sin(mod(key,4096.))*1137.523);
	return mix(mix(w.x,w.y,f.x),mix(w.z,w.w,f.x),f.y);
}

void fragment() {
	bool ringed = destination == 0;
	vec2 p = (UV-.5)*(ringed ? 3.5 : 2.68);
	float r = length(p);
	float d = fwidth(r);
	float disk = 1.-smoothstep(1.-d*.6,1.+d*.6,r);
	vec3 n = vec3(p,sqrt(max(0.,1.-r*r)));
	vec2 axis = mat2(vec2(.95,.312),vec2(-.312,.95))*p;
	vec2 projection = axis/(.74+.54*n.z);
	if (destination == 2) projection += vec2(7.4,2.8);
	float texture_a = noise2d(projection*4.5);
	float texture_b = noise2d(projection*11. + 3.*texture_a);
	float wind = noise2d(projection*vec2(5.,24.)+texture_a*1.8);
	float density = .59*texture_a+.25*texture_b+.16*wind;
	vec3 base;
	vec3 sky;
	if (ringed) {
		float belts = sin(38.*axis.y+wind*1.3+texture_a*3.)*.18+.32*wind+.52;
		base = mix(vec3(.06,.22,.45),vec3(.65,.96,1.),belts);
		sky = vec3(.35,.82,1.);
	} else {
		bool river = destination == 1;
		vec3 ocean = river?vec3(.025,.26,.32):vec3(.135,.25,.37);
		vec3 land = river?vec3(.4,.73,.44):vec3(.86,.52,.24);
		sky = river?vec3(.41,.91,.8):vec3(1.,.79,.53);
		base = mix(ocean, land, smoothstep(.42,.54,density));
		float cloud = .45*texture_b+.32*wind+.23*noise2d(projection*17.);
		base = mix(base,vec3(.98,.98,.92),smoothstep(.50,.77,cloud)*.94);
	}
	float light = max(0.,dot(n,normalize(vec3(-.77,-.56,.46))));
	float rim = pow(1.-n.z,3.)*(.23+.68*light);
	vec3 color = base*(.105+.98*sqrt(light))+sky*rim;
	float alpha = disk + (1.-disk)*.44*exp(-max(0.,r-1.)*12.);
	color = mix(sky,color,disk);
	if (ringed) {
		float orbit = length(axis*vec2(1.,4.45));
		float aa = max(.015,.5*fwidth(orbit));
		float band = smoothstep(1.12-aa,1.12+aa,orbit)*(1.-smoothstep(1.68-aa,1.68+aa,orbit));
		band *= (.6+.26*cos(orbit*37.))*(axis.y>0.?1.:1.-disk);
		color = mix(color,vec3(.68,.88,1.),band);
		alpha = max(alpha,band);
	}
	COLOR = vec4(color,alpha);
}
