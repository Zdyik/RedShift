shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_lambert_wrap;
varying vec3 pigment;

void vertex() {
	float t = UV.y;
	vec2 flow = INSTANCE_CUSTOM.rg;
	float reach = max(.0,VERTEX.y-MODEL_MATRIX[3].y);
	// Whole spatial periods across a 512 m rebase. A short wave travels
	// toward the free tip, while the root stays fixed to the bed.
	float phase = dot(VERTEX.xz,vec2(193.,37.)*(TAU/512.))-TIME*3.83+INSTANCE_CUSTOM.a;
	float bend = .54+.12*sin(phase-2.84*t)+.06*cos(phase*3.-4.32*t);
	VERTEX.xz += reach*t*(flow*bend+vec2(.0,.14*sin(phase)));
	VERTEX.y -= reach*t*t*min(.61,.39*length(flow)*bend);
	pigment = pow(COLOR.rgb,vec3(2.2))*(.76+.34*INSTANCE_CUSTOM.b);
}

void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if (dot(face,VIEW)<.0) face = -face;
	float rib = 1.-smoothstep(.02,.19,abs(UV.x));
	float grain = .87+.09*sin(17.*UV.x+UV.y)+.21*rib;
	NORMAL = normalize(face+NORMAL*.24);
	ALBEDO = pigment*grain*(.29+.76*smoothstep(.0,.77,UV.y));
	ROUGHNESS = .62;
	SPECULAR = .091;
	BACKLIGHT = ALBEDO*.58;
}
