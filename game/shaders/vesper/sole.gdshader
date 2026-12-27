shader_type spatial;
render_mode unshaded, blend_mul, shadows_disabled, depth_draw_never, fog_disabled;
// Actor-local x/z, sole clearance and scale. One receiver per person, not
// a pair of detached black disks. Multiplication keeps the pavement hue.
instance uniform vec4 left_foot = vec4(-.10,-.05,.002,1.);
instance uniform vec4 right_foot = vec4(.10,-.05,.002,1.);
varying vec2 local;

void vertex() {
	local = VERTEX.xz;
}
float lobe(vec4 shoe) {
	float h = max(0.,shoe.z);
	vec2 d = abs(local-shoe.xy);
	// Capsule footprint. As the foot rises it loses the narrow core and
	// its remaining shadow is progressively less directional.
	d.y = max(0.,d.y-.082*shoe.w);
	float radius = .064*shoe.w;
	float gap = max(length(d)-radius,0.);
	float reach = .051+h*.54;
	float hard = (1.-smoothstep(.0,reach,gap))*(1.-smoothstep(.0,.071,h));
	float soft = exp(-gap/(.079+.41*h))*.118/(.118+h);
	return .39*hard+.35*soft;
}
void fragment() {
	float height = max(0.,min(left_foot.z,right_foot.z));
	vec2 b = local*vec2(2.43,2.21);
	float body = .31*exp(-dot(b,b))*.31/(height+.31);
	float core = max(lobe(left_foot),lobe(right_foot));
	float fade = 1.-smoothstep(.49,.712,max(abs(local.x),abs(local.y)));
	fade *= 1.-smoothstep(19.,25.,length(VERTEX));
	ALBEDO = vec3(1.-(body+core*(1.-body))*fade);
	ALPHA = 1.;
}
