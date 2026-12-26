// Splinters of whatever was hit, tumbling under local gravity.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, skip_vertex_transform;
uniform float now = 0.;
varying vec3 tint;
void vertex() {
	vec4 info = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
	float age = now - info.x, t = age / info.y;
	vec3 vel = MODEL_MATRIX[0].xyz, q = MODEL_MATRIX[1].xyz, up = MODEL_MATRIX[2].xyz;
	float e = exp(-q.z * age);
	vec3 p = MODEL_MATRIX[3].xyz + vel * (1. - e) / max(q.z, .01) - up * q.y * age * age * .5;
	vec3 ax = normalize(vec3(sin(info.w * 40.), cos(info.w * 23.), sin(info.w * 71.) + .01));
	float a = age * (9. + 20. * info.w), c = cos(a), s = sin(a);
	float size = q.x * step(0., t) * smoothstep(1., .75, t);
	vec3 v = VERTEX * size * vec3(1., .55 + .5 * info.w, .35 + .5 * fract(info.w * 7.));
	v = v * c + cross(ax, v) * s + ax * dot(ax, v) * (1. - c);
	vec3 n = NORMAL * c + cross(ax, NORMAL) * s + ax * dot(ax, NORMAL) * (1. - c);
	VERTEX = (VIEW_MATRIX * vec4(p + v, 1.)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
}
void fragment() { ALBEDO = tint; ROUGHNESS = .75; }
