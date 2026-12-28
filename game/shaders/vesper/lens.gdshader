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
	vec3 surround = .25*(textureLod(frame,uv+px*vec2(-1.,0.),0.).rgb+
		textureLod(frame,uv+px*vec2(1.,0.),0.).rgb+
		textureLod(frame,uv+px*vec2(0.,1.),0.).rgb+
		textureLod(frame,uv+px*vec2(0.,-1.),0.).rgb);
	// Gentle edge recovery after TAA, bounded on bright text.
	vec3 detail = clamp(c-surround,vec3(-.036),vec3(.036));
	c += detail*(.47-.74*r2);
	vec3 light = max(c-vec3(.62),vec3(0.));
	float y = dot(c,vec3(.2126,.7152,.0722));
	c += light*.053;
	c = c*(1.0+.095*smoothstep(.03,.52,y)-.095*smoothstep(.53,.96,y));
	c = mix(c,c*vec3(.89,.934,.98),1.-smoothstep(.0,.23,y));
	c *= 1.-.24*r2*r2;
	// Preserve paint and wood detail in deep shade under awnings.
	c += vec3(.0105,.011,.012)*(1.-smoothstep(.012,.14,y));
	// Fine luminance noise under one 8-bit code value RMS at 900p.
	float n = fract(52.982*fract(dot(floor(FRAGCOORD.xy)+floor(TIME*24.),vec2(.06711056,.00583715))));
	c += (n-.5)*.011*(1.-smoothstep(.35,.93,y));
	COLOR = vec4(clamp(c,vec3(.0),vec3(1.)),1.);
}
