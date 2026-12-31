shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap;
uniform sampler2D touch : repeat_enable, filter_linear_mipmap;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap;
// Inside the bell the cotton wick has a hot core and a cooler, soot-stained
// shoulder. Evaluate in unscaled lamp coordinates; preserve the brass cage.
varying vec3 bell;
varying flat vec3 right;
varying flat vec3 up;
varying flat vec3 back;
void vertex(){
	bell = (VERTEX-vec3(0.,.094,0.))/.0352;
	right = normalize(MODELVIEW_MATRIX[0].xyz);
	up = normalize(MODELVIEW_MATRIX[1].xyz);
	back = normalize(MODELVIEW_MATRIX[2].xyz);
}
void fragment() {
	vec3 eye = vec3(dot(VIEW,right),dot(VIEW,up),dot(VIEW,back));
	float h = dot(eye.xz,eye.xz);
	float side = smoothstep(.065,.42,h);
	float distance_to_axis = dot(bell.xz,eye.xz)/max(.04,h);
	vec3 at = bell-eye*distance_to_axis;
	float aa = max(.003,max(length(dFdx(bell)),length(dFdy(bell))));
	float close = 1.-smoothstep(.086,.37,aa);
	float flicker = .64*sin(TIME*9.74)+.36*sin(TIME*13.1);
	// The wick is fixed. Only the tip of the flame responds to the draft.
	float lift = smoothstep(-.41,.36,at.y);
	at.x -= lift*lift*.073*flicker;
	float u = length(at.xz);
	float v = (at.y+.136)/(1.+.052*flicker);
	float shape = length(vec2(u/(.182-.141*lift*lift),v*2.31));
	float fire = 1.-smoothstep(.61,1.16+aa,shape);
	float blue = exp(-11.*abs(at.y+.414))*smoothstep(.054,.133,u);
	float hollow = exp(-u*u*104.-pow(abs(at.y+.357)*5.,2.));
	float wick = (1.-smoothstep(.071,.112+aa,u))*(1.-smoothstep(-.51,-.447,at.y));
	float ring = (1.-smoothstep(.21,.29+aa,u))*(1.-smoothstep(-.61,-.55,at.y));
	float facing = clamp(dot(NORMAL,VIEW),0.,1.);
	// Keep the glass in the transparent pass so that real folds in the
	// cage, scenery and the back of the wick remain visible through it.
	float a = atan(bell.z,bell.x+.00001)/TAU;
	vec2 st = vec2(a,.27*bell.y+.47);
	float mip = clamp(log2(aa*291.),.0,9.);
	float film = textureLod(deposits,st,mip).r;
	float rub = textureLod(touch,st*2.,mip+1.).r;
	float hair = textureLod(scratches,st,mip).r;
	float rim = pow(1.-facing,4.);
	float soot = smoothstep(.28,1.08,bell.y+.4*film+.29*rub);
	float haze = clamp(.17+.29*film+.47*hair+.19*rub+.48*rim+.43*soot,.16,.86);
	float diffuse = exp(-3.63*pow(abs(bell.y+.19),2.));
	float blur = exp(-9.1*u*u-4.1*v*v);
	vec3 glass = vec3(.29,.087,.018)*(.12+diffuse)+vec3(.13,.21,.29)*rim;
	vec3 ember = vec3(1.89,.53,.092)*blur;
	ember += vec3(9.7,4.62,1.17)*fire*(1.-.97*hollow)+vec3(.16,.53,1.1)*blue*fire;
	float brass = max(ring,wick);
	ember = mix(ember,vec3(.41,.175,.061)*exp(-abs(at.y+.57)*77.),brass);
	ember = mix(vec3(.93,.29,.051)*diffuse,ember,side*close);
	ALBEDO = vec3(.023,.013,.006);
	EMISSION = (glass+ember)*(.57+.43*facing)*(1.-.89*soot)*(1.+.036*flicker);
	ALPHA = mix(.8,mix(haze,1.,max(max(brass,fire),blur*.84)),side*close);
	ROUGHNESS = .194+.16*soot+.19*film;
	SPECULAR = .17;
}
