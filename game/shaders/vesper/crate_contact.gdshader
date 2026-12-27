shader_type spatial;
render_mode unshaded, blend_mul, shadows_disabled, depth_draw_never, fog_disabled;
uniform bool flexible = false;
varying vec2 plane;
void vertex() {
	plane = VERTEX.xz;
}
void fragment() {
	// Local measurements from the 298 x 408 mm moulded crate before
	// instance scaling. The tied bags rest on a much rounder, uneven base.
	vec2 d = abs(plane)-vec2(.116,.171);
	float r = max(length(max(d,vec2(0.)))-.023,0.);
	if(flexible) {
		float fold = .014*sin(34.*plane.x+15.*plane.y)+.009*cos(47.*plane.y);
		r = max(length(plane*vec2(.94,1.09))-.154+fold,0.);
	}
	float core = 1.-smoothstep(.0,.044,r);
	float blocked = .5*(1.-r*inversesqrt(r*r+.0225));
	ALBEDO = vec3(1.-(.35*core+blocked)*(1.-smoothstep(.18,.30,r)));
	ALPHA = 1.;
}
