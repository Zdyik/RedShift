shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

// The field is projected on a plane ahead of the windshield, so console
// silhouettes occlude it and the convergence point follows the flight axis.
uniform float veil = 1.0;
uniform float elapsed = 0.0;
uniform float charge = 0.0;
varying vec2 slope;

void vertex() {
	slope = VERTEX.xy / 140.;
}

float hash(float n) {
	return fract(sin(mod(n, 8191.) * 18.721) * 3152.422);
}

// Each angular sector contains an independently accelerated, tapered trail.
// The footprint in the image plane sets a lower bound on line width.
vec3 stream(float angle, float radius, float px, float count, float phase, float thickness) {
	float turn = angle * count;
	float id = floor(turn);
	float seed = hash(id + count);
	float along = fract(phase * (.63 + .37 * seed) + hash(id + 43.1));
	float head = 2.95 * along * along;
	float delta = (head - radius) / max(.02, head);
	float fade = smoothstep(-.04, .05, delta) * (1. - smoothstep(.07, .83, delta));
	float distance_to_axis = abs(fract(turn) - .23 - .54 * hash(id + .6)) * 6.283185 * radius / count;
	float width = max(.54 * px, thickness * (1.15 - delta) * (.2 + radius));
	float x = distance_to_axis / width;
	float hot = exp(-x * x) + .12 * exp(-x * .42);
	vec3 tint = mix(vec3(.12,.48,1.), vec3(.58,.87,1.), seed);
	if (seed > .95) tint = vec3(1.,.64,.29);
	return hot * tint * fade * (.52 + seed) * smoothstep(.026,.17,radius);
}

void fragment() {
	float r = length(slope);
	float a = atan(slope.y, slope.x + .000001) * .159154943 + .5;
	float px = max(length(dFdx(slope)), length(dFdy(slope)));
	float accel = smoothstep(.0, .92, elapsed);
	float burst = smoothstep(1.66, 2.55, elapsed);
	float phase = elapsed * (.29 + .34 * elapsed);
	vec3 ice = vec3(.32,.67,1.);
	vec3 light = ice * .018 * charge * exp(-r * 3.);
	if (elapsed > 0.) {
		vec3 trail = stream(a, r, px, 177., phase, .00235);
		trail += .48 * stream(fract(a + .379), r, px, 431., phase * .81, .0011);
		trail += .20 * stream(fract(a + .63), r, px, 79., phase * 1.27, .008);
		float dust = .5 + .25 * sin(51. * a + .4 * r) + .25 * cos(117. * a + 1.1);
		float corona = exp(-r * 3.1) * (.12 + .42 * dust) + exp(-abs(r - .17) * 8.) * .08;
		light += (trail * (1.1 + 1.9 * accel) + vec3(.07,.28,.69) * corona) * smoothstep(0., .46, elapsed);
		float core = exp(-r * 26.) * .6 + exp(-r * r * 1480.) * 2.5;
		float flare = exp(-abs(slope.y) * 200. - abs(slope.x) * 5.);
		light += ice * (core + .24 * flare) * accel;
		light += vec3(.53,.77,1.) * burst * (3.2 * exp(-r * 1.8) + .18) * (1. + dust * .33);
	}
	ALBEDO = light * veil;
	ALPHA = 1.0;
}
