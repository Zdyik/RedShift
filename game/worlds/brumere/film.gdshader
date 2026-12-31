shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;

void fragment(){
	vec2 uv = SCREEN_UV;
	vec2 dp = SCREEN_PIXEL_SIZE;
	vec3 c = textureLod(frame,uv,0.).rgb;
	// Recover a little microcontrast after temporal reconstruction. Bound
	// overshoot on silhouettes, leaded windows and backlit dial markings.
	vec3 a = textureLod(frame,uv+dp*vec2(-1.,0.),0.).rgb;
	vec3 b = textureLod(frame,uv+dp*vec2(1.,0.),0.).rgb;
	vec3 d = textureLod(frame,uv+dp*vec2(0.,-1.),0.).rgb;
	vec3 e = textureLod(frame,uv+dp*vec2(0.,1.),0.).rgb;
	vec3 avg = .25*(a+b+d+e);
	vec3 lo = min(min(a,b),min(d,e));
	vec3 hi = max(max(a,b),max(d,e));
	vec3 limit = min(vec3(.019),.29*min(c-lo,hi-c)+.003);
	limit = max(vec3(0.),limit);
	// Keep the edge response in luminance. Separate RGB sharpening makes
	// a brass reflection change hue as it crosses a pixel. Reconstruct
	// chroma over the same aperture, limiting the bleed at coloured signs.
	vec3 luma = vec3(.2126,.7152,.0722);
	vec3 signal = c-avg;
	float edge = dot(signal,luma);
	vec3 chroma = signal-edge;
	float peak = max(max(abs(chroma.r),abs(chroma.g)),abs(chroma.b));
	c -= chroma*min(.50,.042/max(.0001,peak));
	float bound = dot(limit,luma);
	c += clamp(edge*.52,-bound,bound);
	float y = dot(c,luma);
	// Gentle toe. Keep faint detail in dark timber and weave.
	c += vec3(.012,.014,.016)*(1.-smoothstep(.0,.167,y));
	vec2 p = uv-.5;
	c *= 1.-.098*smoothstep(.06,.57,dot(p,p));
	vec2 pixel = floor(FRAGCOORD.xy)+floor(TIME*24.)*vec2(37.,113.);
	float n = fract(52.982*fract(dot(pixel,vec2(.06711056,.00583715))));
	c += (n-.5)*mix(.006,.002,smoothstep(.05,.62,y));
	COLOR = vec4(c,1.);
}
