shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
varying vec2 pane;
void vertex(){
	// The observation gallery turns overhead as well as around corners.
	pane=abs(NORMAL.y)>.5 ? VERTEX.xz : vec2(VERTEX.x+VERTEX.z,VERTEX.y);
}
void fragment(){
	vec2 span=vec2(12.,17.);
	vec2 cell=fract((pane+vec2(-10.,2.))/span);
	vec2 margin=min(cell,1.-cell)*span;
	float border=min(margin.x,margin.y);
	float px=max(.001,length(fwidth(pane)));
	float aa=px*.39;
	float seam=(1.-smoothstep(.012,.024+aa,border))*min(1.,.051/px);
	float edge=1.-smoothstep(.02,.22,border);
	float bead=(1.-smoothstep(.005,.016+aa,abs(border-.066)))*min(1.,.029/px);
	// A compression plate on each corner, with a stainless steel pin.
	float corner=length(margin-.165);
	float clip=(1.-smoothstep(.083,.109+aa,corner))*min(1.,.18/px);
	float pin=(1.-smoothstep(.019,.044+aa,corner))*min(1.,.073/px);
	float fres=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float streak=pow(max(0.,sin(.125*pane.x+pane.y*.047)),26.);
	vec3 sheet=mix(vec3(.12,.34,.53),vec3(.73,.95,1.),.27+.49*bead);
	ALBEDO=mix(sheet,vec3(.042,.079,.105),max(seam,clip))+vec3(.54,.61,.66)*pin;
	ALPHA=clamp(.034+fres*fres*.15+seam*.41+edge*.066+streak*.034+bead*.26+clip*.76,.0,.94);
}
