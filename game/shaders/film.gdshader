// Lens response below the HUD. Keep the dither anchored in screen pixels.
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float grain = 0.035;
uniform float vignette = 0.32;
uniform float fringe = 0.0015;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float r2 = dot(d, d);
	vec2 off = d * fringe * r2 * 4.0;
	vec3 c;
	c.r = texture(screen_tex, uv + off).r;
	c.g = texture(screen_tex, uv).g;
	c.b = texture(screen_tex, uv - off).b;
	// unsharp mask
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 blur = (texture(screen_tex, uv + vec2(px.x, 0)).rgb + texture(screen_tex, uv - vec2(px.x, 0)).rgb + texture(screen_tex, uv + vec2(0, px.y)).rgb + texture(screen_tex, uv - vec2(0, px.y)).rgb) * 0.25;
	vec3 detail = c - blur;
	float edge = max(abs(detail.r), max(abs(detail.g), abs(detail.b)));
	c += detail * mix(.35, .13, smoothstep(.06, .25, edge));
	c *= 1.0 - vignette * smoothstep(0.08, 0.55, r2 * 1.6);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float n = h(floor(FRAGCOORD.xy)) - 0.5;
	c += n * grain * (1.0 - l * 0.7);
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
