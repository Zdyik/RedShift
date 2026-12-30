// Cruise and seven lift poses occupy rows 0 and 1. Row 2 carries four
// combat poses. Both branches start at the same cruise detent.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D plates : filter_linear, repeat_disable;
uniform float sweep;
uniform float integrity;
uniform float service;
uniform float drive;
uniform float clock;

float plate(vec2 uv, float index) {
	if (sweep < 0. && index > 0.) { index += 7.; }
	return texture(plates, (uv + vec2(mod(index,4.),floor(index*.25))) / vec2(4.,3.)).r;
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
		float index = max(7.*sweep,-4.*sweep);
		float density = mix(plate(uv,floor(index)),plate(uv,ceil(index)),fract(index));
		float edge = clamp(1.6*fwidth(density),0.,1.);
		float aperture = .89 + .11*cos(px.y*1.25);
		vec3 phosphor = mix(tint,vec3(.77,.96,1.),smoothstep(.24,.6,density));
		if (service > .0 && px.y > front) { phosphor = cold; }
		col += phosphor * density * aperture * (1.84 + 1.46*beam) + edge*phosphor*.73;
		col += (phosphor + .34)*beam*exp(-abs(p.x)*.024)*.46*(1.-smoothstep(58.,101.,abs(p.x)));
	}
	// The upper pair and two outboard pairs follow the model in scan space.
	if (p.y > 121. && sweep < .24) {
		float stroke = smoothstep(.065,.66,abs(sweep));
		float outer = abs(abs(p.x)-mix(64.25,59.68,stroke))-7.83;
		float mid = abs(p.x)-7.83;
		float z = p.y-mix(148.2,130.5,stroke);
		float reach = 9.+38.*drive;
		float burn = exp(-.05*outer*outer-max(z,0.)/reach)*smoothstep(-3.,6.,z);
		burn += exp(-.05*mid*mid-max(p.y-138.,0.)/reach)*smoothstep(135.,144.,p.y);
		col += (cold + .31)*burn*drive*1.65*(1.-smoothstep(.02,.24,sweep));
	}
	COLOR = vec4(col,1.);
}
