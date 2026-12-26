shader_type sky;
uniform int hour = 0;
uniform vec3 sunward;

// A thin veil of high clouds and the ring of the neighbouring world.
float rand2(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(.1031,.103,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(rand2(i),rand2(i+vec2(1,0)),f.x),
	           mix(rand2(i+vec2(0,1)),rand2(i+1.),f.x),f.y);
}
float clouds(vec2 p) {
	float a = .56;
	float result = 0.;
	mat2 spin = mat2(vec2(1.62,1.18),vec2(-1.18,1.62));
	for(int i=0;i<6;i++) {
		result += a * value_noise(p);
		p = spin*p;
		a *= .49;
	}
	return result;
}

void sky() {
	vec3 dir = EYEDIR;
	vec3 sunlight = sunward;
	float facing = clamp(dot(dir,sunlight),0.,1.);
	float high = max(dir.y,0.);
	vec3 horizon = mix(vec3(.72,.84,.85), vec3(1.34,1.03,.68),pow(facing,4.));
	vec3 zenith = vec3(.045,.192,.315);
	vec3 gleam = vec3(1.,.7,.35);
	if (hour==1) {
		horizon = mix(vec3(.74,.32,.31),vec3(1.68,.59,.16),pow(facing,3.));
		zenith = vec3(.075,.075,.205);
		gleam = vec3(1.64,.55,.14);
	} else if (hour==2) {
		horizon = vec3(.064,.11,.183);
		zenith = vec3(.002,.008,.032);
		gleam = vec3(.042,.12,.2);
	} else if (hour==3) {
		horizon = vec3(.84,.89,.76);
		zenith = vec3(.156,.345,.414);
	}
	vec3 c = mix(horizon, zenith, smoothstep(0.,.77,pow(high,.56)));
	c += gleam * (.38*pow(facing,9.) + 1.9*pow(facing,192.) + 14.*smoothstep(.99978,.99986,facing));
	if (hour==2 && high>.01) {
		vec2 skypos = dir.xz/(high+1.);
		float milky = exp(-47.*pow(abs(dot(dir,normalize(vec3(-.4,1.,.57)))),2.));
		c += vec3(.021,.056,.094)*milky*clouds(skypos*9.);
		for(int i=1;i<=2;i++) {
			vec2 grid = skypos*(115.*float(i));
			float r = rand2(floor(grid));
			vec2 center = vec2(fract(47.2*r),fract(r*78.3))*.56+.22;
			float spark = 1.-smoothstep(.01,.19,length(fract(grid)-center));
			c += vec3(.93,.94,1.) * spark*step(.967-milky*.07,r)*smoothstep(.03,.38,high)*2.4;
		}
	}
	vec3 centre = normalize(vec3(.655,.412,-1.));
	vec3 xp = normalize(cross(centre,vec3(0,1,0)));
	vec3 yp = cross(xp,centre);
	vec2 uv = vec2(dot(dir,xp),dot(dir,yp))/.119;
	uv = mat2(vec2(.943,-.333),vec2(.333,.943))*uv;
	float radius = length(uv);
	float disc = 1.-smoothstep(.986,1.,radius);
	if (dot(dir, centre)>.91) {
		float z = sqrt(max(0.,1.-radius*radius));
		float lit = smoothstep(-.35,1.,dot(vec3(uv,z),normalize(vec3(-.9,.67,.21))));
		float bands = .5+.5*sin(uv.y*44.+value_noise(uv*10.)*.72);
		vec3 moon = c*.51 + vec3(.72,.76,.72)*lit*(.87+.13*bands);
		moon += vec3(.65,.83,1.)*pow(1.-z,3.)*.4;
		c = mix(c,moon,disc*.76);
		float r = length(uv*vec2(1.,6.7));
		float ring = smoothstep(1.3,1.45,r)*(1.-smoothstep(2.38,2.45,r));
		ring *= .58+.22*sin(r*47.)+.12*sin(r*115.);
		if (uv.y<0. || radius>1.) { c += vec3(.85,.74,.55)*ring*.65; }
	}
	vec2 p = dir.xz/(high+.052)*vec2(1.8,2.8);
	float mist = clouds(p*.57);
	float wisp = clouds(p*.96+mist);
	float cover = smoothstep(.49,.86,wisp*.73+mist*.37) * smoothstep(.01,.25,high);
	vec3 silk = mix(vec3(.52,.63,.69),vec3(1.38,1.31,1.18),smoothstep(.35,.8,mist));
	if (hour==1) silk *= mix(vec3(.53,.28,.32),vec3(1.1,.47,.18),facing);
	if (hour==2) silk *= vec3(.022,.044,.076)*(.41+pow(facing,3.));
	c = mix(c,silk,cover*.87);
	COLOR = c;
}
