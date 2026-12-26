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
	// The sliding sash is built about its centre. Align its safety marks
	// with adjacent sheets, even while the sash is moving.
	bool sash=abs(UV2.x-1.095)<.004 && abs(UV2.y-1.39)<.004;
	if(sash) uv+=vec2(1.32,1.71);
	vec2 footprint=max(fwidth(UV),vec2(.0004));
	float px=max(footprint.x,footprint.y);
	float near=1.-smoothstep(.012,.078,px);
	vec2 rim=UV2-abs(UV);
	float d=min(rim.x,rim.y);
	float seat=sash?.095:.048;
	float edge=(1.-smoothstep(seat,seat+.015+px*.4,d))*min(1.,.056/px);
	float reveal=(1.-smoothstep(.002,.006+px*.46,abs(d-seat-.019)))*min(1.,.011/px);
	// Minute bowing rolls the reflected skyline at the spacer. Traces
	// of wash water collect above the lower seal, away from the sightline.
	vec2 shape=UV/max(UV2,vec2(.01));
	float toe=1.-smoothstep(.024,.36,UV.y+UV2.y);
	float film=.5+.28*sin(uv.x*28.+uv.y*.93)+.22*sin(uv.x*59.-uv.y*2.1);
	float residue=near*film*(toe+.34*(1.-smoothstep(.06,.18,d)));
	float bow=.003+.021*(1.-smoothstep(.015,.185,d));
	reflected.xy+=shape*bow*near;
	float blur=clamp(.40+log2(1.+length(VERTEX)*.1)+1.32*residue,.4,3.8);
	vec3 r=skylight(normalize(reflected),blur);
	float stripe=1.-smoothstep(.004,.008+footprint.y*.55,abs(abs(uv.y-1.12)-.026));
	float dash=1.-smoothstep(.317,.395+min(.21,footprint.x*3.),abs(fract(uv.x*7.-.14)-.5));
	float etch=.31*stripe*mix(.72,dash,near)*.026/(.026+footprint.y);
	// Ceramic dot frit fades out below the top rail. Resolve only those
	// dots whose diameter spans multiple pixels.
	float cap=smoothstep(2.58,3.02,uv.y);
	float dots=length(fract(uv*34.)-.5);
	float frit=cap*mix(.24,1.-smoothstep(.195,.34,dots),1.-smoothstep(.004,.014,px));
	float reflected_energy=dot(r,vec3(.27,.55,.18));
	ALBEDO=vec3(.003,.012,.021)+vec3(.021,.027,.026)*residue;
	METALLIC=.07;
	SPECULAR=.118;
	ROUGHNESS=.082+.16*residue+.155*edge;
	EMISSION=r*vec3(.267,.375,.457)*(.57+.56*fall)*(1.-.68*edge)+vec3(.002,.006,.011)
			+etch*vec3(.56,.64,.67)+vec3(.068,.102,.121)*(reveal+.27*residue);
	ALPHA=clamp(.55+.16*cap+.247*frit+fall*.38+.37*edge+.087*reflected_energy+.31*etch+.054*residue,.22,.93);
}
