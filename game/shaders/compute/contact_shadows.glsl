#[compute]
#version 450
// Screen-space contact shadows for the key (sun) light. Reconstructs view-space position from the
// reversed-Z depth buffer, ray-marches a short distance toward the light, and darkens pixels whose
// path to the light is blocked by nearby geometry. Grounds characters, props and rocks where
// cascaded shadow maps are too coarse.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D color_image;
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(rgba8, set = 0, binding = 2) readonly uniform image2D response;
layout(push_constant, std430) uniform Params {
	vec2 size;
	float near_p;
	float far_p;
	vec4 light_dir;     // xyz: direction toward the light in view space, w: strength
	float tan_half_y;
	float aspect;
	float max_dist;     // metres marched
	float thickness;    // metres a depth sample may occlude
} p;

float lin_depth(float d) { return p.far_p * p.near_p / (d * (p.far_p - p.near_p) + p.near_p); }
vec3 view_pos(vec2 uv, float z) {
	vec2 ndc = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
	return vec3(ndc.x * p.tan_half_y * p.aspect * z, ndc.y * p.tan_half_y * z, -z);
}
vec2 project(vec3 v) {
	float z = -v.z;
	vec2 ndc = vec2(v.x / (z * p.tan_half_y * p.aspect), v.y / (z * p.tan_half_y));
	return vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5);
}
float ign(vec2 px) { return fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715)))); }

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy);
	if (px.x >= int(p.size.x) || px.y >= int(p.size.y)) return;
	vec2 uv = (vec2(px) + 0.5) / p.size;
	float d = texture(depth_tex, uv).r;
	if (d <= 0.00001) return;                      // sky
	float z = lin_depth(d);
	if (z > 120.0) return;
	// Enclosed decks have no direct sun. The near-field pass still
	// contributes below ten metres, independently of the key light.
	if (p.light_dir.w == 0.0) {
		vec3 attenuation = imageLoad(response, px).rgb;
		if (all(equal(attenuation, vec3(1.0)))) return;
		vec4 lit = imageLoad(color_image, px);
		lit.rgb *= attenuation;
		imageStore(color_image, px, lit);
		return;
	}
	vec3 P = view_pos(uv, z);
	vec3 L = normalize(p.light_dir.xyz);
	const int STEPS = 20;
	float dist = p.max_dist * clamp(z / 6.0, 0.35, 1.0);
	float stp = dist / float(STEPS);
	float jitter = ign(vec2(px));
	vec3 S = P + L * (z * 0.004 + 0.01);
	float shadow = 0.0;
	for (int i = 0; i < STEPS; i++) {
		S += L * stp * (i == 0 ? jitter : 1.0);
		if (S.z > -p.near_p) break;
		vec2 suv = project(S);
		if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) break;
		float sz = lin_depth(texture(depth_tex, suv).r);
		float delta = -S.z - sz;                       // >0: scene is in front of the ray sample
		// Retain fine blockers close to the camera. At the far end
		// of the march restore the original slope tolerance.
		float bias = mix(.003, .02, smoothstep(.0, .12, length(S-P))) + z*.0015;
		float limit=min(p.thickness,.013+length(S-P)*1.65+z*.003);
		if (delta > bias && delta < limit) {
			float edge = smoothstep(0.0, 0.08, min(min(suv.x, 1.0 - suv.x), min(suv.y, 1.0 - suv.y)));
			shadow = max(shadow, (1.0 - float(i) / float(STEPS)) * edge * smoothstep(bias, bias*2.,delta) * (1.-smoothstep(limit*.65,limit,delta)));
		}
		// Every remaining sample is bounded by its decreasing weight.
		if (shadow >= 1.0 - float(i + 1) / float(STEPS)) break;
	}
	float fade = 1.0 - smoothstep(60.0, 120.0, z);
	vec4 c = imageLoad(color_image, px);
	vec3 nearby = imageLoad(response, px).rgb;
	// Limit stacking of the two estimates at an already dark contact.
	float direct = clamp(shadow * p.light_dir.w * fade, 0.0, 0.85);
	c.rgb *= mix(nearby,vec3(1.),direct) * (1.0-direct);
	imageStore(color_image, px, c);
}
