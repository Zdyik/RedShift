shader_type canvas_item;
uniform vec2 focus=vec2(.745,.414);
uniform float expand=0.;
void fragment(){
	vec2 p=(UV-focus)*vec2(1.64,1.);
	p.y+=p.x*.17;
	float d=length(p);
	float glow=exp(-d*d*mix(6.,3.,expand));
	vec3 col=mix(vec3(.023,.040,.078),vec3(.105,.207,.323),glow);
	col+=vec3(.052,.086,.11)*exp(-abs(p.y+.2)*6.-d*1.6);
	float slash=UV.x+UV.y*.27;
	col+=vec3(.013,.018,.03)*smoothstep(.8,.93,slash);
	col+=vec3(.022,.036,.054)*smoothstep(.38,.95,slash)*(1.-smoothstep(.93,1.28,slash));
	col*=1.-.27*smoothstep(.32,.55,abs(UV.y-.5));
	vec2 g=abs(fract(p*24.+.5)-.5);
	float line=1.-smoothstep(.004,.022,min(g.x,g.y));
	col+=vec3(.013,.024,.031)*line*glow;
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
	COLOR=vec4(col+(grain-.5)*.016,1.);
}
