shader_type canvas_item;
render_mode unshaded;

// The captured shoulder view and both surfaces of the optical combiner
// share one pass. Keep the input transform in personal_terminal in sync.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 centre;
uniform vec2 extent;
uniform float tilt = .082;
uniform float reveal = 1.;
uniform float elapsed = 0.;
uniform float glint = 0.;

float rect_sdf(vec2 p, vec2 size) {
	vec2 d = abs(p - .5) * size - .5 * size + 4.;
	return length(max(d,0.)) + min(max(d.x,d.y),0.) - 4.;
}

void fragment() {
	vec2 q = (UV - centre) / extent;
	vec2 st = vec2(q.x, (q.y + .009*q.x)/(1.+tilt*q.x)) + .5;
	vec2 size = vec2(880.,690.);
	float d = rect_sdf(st,size);
	float back = rect_sdf(st - vec2(.010,.011),size);
	float rim = rect_sdf(st - vec2(.005,.0055),size);
	// Frame the same live player farther left without moving the game camera.
	vec2 world = mix(SCREEN_UV,vec2(.209,.1045)+SCREEN_UV*.791,reveal);
	float shade = exp(-max(0.,back)*.027);
	vec3 bg = textureLod(scene,world,.21*reveal).rgb;
	bg *= 1. - reveal * (.13 + .27*shade + .32*dot(UV-.5,UV-.5));
	vec3 color = bg;
	float aa = max(.65,fwidth(d)*.60);
	if (back < 2. || rim < 2. || d < 2.) {
		vec3 transmitted = textureLod(scene,world+vec2(.005,-.003),3.2).rgb;
		vec3 side = mix(vec3(.013,.063,.091),vec3(.26,.48,.53),
			.3+.32*cos(st.y*4.1)+.31*smoothstep(.95,1.,st.x));
		side += vec3(.3,.61,.71)*exp(-abs(back)*1.55);
		side += .12*exp(-abs(rim)*1.3);
		color = mix(bg,side,(1.-smoothstep(-aa,aa,min(back,rim)))*reveal);
		float key = max(0.,1.-length(st*vec2(1.12,.94)));
		float shine = st.x + st.y*.35 + glint + sin(elapsed*.47)*.038;
		float streak = smoothstep(.432,.448,shine)*(1.-smoothstep(.45,.635,shine));
		float lens = 1. - smoothstep(.94,.98,length((st-vec2(.222,-.41))*vec2(1.7,1.95)));
		float scan = sin(st.y*size.y*1.571);
		vec3 glass = vec3(.015,.066,.111)+vec3(.051,.126,.151)*key;
		glass += transmitted * (.105 + .07*key);
		glass += vec3(.39,.70,.81)*(.065*streak+.049*lens+.005*scan);
		glass += vec3(.18,.62,.77)*(.127*exp(-abs(d)*.069));
		glass += vec3(.23,.55,.68)*.13*exp(-abs(st.y-1.)*22.);
		// Transparent SubViewports return premultiplied pixels.
		vec4 content = texture(TEXTURE,clamp(st,vec2(.001),vec2(.999)));
		glass = glass * (1.-content.a) + content.rgb;
		glass += vec3(.55,.86,.95)*(.31+.53*key+.13*cos(st.y*6.))*exp(-abs(d+1.32)*.88);
		color = mix(color,glass,(1.-smoothstep(-aa,aa,d))*reveal);
	}
	COLOR = vec4(color,1.);
}
