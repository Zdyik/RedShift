shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, shadows_disabled;
varying vec3 globe;

void vertex() {
	globe = normalize(VERTEX);
}

float line(float v, float width) {
	float px = max(.001, fwidth(v));
	return 1. - smoothstep(width, width + px, abs(fract(v + .5) - .5));
}

void fragment() {
	vec3 p = normalize(globe);
	float u = atan(p.z, p.x) / TAU;
	float v = asin(p.y) / PI;
	float grid = max(line(u * 24., .007), line(v * 12., .008));
	float coast = sin(6.1*p.z + sin(p.x*7.1)) + .7*cos(p.x*8.9 + p.y*5.8)
		+ .5*sin(9.*p.z - 11.*p.y + sin(13.*p.x)) + .23*sin(29.*p.z + 20.*p.y + sin(24.*p.x));
	float land = smoothstep(.19,.24,coast);
	float shore = 1.-smoothstep(.02,.15,abs(coast-.21));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.6);
	float sweep = exp(-abs(fract(v - TIME*.095)-.5)*56.);
	vec3 light = vec3(.045,.62,1.)*(.18 + grid*.55 + land*.63 + rim*2.7 + sweep);
	light += vec3(.46,1.,.85)*(.73*shore + .22*land)*(.66+.34*cos(390.*p.y));
	ALBEDO = light;
	ALPHA = .73;
}
