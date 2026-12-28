shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"

// The camera is only ~0.1 radii above this surface. Project the two
// cloud samples along the eye and light rays to keep parallax at the limb.
uniform vec3 sun_dir = vec3(0.0, 0.8, 0.6);
varying vec3 normal_world;

void vertex() {
	normal_world = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 cloud_point(vec3 surface, vec3 dir) {
	float mu = max(dot(surface, dir), 0.);
	return surface + dir * (sqrt(mu * mu + .011) - mu);
}

float weather(vec3 p) {
	// Shear the cloud banks along the trade winds.
	vec3 q = p * vec3(16., 23., 30.) + vec3(TIME * .002, 1.6, 4.3);
	float flow = fbm3(q * .46, 4) - .5;
	q.xz += vec2(1.8, .66) * flow;
	float broad = fbm3(q, 6);
	float detail = fbm3(q * 5.3 + flow * 3., 5);
	float body = smoothstep(.435, .72, broad * .69 + detail * .31);
	return body * (.51 + .57 * detail);
}

void fragment() {
	vec3 p = normalize(normal_world);
	vec3 v = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
	vec3 sun = normalize(sun_dir);
	float ndl = dot(sun, p);
	float day = smoothstep(-.1, .29, ndl);
	float grazing = 1. - clamp(dot(v, p), 0., 1.);
	vec3 q = p * 16. + vec3(6.2, 1.4, 7.3);
	float coast = fbm3(q * .72 + fbm3(q * 3.2, 4) * .86, 7);
	float land = smoothstep(.578, .603, coast);
	float ridges = 0.;
	if (land > 0.) ridges = 1. - abs(fbm3(q * 9.0, 4) * 2. - 1.);
	vec3 ocean = mix(vec3(.004,.022,.068), vec3(.016,.14,.19), smoothstep(.46,.611,coast));
	vec3 earth = mix(vec3(.036,.083,.065), vec3(.26,.204,.122), smoothstep(.55,.74,coast));
	vec3 surface = mix(ocean, earth * (.42 + .65 * ridges), land);
	float ocean_glint = pow(max(0.,dot(reflect(-sun,p),v)), 36.) * (1. - land);
	surface += vec3(1.,.87,.75) * ocean_glint * .55;
	vec3 air = cloud_point(p, v);
	float banks = weather(air);
	float shade = weather(cloud_point(p, sun));
	float cirrus = smoothstep(.51, .75, fbm3(air * vec3(65.,110.,185.) + 3.2 * banks, 4));
	vec3 clouds = mix(vec3(.49,.62,.79),vec3(.98,.965,.926), clamp(.64 + 1.35 * (banks - shade), 0., 1.));
	float veil = clamp(banks * .84 + .22 * cirrus, .0, .95);
	vec3 result = mix(surface * (1. - .74 * shade), clouds, veil);
	result *= .025 + day * (.42 + .78 * max(ndl, 0.));
	// Trace the night-side coast with settled regions and their satellites.
	float coast_band=1.-smoothstep(.01,.073,abs(coast-.608));
	if (day < 1. && land > 0. && coast_band > 0.) {
		float hubs=smoothstep(.59,.78,fbm3(p*156.,4));
		float towns=smoothstep(.72,.84,vnoise3(p*1880.));
		result+=vec3(1.,.546,.249)*hubs*coast_band*land*(.10+3.7*towns)*(1.-day)*(1.-veil);
	}
	float haze = pow(grazing, 3.05);
	result = mix(result,vec3(.101,.295,.61), haze * day);
	result += vec3(.54,.78,1.) * pow(grazing, 18.) * day;
	ALBEDO = result;
}
