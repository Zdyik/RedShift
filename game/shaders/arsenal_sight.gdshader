// Collimated reticle. It is placed by the angle between the eye and the bore, so it stays on the point
// of aim wherever the eye sits behind the glass, and slides off the edge when the weapon is canted.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform vec3 ink : source_color = vec3(1., .29, .17);
uniform int shape = 0;
uniform bool live = true;
uniform float bright = 1.;
varying vec3 pos;
void vertex() { pos = VERTEX; }
float line(float d, float w) { float f = fwidth(d) * 1.2; return 1. - smoothstep(w - f, w + f, abs(d)); }
void fragment() {
	vec3 ray = normalize(VERTEX);
	vec3 fwd = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(1., 0., 0., 0.)).xyz);
	vec3 up = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0., 1., 0., 0.)).xyz);
	up = normalize(up - fwd * dot(up, fwd));
	vec3 side = cross(fwd, up);
	float z = max(dot(ray, fwd), .001);
	vec2 q = vec2(dot(ray, side), dot(ray, up)) / z * 100.;       // hundredths of a radian
	float r = length(q);
	float a = 0.;
	float dot_ = 1. - smoothstep(.10, .10 + fwidth(r) * 1.5 + .02, r);
	if (shape == 0) a = dot_ + line(r - 1.35, .055) * step(.35, abs(abs(atan(q.y, q.x)) - 1.5708)) * step(.35, min(abs(q.x), 9.)) + line(q.x, .05) * step(1.05, -q.y) * step(-q.y, 1.9);
	else if (shape == 1) a = dot_ + line(max(abs(q.x), abs(q.y)) - 1.2, .06) * step(.7, min(abs(q.x), abs(q.y)));
	else if (shape == 2) a = dot_ + line(r - 2.1, .08) * step(.5, fract(atan(q.y, q.x) / 6.2832 * 6. + .25));
	else if (shape == 3) { a = dot_ + line(r - 1.5, .06) * step(q.y, 0.); for (int i = 1; i < 6; i++) { float y = -float(i) * .85; a += line(q.y - y, .045) * step(abs(q.x), .62 - float(i) * .06); } }
	else if (shape == 4) a = dot_ + line(abs(q.x) - 1.5 + abs(q.y) * .5, .06) * step(abs(q.y), .8) + line(q.y, .05) * step(1.7, abs(q.x)) * step(abs(q.x), 2.6);
	else { float t = atan(q.y, q.x); a = dot_ + line(r - 1.3, .07) * step(.28, abs(sin(t * 1.5 + 2.356))); }
	float rim = pow(1. - clamp(abs(dot(NORMAL, VIEW)), 0., 1.), 3.);
	float face = smoothstep(.55, .95, z) * (live ? 1. : 0.);
	a = clamp(a, 0., 1.) * face * bright;
	vec3 glass = vec3(.10, .34, .40);
	ALBEDO = mix(glass, ink * 3.2 + vec3(.5) * dot_, a);
	ALPHA = clamp(mix(live ? .055 + rim * .35 : .42 + rim * .4, 1., a), 0., 1.);
}
