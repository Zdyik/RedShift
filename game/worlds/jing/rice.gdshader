shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D panicles : filter_linear_mipmap, repeat_disable;
uniform bool photo = false;
varying vec3 soft;
varying vec2 tint;
varying float vanish;

void vertex() {
	vec3 pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 p = pos.xz*vec2(.39269908,.29452431);
	// A broad gust crossing the slope, with faster ripples on the ears.
	float wave = sin(1.66*TIME-p.x-p.y);
	float wind = .74+.52*wave+.29*sin(2.32*TIME-p.y*2.+p.x*.5);
	float seed = INSTANCE_CUSTOM.y;
	float breeze = sin(4.34*TIME+seed*6.28+p.x*3.)*.23;
	float flex = 1.-UV.y;
	vec2 shift = vec2(.142,.091)*flex*flex*(wind+breeze);
	VERTEX.xz += vec2(dot(shift,MODEL_MATRIX[0].xz),dot(shift,MODEL_MATRIX[2].xz));
	float distance_to_eye = distance(MODEL_MATRIX[3].xyz,CAMERA_POSITION_WORLD);
	vanish = photo ? smoothstep(53.+seed*5.,83.+seed*4.,distance_to_eye) : smoothstep(33.+seed*5.,54.+seed*3.,distance_to_eye);
	VERTEX.y -= vanish*(VERTEX.y+.186);
	soft = MODELVIEW_NORMAL_MATRIX*NORMAL;
	tint = vec2(INSTANCE_CUSTOM.r,.72+.34*seed+.102*wave);
}

void fragment() {
	if (vanish>.998) discard;
	vec4 ink = texture(panicles,UV);
	if (ink.a<.32) discard;
	vec2 pigment = ink.rg/max(ink.a,.01);
	vec3 blade = mix(vec3(.104,.166,.022),vec3(.222,.178,.018),tint.x);
	vec3 seed = mix(vec3(.482,.352,.038),vec3(.743,.433,.065),tint.x);
	if (photo) {
		blade = mix(vec3(.061,.096,.026),vec3(.165,.121,.037),tint.x);
		seed = mix(vec3(.321,.239,.067),vec3(.492,.286,.069),tint.x);
		seed *= .89+.19*sin(UV.y*361.+UV.x*147.);
	}
	vec3 c = mix(blade,seed,pigment.y);
	c *= (1.12-.96*UV.y)*(.22+1.04*pigment.r)*tint.y;
	NORMAL = normalize(soft);
	ALBEDO = c;
	ROUGHNESS = .78;
	SPECULAR = .14;
	BACKLIGHT = c*vec3(.32,.26,.12);
	AO = photo ? .48+.52*(1.-UV.y) : 1.;
	EMISSION = photo ? vec3(0.) : .065*c;
}
