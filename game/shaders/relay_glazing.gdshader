shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
varying vec3 pane;
void vertex(){pane=VERTEX;}
void fragment(){
	vec2 cell=fract(vec2((pane.x+pane.z-10.)/12.,(pane.y+2.)/17.));
	float border=min(min(cell.x,1.-cell.x),min(cell.y,1.-cell.y));
	float seam=1.-smoothstep(.0008,.0017+fwidth(border),border);
	float edge=1.-smoothstep(0.,.017,border);
	float fres=pow(1.-abs(dot(NORMAL,VIEW)),2.);
	float streak=pow(max(0.,sin(.125*(pane.x+pane.z)+pane.y*.047)),26.);
	ALBEDO=mix(vec3(.12,.34,.53),vec3(.73,.95,1.),.27+seam*.71);
	ALPHA=.034+fres*.15+seam*.31+edge*.066+streak*.034;
}
