shader_type canvas_item;
render_mode unshaded;

// The UV of each disc holds its longitude and sine of latitude. Project
// the original 140 features in one batch, preserving their blending order.
uniform float angle;
uniform vec3 tint;

void vertex() {
	float longitude = UV.x + angle;
	float ring = sqrt(max(0.0, 1.0 - UV.y * UV.y));
	float x = cos(longitude) * ring;
	float z = sin(longitude) * ring;
	float lit = clamp(0.3 + 0.7 * (x * 0.6 + z * 0.8), 0.15, 1.0);
	VERTEX = vec2(x, UV.y) * 0.97 + VERTEX * max(z, 0.0);
	COLOR = vec4(tint * lit, 0.9);
}
