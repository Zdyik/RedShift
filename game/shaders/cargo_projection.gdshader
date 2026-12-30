shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Read the live turntable alpha. The rim follows the silhouette through
// rotation and zoom, with a single light sweep when the item changes.
uniform float reveal = 1.;
uniform float inspect = 0.;
uniform float gain = 1.;

float halo(sampler2D source, vec2 uv, vec2 step_uv) {
	return .25*(texture(source,uv+vec2(step_uv.x,0.)).a+texture(source,uv-vec2(step_uv.x,0.)).a
			+texture(source,uv+vec2(0.,step_uv.y)).a+texture(source,uv-vec2(0.,step_uv.y)).a);
}
void fragment() {
	vec4 item = texture(TEXTURE,UV);
	vec3 ice = vec3(.45,.91,1.);
	float a = item.a;
	float edge = max(0.,halo(TEXTURE,UV,TEXTURE_PIXEL_SIZE*2.)-a);
	float outer = max(0.,halo(TEXTURE,UV,TEXTURE_PIXEL_SIZE*6.)-a);
	float light = (edge*1.34+outer*.27)*mix(1.,.36,inspect);
	float sweep = exp(-abs(UV.y-(1.15-1.32*reveal))*34.)*(1.-step(.999,reveal));
	float fresnel = smoothstep(.45,.92,UV.y);
	float scan = (.5+.5*sin(FRAGCOORD.y*2.1))*.029;
	vec3 rgb = item.rgb*1.055 + a*ice*((scan+fresnel*.17)*(1.-inspect)+.52*sweep);
	COLOR = vec4((rgb+ice*light)*gain,a*gain);
}
