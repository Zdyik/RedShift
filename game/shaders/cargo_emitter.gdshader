shader_type spatial;
render_mode cull_disabled;

// Machined bezel, insulator, iris and lens share a revolved, stepped profile.
// Radius in millimetres. All markings follow the emitter as the wrist rolls.
uniform float power = 0.;
varying vec2 face;
void vertex() {
	face = VERTEX.xz * 1000.;
}

void fragment() {
	float r = length(face);
	float angle = atan(face.y, face.x + .00001);
	float dash = abs(fract((angle + .23)*.95493)-.5);
	vec3 cyan = vec3(.08,.76,1.);
	vec3 steel = vec3(.21,.27,.32);
	float spec = .78;
	float rough = .34;
	vec3 base = steel;
	vec3 light = vec3(0.);
	if (r > 16.4 || (r > 11.7 && r < 13.4)) {
		base = vec3(.018,.026,.032);
		spec = .22;
		rough = .58;
	} else if (r > 13.4) {
		base += .044*cos(29.*r);
		if (dash < .085 && r < 15.85 && r > 13.9) {
			base = vec3(.01);
			light = cyan*power*.88;
		}
	} else if (r > 9.45) {
		base = vec3(.035,.09,.115);
		light = cyan*(.09 + power*.85);
	} else if (r > 7.6) {
		base = vec3(.28,.15,.06);
	} else {
		spec = .48;
		rough = .12;
		base = vec3(.002,.034,.054);
		light = (cyan*1.03 + vec3(1.1)*smoothstep(2.8,7.,7.6-r))*power*1.48;
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = spec;
	EMISSION = light;
}
