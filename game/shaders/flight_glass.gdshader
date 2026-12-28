// Center glass, in the 1600 x 466 coordinate system shared with the director.
// Pitch is the vertical displacement of the local horizon, in display pixels.
shader_type canvas_item;
render_mode unshaded;

uniform float bank;
uniform float pitch;
uniform vec2 load_level;
uniform vec2 travel;

float glow(float d, float w) {
	float q = d / w;
	return 1.0 / (1.0 + q*q);
}

vec3 horizon(vec2 p) {
	float c = cos(bank), s = sin(bank);
	vec2 q = vec2(c*p.x + s*p.y, -s*p.x + c*p.y);
	// The tangent at the center stays on the actual zero-pitch line.
	float h = q.y - pitch - .00054*q.x*q.x;
	float day = smoothstep(-350., 0., h);
	vec3 sky = mix(vec3(.005,.020,.054), vec3(.034,.205,.385), day);
	vec3 ground = vec3(.009,.044,.087) + vec3(.03,.056,.091)*exp(-max(h,0.)*.009);
	vec3 col = mix(sky, ground, smoothstep(-2.,3.,h));
	// Three scattering lengths and a grazing band of ionization.
	col += vec3(.045,.24,.35)*glow(h, 54.);
	col += vec3(.15,.38,.49)*glow(h, 12.);
	col += vec3(.71,.94,1.)*glow(h, 2.);
	col += vec3(.055,.19,.24)*glow(h - 12., 1.7);
	float haze = smoothstep(12.,85.,h) * (1. - smoothstep(125.,300.,h));
	float layers = sin(430./(1. + .024*max(h,0.)) + 1.3*travel.x);
	col += haze * vec3(.005,.034,.047) * (.5 + .5*layers);
	return col;
}

// Filaments run through a curved optical scale. Their profile and flow rate
// belong to different inputs, so a throttle cut can be seen before deceleration.
vec3 flow(vec2 p, float level, float phase, vec3 tint) {
	float u = (p.x - 305.) / 426.;
	float mask = smoothstep(0.,.25,u) * (1. - smoothstep(.77,.95,u));
	float crest = sin(PI*u);
	float bend = 20.*sin(5.4*u - .9) + 12.*cos(4.*u);
	float lift = (12. + 63.*level)*crest;
	float h = p.y - (145. + bend - lift*.44);
	float spread = (12. + 49.*level) * (.63 + .54*cos(5.3*u+.5));
	float light = .24 * glow(h, 40.);
	for (int i = 0; i < 5; i++) {
		float k = float(i) - 2.;
		float y = h - k*spread*.46 - 4.*sin(6.*u + k - phase);
		float packet = .5 + .5*cos(9.*u - phase + k*.71);
		float value = (.67 - .23*abs(k))*(.55 + .45*packet);
		light += (glow(y, 1.5) + .28*glow(y, 6.))*value;
	}
	float spark = pow(.5+.5*cos(9.*u - phase), 8.) * glow(h, 3.5);
	return mask*(tint*light*(.38+.88*level) + vec3(.47,.57,.61)*spark*level);
}

void fragment() {
	vec2 p = (UV-.5) * vec2(1600.,466.);
	float x = abs(p.x);
	bool port = p.x < 0.;
	float v = port ? load_level.x : load_level.y;
	vec3 tint = port ? vec3(.11,.78,1.) : vec3(1.,.53,.24);
	vec3 col = vec3(.013,.037,.068) + vec3(.005,.028,.047) * (1.-UV.y);
	if (x < 416.) {
		float glass = 1. - smoothstep(218.,416.,x);
		col = mix(col, horizon(p), glass);
	}
	if (x > 300.) {
		float scale_x = 661. + .00085*p.y*p.y;
		float d = x - scale_x;
		float pointer = port ? 0. : 164.-328.*v;
		float light = glow(p.y-pointer, 43.);
		float mask = 1.-smoothstep(168.,228.,abs(p.y));
		col += tint * mask * (glow(d, 2.)*.29 + glow(d, 27.)*.085 + glow(d, 75.)*.08);
		col += tint * mask * light * (.5*glow(d, 8.) + .25*glow(d, 44.));
		col += flow(vec2(x,p.y), v, port ? travel.x : travel.y, tint);
	}
	COLOR = vec4(col,1.);
}
