// An arch projects across the opening. Pulse follows the actual customs
// clearance timer; the near-transparent idle curtain never occludes traffic.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float pulse = 0.;

void fragment(){
	vec2 p=UV*4.;
	vec2 footprint=max(fwidth(p),vec2(.0001));
	float bank=min(p.x,4.-p.x);
	float edge=exp2(-bank*4.);
	float ripple=cos(p.y*78.53982)*(1.-smoothstep(.015,.037,footprint.y));
	float y=p.y-4.*(1.-pulse);
	float width=.011+.47*footprint.y;
	float line=exp2(-y*y/(width*width))*.011/width;
	float lobe=exp2(-abs(y)*14.);
	float sweep=smoothstep(.0,.16,pulse)*(line+.53*lobe);
	float fill=.67+.36*edge+.19*ripple*edge;
	ALBEDO=vec3(.127,.676,1.)*(1.+.29*edge);
	EMISSION=vec3(.101,.606,1.)*((.6+5.*pulse)*fill+3.45*sweep);
	// An idle gate leaves clear air between the projectors. The sweep
	// and indicator still use the clearance controller's original timer.
	float idle=.009+.07*edge*edge;
	ALPHA=clamp((idle+.31*pulse)*fill+.46*sweep,.0,.77);
}
