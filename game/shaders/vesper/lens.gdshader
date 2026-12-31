shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;

// The scene has already been tonemapped. Leave the highlights intact
// while shaping the midtones and softening the toe near black.
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 p = (uv-.5)*vec2(1.55,1.);
	float r2 = dot(p,p);
	vec3 c = textureLod(frame,uv,0.).rgb;
	vec3 across = .5*(textureLod(frame,uv+px*vec2(-1.,0.),0.).rgb+
		textureLod(frame,uv+px*vec2(1.,0.),0.).rgb);
	vec3 along = .5*(textureLod(frame,uv+px*vec2(0.,1.),0.).rgb+
		textureLod(frame,uv+px*vec2(0.,-1.),0.).rgb);
	vec3 surround = .5*(across+along);
	// A single saturated sample on a distant rail can switch colour as
	// the raster moves across it. Use the existing taps to limit chroma
	// excursions without softening the luminance edge or the HUD.
	vec3 detail = c-surround;
	float contrast = dot(detail,vec3(.2126,.7152,.0722));
	vec3 fringe = detail-contrast;
	float range_rgb = max(max(fringe.r,fringe.g),fringe.b)-min(min(fringe.r,fringe.g),fringe.b);
	float isolate = smoothstep(.014,.107,range_rgb);
	c -= fringe*(.71*isolate);
	// A sharp step along one axis belongs to the building. Limit gain
	// where a point source is isolated along both axes at once.
	vec3 weights=vec3(.2126,.7152,.0722);
	float peak=min(abs(dot(across-c,weights)),abs(dot(along-c,weights)));
	float point=smoothstep(.024,.097,peak)*smoothstep(.033,.119,abs(contrast));
	c += mix(clamp(contrast,-.036,.036)*(.38-.58*r2)*(1.-.92*isolate),
			-.205*contrast,point);
	vec3 light = max(c-vec3(.62),vec3(0.));
	float y = dot(c,vec3(.2126,.7152,.0722));
	c += light*.053;
	c = c*(1.0+.095*smoothstep(.03,.52,y)-.095*smoothstep(.53,.96,y));
	c = mix(c,c*vec3(.925,.965,.997),1.-smoothstep(.0,.23,y));
	c *= 1.-.139*r2*r2;
	// Preserve paint and wood detail in deep shade under awnings.
	c += vec3(.0105,.011,.012)*(1.-smoothstep(.012,.14,y));
	// A small, sensor-fixed dither is sufficient at night. Advancing
	// this pattern at 24 Hz made a stationary skyline twinkle.
	float n = fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	c += (n-.5)*.0042*(1.-smoothstep(.35,.93,y));
	COLOR = vec4(clamp(c,vec3(.0),vec3(1.)),1.);
}
