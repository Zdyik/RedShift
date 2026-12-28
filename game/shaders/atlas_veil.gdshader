shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 light_dir;
varying vec3 radial;

void vertex() {
	radial = mat3(MODEL_MATRIX)*VERTEX;
}

void fragment() {
	float r = length(UV-.5)*4.8;
	float t = (r-1.12)/1.22;
	if (t < 0. || t > 1.) discard;
	float sun = dot(normalize(radial),light_dir);
	float day = smoothstep(-.8,1.,sun);
	float gap = 1. - smoothstep(.009,.014,abs(t-.381));
	gap = max(gap,1.-smoothstep(.017,.024,abs(t-.695)));
	gap = max(gap,1.-smoothstep(.006,.011,abs(t-.92)));
	float dust = .044*sin(73.*t) + .05*sin(168.*t+.73*sin(98.*t)) + .028*sin(410.*t);
	float density = smoothstep(.0,.24,t) * (1.-smoothstep(.95,1.,t));
	density *= .88 + dust - .33*smoothstep(.66,.72,t) - .32*gap;
	float shadow = smoothstep(-.94,-.75,sun);
	ALBEDO = mix(vec3(.14,.2,.27), vec3(.56,.42,.30),day) * (.60+.39*shadow+dust);
	ALPHA = clamp((1.-gap)*density*(.28+.72*shadow),0.,1.);
}
