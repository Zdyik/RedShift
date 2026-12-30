shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D sun_map : source_color, filter_linear_mipmap, repeat_disable;
uniform bool halo = false;
uniform vec3 tint : source_color;

void vertex() {
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.), MODELVIEW_MATRIX[3]);
}

void fragment() {
	if (halo) {
		float r = length(UV-.5)*2.7;
		ALBEDO = tint;
		ALPHA = .082*exp(-20.*abs(r-1.))*(1.-smoothstep(1.23,1.35,r));
	} else {
		vec4 glow = texture(sun_map, UV);
		float d = length(UV-.5)*2.;
		ALBEDO = glow.rgb * (1.+.12*(1.-smoothstep(.13,.48,d)));
		ALPHA = glow.a * (1.-smoothstep(.53,1.,d)) * (1.-.58*smoothstep(.18,.38,d));
	}
}
