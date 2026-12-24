shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never;
#include "res://shaders/relay_reflect.gdshaderinc"
varying vec3 local_p;
varying vec3 face;
void vertex(){
	local_p=VERTEX;
	face=NORMAL;
}
void fragment(){
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fall=arch_fresnel(dot(NORMAL,VIEW));
	// A low-iron pane, dark edge frit and a narrow safety etch. The room
	// is geometrically present and remains visible through the sheet.
	vec2 uv=abs(face.x)>.5?local_p.zy:local_p.xy;
	float blur=clamp(.45+log2(1.+length(VERTEX)*.1),.4,3.8);
	vec3 r=skylight(reflected,blur);
	float px=max(.0004,fwidth(uv.y));
	float stripe=1.-smoothstep(.004,.008+px,abs(abs(uv.y-1.12)-.026));
	float etch=.29*stripe*step(.27,fract(uv.x*7.))*.026/(.026+px);
	float edge=1.-smoothstep(.003,.014+px,min(UV2.x-abs(UV.x),UV2.y-abs(UV.y)));
	// Slight absorption in the edge laminate and a half-tone ceramic frit
	// just above the upper transom. The movable leaf uses local centre UVs.
	float cap=smoothstep(2.58,3.02,uv.y);
	float frit=cap*step(.72,fract(uv.y*38.))*(1.-smoothstep(.003,.028,px));
	float reflected_energy=dot(r,vec3(.27,.55,.18));
	ALBEDO=vec3(.003,.012,.021);
	METALLIC=.07;
	SPECULAR=.118;
	ROUGHNESS=.082;
	EMISSION=r*vec3(.267,.375,.457)*(.57+.56*fall)+vec3(.002,.006,.011)+etch*vec3(.56,.64,.67);
	ALPHA=clamp(.56+.168*cap+.247*frit+fall*.38+.37*edge+.087*reflected_energy+.31*etch,.22,.93);
}
