shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D surface_map : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 light_dir;
uniform vec3 limb : source_color;
uniform float spin = .004;
uniform bool giant = false;
uniform bool satellite = false;
varying vec3 local;
varying vec3 axis;

void vertex() {
	local = NORMAL;
	axis = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 p = normalize(local);
	vec2 uv = vec2(atan(p.x,p.z)/TAU + .5 + .363 + TIME*spin,
			clamp(.5 - asin(clamp(p.y,-1.,1.))/PI, .001, .999));
	vec3 n = normalize(axis);
	float q = dot(n,light_dir);
	float edge = 1. - max(dot(n, INV_VIEW_MATRIX[2].xyz), 0.);
	float day = smoothstep(-.17,.22,q);
	float lit = .048 + .975 * pow(clamp(q+.035,0.,1.),.72);
	if (giant) {
		// Intersect the ray toward the star with the equatorial ring plane.
		vec3 sun = inverse(mat3(MODEL_MATRIX))*light_dir;
		float t = -p.y / (sun.y + .0001);
		float r = length(p + t*sun);
		if (t > 0.) lit *= 1. - .27*smoothstep(1.18,1.32,r)*(1.-smoothstep(1.84,2.25,r));
	}
	vec3 rgb = texture(surface_map,uv,-.82).rgb * lit*lit;
	if (satellite) rgb = vec3(1.,.93,.82) * (dot(rgb,vec3(.72,.35,.21))+.14*lit);
	rgb += mix(vec3(.012,.023,.042),limb*1.55,day) * pow(edge,3.);
	ALBEDO = rgb + limb * .016 * day;
}
