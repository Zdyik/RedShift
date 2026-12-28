// Instrument light in model space. No screen copy, shadow pass or extra camera.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled, blend_mix;

uniform bool beam = false;
uniform float clock = 0.0;
uniform float emphasis : hint_range(0.0,1.0) = 0.0;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	float stripe = sin(FRAGCOORD.y * 2.09);
	if (beam) {
		float h = clamp(p.y / 0.205, 0.0, 1.0);
		float rays = pow(0.5 + 0.5 * sin(atan(p.x, p.z)*28.0 + clock*1.2), 5.0);
		float flare = exp(-h * 12.0);
		ALBEDO = vec3(0.1, 0.69, 1.0) * (1.1 + 3.0*flare);
		ALPHA = (0.055 + 0.09*edge + rays*0.15 + flare*0.7) * (1.0 - smoothstep(0.0,1.0,h));
	} else {
		// A moving section through the solid. Keep seams and reverse edges
		// visible through the shell while the face pointing at the eye is dim.
		float plane = fract((p.y + 0.38) * 2.0 - clock*0.19);
		float sweep = 1.0 - smoothstep(0.0, 0.033, abs(plane-0.5));
		float light = 0.5 + 0.5*dot(NORMAL, normalize(vec3(-0.35,0.8,0.46)));
		float energy = COLOR.g * (0.09 + 0.69*light + 2.15*edge + 0.55*sweep + 0.2*emphasis);
		vec3 cyan = mix(vec3(0.005, 0.32, 0.64), vec3(0.42,0.93,1.0), COLOR.b*edge);
		vec3 tint = COLOR.r > 0.8 ? vec3(2.8, 1.05, 0.19) : cyan;
		ALBEDO = tint * energy * (1.0 + 0.17*stripe);
		ALPHA = clamp(0.27 + 0.20*light + 0.50*edge + 0.16*sweep + 0.12*stripe + 0.10*emphasis, 0.18, 0.96);
	}
}
