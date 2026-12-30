shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D sky_map : source_color, filter_linear, repeat_disable;
uniform vec2 drift;
void vertex() {
	POSITION = vec4(VERTEX.xy, .00001, 1.);
}
void fragment() {
	ALBEDO = texture(sky_map,SCREEN_UV*.94 + .03 + drift).rgb;
}
