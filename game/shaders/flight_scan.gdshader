// Eight orthographic X-rays of the refitted mesh. Interpolate by the actual
// wing pose, including when a transformation reverses partway through.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D plates : filter_linear, repeat_disable;
uniform float sweep;
uniform float integrity;
uniform float service;
uniform float drive;
uniform float clock;

float plate(vec2 uv, float index) {
	return texture(plates, (uv + vec2(mod(index,4.),floor(index*.25))) / vec2(4.,2.)).r;
}

void fragment() {
	vec2 px = UV * vec2(700.,400.);
	vec2 p = (px-vec2(370.,190.))*1.07;
	vec2 uv = p/372. + .5;
	vec3 cold = vec3(.07,.74,.98);
	vec3 tint = mix(vec3(1.,.28,.11), cold, step(.999,integrity));
	vec3 col = vec3(.011,.03,.061) + vec3(.014,.044,.065)*(1.-UV.y);
	float halo = dot(p/vec2(127.,186.),p/vec2(127.,186.));
	col += tint*.154*exp(-halo);
	float front = service > .0 ? 341. - 304.*service : 393.*fract(clock*.234);
	float beam = exp(-abs(px.y-front)*.072);
	if (uv.x > .22 && uv.x < .78 && uv.y > .01 && uv.y < .99) {
		float index = 7.*sweep;
		float density = mix(plate(uv,floor(index)),plate(uv,ceil(index)),fract(index));
		float edge = clamp(1.6*fwidth(density),0.,1.);
		float aperture = .89 + .11*cos(px.y*1.25);
		vec3 phosphor = mix(tint,vec3(.77,.96,1.),smoothstep(.24,.6,density));
		if (service > .0 && px.y > front) { phosphor = cold; }
		col += phosphor * density * aperture * (1.84 + 1.46*beam) + edge*phosphor*.73;
		col += (phosphor + .34)*beam*exp(-abs(p.x)*.024)*.46*(1.-smoothstep(58.,101.,abs(p.x)));
	}
	// Engine light emerges at the four aft bells on the scan.
	if (p.y > 139.) {
		float strut = abs(abs(p.x)-18.)-6.;
		float nozzle = exp(-.048*strut*strut);
		float burn = smoothstep(139.,149.,p.y)*exp(-(p.y-149.)/(9.+38.*drive));
		col += (cold + .31)*nozzle*burn*drive*1.65;
	}
	COLOR = vec4(col,1.);
}
