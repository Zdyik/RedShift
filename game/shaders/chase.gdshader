// Running "chaser" lights: pulses travel along the mesh's local -Z (toward the bay).
// The mesh is built in station space, so VERTEX.z is the distance along the guide channel.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.6, 0.25);
uniform float energy = 6.0;
uniform float spacing = 180.0;   // metres between pulses
uniform float speed = 160.0;     // metres per second
uniform float base = 0.08;
varying float sz;
void vertex() { sz = VERTEX.z; }
void fragment() {
	float ph = fract((sz + TIME * speed) / spacing);
	float pulse = pow(1.0 - ph, 10.0) + 0.6 * pow(1.0 - ph, 60.0);
	ALBEDO = col * energy * (base + pulse * 1.4);
}
