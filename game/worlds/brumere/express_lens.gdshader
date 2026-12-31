shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, fog_disabled;

uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
varying flat vec3 source;
varying flat vec3 axis;

void vertex() {
	source = (MODELVIEW_MATRIX * vec4(0., 10.5, 0., 1.)).xyz;
	axis = -MODELVIEW_MATRIX[1].xyz;
}

void fragment() {
	// Integrate the section of the view ray in the cone up to the first
	// opaque surface. In view space this stays stable across world rebases.
	vec3 ray = normalize(VERTEX);
	float z = textureLod(depth, SCREEN_UV, 0.).r;
	vec4 opaque = INV_PROJECTION_MATRIX * vec4(2. * SCREEN_UV - 1., z, 1.);
	float end = min(length(VERTEX), length(opaque.xyz) / max(opaque.w, .00001));
	float h = -dot(axis, source);
	float dh = dot(ray, axis);
	vec3 radial = -source - axis * h;
	vec3 step_r = ray - axis * dh;
	float slope = 5.39 / 21.;
	float r = .31 + slope * h;
	float dr = slope * dh;
	float a = dot(step_r, step_r) - dr * dr;
	float b = dot(step_r, radial) - r * dr;
	float c = dot(radial, radial) - r * r;
	float start = 0.;
	if (abs(dh) > .0001) {
		float tip = -h / dh;
		float base = (21. - h) / dh;
		start = max(start, min(tip, base));
		end = min(end, max(tip, base));
	}
	float disc = b * b - a * c;
	if (disc > 0. && abs(a) > .0001) {
		float t = (-b - sqrt(disc)) / a;
		float u = (-b + sqrt(disc)) / a;
		if (a > 0. || dh > 0.) start = max(start, t);
		if (a > 0. || dh < 0.) end = min(end, u);
	}
	if (end <= start) discard;
	float step_size = (end - start) / 10.;
	float fog = 0.;
	for (int i = 0; i < 10; i++) {
		float t = start + (float(i) + .5) * step_size;
		float x = h + dh * t;
		vec3 offset = (radial + step_r * t) / max(.01, r + dr * t);
		float scatter = max(0., 1. - dot(offset, offset));
		float profile = scatter*scatter;
		// A broad weak fringe and an axial lobe, both cut off by
		// the first opaque surface and by the rim of the reflector.
		fog += profile*(.53+.61*profile*profile)*(1. - smoothstep(8., 21., x)) / (1. + x * .67);
	}
	float strength = (.128 - .032 * dh) * step_size * fog * (1. - smoothstep(74., 117., length(source)));
	ALBEDO = vec3(1., .64, .294) * strength;
	ALPHA = 1.;
}
