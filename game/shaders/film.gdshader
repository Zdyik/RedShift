// Lens response below the HUD. Keep the dither anchored in screen pixels.
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float grain = 0.035;
uniform float vignette = 0.32;
uniform float fringe = 0.0015;
uniform bool adaptive_detail=false;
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
	vec3 east=texture(screen_tex,uv+vec2(px.x,0)).rgb;
	vec3 west=texture(screen_tex,uv-vec2(px.x,0)).rgb;
	vec3 north=texture(screen_tex,uv-vec2(0,px.y)).rgb;
	vec3 south=texture(screen_tex,uv+vec2(0,px.y)).rgb;
	vec3 blur = (east+west+north+south)*.25;
	vec3 detail = c - blur;
	float edge = max(abs(detail.r), max(abs(detail.g), abs(detail.b)));
	if(adaptive_detail){
		// Use the existing taps. Low-contrast texture can take detail, but
		// bright borders, emissive text and silhouettes have little headroom.
		vec3 weights=vec3(.2126,.7152,.0722);
		vec3 lo=min(c,min(min(east,west),min(north,south)));
		vec3 hi=max(c,max(max(east,west),max(north,south)));
		float range_=dot(hi-lo,weights);
		float headroom=max(0.,min(dot(lo,weights),1.-dot(hi,weights)));
		float gain=.265*smoothstep(.005,.115,headroom)*(1.-smoothstep(.052,.31,range_));
		float fine=dot(detail,weights);
		// In the relay's repeating masonry, an isolated sample of a cool
		// room between warm bricks can alternate hue on successive jitters.
		// Reuse the four taps as a chroma-only tent. A long colour edge
		// has at least one coherent axis and needs much less filtering.
		vec3 chroma=detail-vec3(fine);
		vec3 horiz=c-.5*(east+west);
		vec3 vert=c-.5*(north+south);
		float isolated=min(length(horiz-vec3(dot(horiz,weights))),
		                   length(vert-vec3(dot(vert,weights))));
		float reject=smoothstep(.003,.043,length(chroma))*
		             (.56+.29*smoothstep(.006,.038,isolated));
		c-=chroma*reject;
		// Isolated high-contrast impulses only. A straight silhouette
		// has a small second difference along the edge and is retained.
		float peak=min(abs(dot(horiz,weights)),abs(dot(vert,weights)));
		float impulse=smoothstep(.042,.167,peak)*smoothstep(.053,.23,abs(fine));
		c-=vec3(.245*fine*impulse);
		c+=vec3(clamp(fine*gain,-.017,.017));
		// Restrain very bright chroma in the display-referred shoulder.
		float luma=dot(c,weights);
		c=mix(c,vec3(luma),.14*smoothstep(.65,.99,luma));
	}else{
		c += detail * mix(.35, .13, smoothstep(.06, .25, edge));
	}
	c *= 1.0 - vignette * smoothstep(0.08, 0.55, r2 * 1.6);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float n = h(floor(FRAGCOORD.xy)) - 0.5;
	c += n * grain * (1.0 - l * 0.7);
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
