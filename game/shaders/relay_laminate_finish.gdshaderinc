#include "res://shaders/relay_reflect.gdshaderinc"
#ifdef FRACTURED_SKIN
uniform sampler2D street_scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 strike_a=vec3(10.);
uniform vec3 strike_b=vec3(10.);
float chips(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
#endif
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
	vec2 uv=local_p.xy;
#ifndef FRACTURED_SKIN
	if(abs(face.x)>.5)uv=local_p.zy;
#endif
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
#ifdef FRACTURED_SKIN
	vec2 v0=local_p.xy-strike_a.xy;
	vec2 v1=local_p.xy-strike_b.xy;
	vec3 hit=dot(v0,v0)<dot(v1,v1)?strike_a:strike_b;
	vec2 plane=local_p.xy-hit.xy;
	float radial=length(plane);
	float entry=step(0.,face.z*hit.z);
	float wear=mix(.085,.052,entry);
	float mask=1.-smoothstep(wear,wear+.04,radial);
	// Only the cut glass samples the background. The surrounding undamaged
	// glazing keeps the same coating, safety print and reflection capture.
	if(mask>0.){
		vec3 normal=normalize(NORMAL);
		vec3 through=refract(-VIEW,normal,1./1.522);
		float cosi=clamp(dot(normal,VIEW),.0,1.);
		float displaced=.0305-sign(face.z)*local_p.z;
		float path=clamp(.061-displaced,.013,.061)/max(.34,abs(dot(normal,through)));
		vec3 deviation=(through+VIEW)*path;
		vec2 delta=(deviation.xy+deviation.z*VIEW.xy/max(.2,VIEW.z))*PROJECTION_MATRIX[1][1]*.5/max(.15,-VERTEX.z);
		delta.x*=VIEWPORT_SIZE.y/VIEWPORT_SIZE.x;
		vec2 uv_bent=clamp(SCREEN_UV+delta*vec2(1.,-1.),vec2(.001),vec2(.999));
		float grain=chips(floor(plane*1477.));
		float plane_tag=chips(floor(face.xy*85.));
		float ridge=clamp(length(face.xy)*1.48,.0,1.);
		float dust=(1.-smoothstep(wear*.37,wear,radial))*(.18+.82*grain);
		float core=entry*smoothstep(.018,.034,displaced);
		float shade=1.-.87*core;
		float fres=.043+.957*pow(1.-cosi,5.);
		vec3 transmitted=textureLod(street_scene,uv_bent,1.65*dust+.32*ridge).rgb;
		vec3 light=skylight(reflected,.17+dust*.89);
		float spark=smoothstep(.5,.95,plane_tag)*ridge;
		vec3 ice=vec3(.64,.87,.92);
		vec3 glint=light*(.6+1.75*fres+spark)+ice*(.072+.42*spark)*dust;
		vec3 clear=transmitted*mix(vec3(.94,.99,1.),vec3(.43,.61,.64),ridge);
		float fold=clamp(.065+.6*fres+.36*ridge+.49*dust,.06,.96);
		float shell=mask*clamp(.06+ridge*1.31+abs(displaced)*53.+dust,.0,1.);
		EMISSION=mix(EMISSION,shade*mix(clear,glint,fold),shell);
		ALBEDO+=ice*dust*.14*shade;
		ROUGHNESS=mix(ROUGHNESS,.089+dust*.23,shell);
		SPECULAR=mix(SPECULAR,.154,shell);
		ALPHA=mix(ALPHA,.92+.08*smoothstep(.43,.74,fold),shell);
	}
#endif
}
