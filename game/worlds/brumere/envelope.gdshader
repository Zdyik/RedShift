shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 pennant : source_color;
varying vec3 shell;

void vertex() {
	// Stretch a sphere to a fuller bow. The eighteen gores swell between
	// seams, and the silhouette catches a narrow scallop in raking light.
	shell = VERTEX;
	float t = shell.y;
	float bulge = .99 + .01 * cos(UV.x * 113.097336);
	VERTEX.xz *= 9.16 * (1. + .19 * t) * bulge;
	VERTEX.y *= 27.4;
	NORMAL = normalize(vec3(shell.x, .3343 * (t + .19 * (2. * t * t - 1.)), shell.z));
}

void fragment() {
	float x = shell.y;
	float a = abs(x);
	float panel = UV.x * 18.;
	float seam = abs(fract(panel) - .5);
	float width = clamp(fwidth(panel), .012, .37);
	float rib = 1. - smoothstep(.032, .032 + width, seam);
	float stripe = smoothstep(-width, width, cos(panel * 3.141593));
	vec3 cream = vec3(.132,.123,.093);
	vec3 dye = mix(mix(vec3(.049,.064,.061),pennant.rgb,.27), cream, stripe*.53);
	vec3 braid = vec3(.241,.152,.062);
	// Laced cloth, binding straps, end bands and gold piping.
	float straps = 1. - smoothstep(.007, .015, abs(fract(x * 4. + .5) - .5) * .25);
	float edging = min(min(abs(a - .621), abs(a - .776)), abs(a - .927));
	if ((a > .62 && a < .78) || a > .926) dye = pennant.rgb * .617;
	float gold = max(rib * .56, 1. - smoothstep(.01, .02, edging));
	dye *= 1. - straps * .58;
	// Stamped sun on each broadside.
	vec2 p = vec2(x * 3., shell.x);
	float r = length(p);
	if (r < .608) {
		dye = vec3(.014, .033, .041);
		float spoke = abs(sin(atan(p.x, p.y + .0001) * 6.));
		gold = float(r > .535 || r < .16 || abs(r - .413) < .033 || (r < .51 && spoke < .32));
	}
	float grain = texture(weave, UV * vec2(9., 13.)).r;
	ALBEDO = mix(dye * (.75 + .73 * grain), braid, gold);
	ROUGHNESS = .86 - .48 * gold;
	METALLIC = gold * .62;
	// The gilded seams only reflect the sky. The actual beacons on the
	// nose and gondola remain visible when the hull goes into cloud.
	ALBEDO*=.84+.22*texture(weave,UV*vec2(15.,4.)).g;
	EMISSION = vec3(.0);
}
