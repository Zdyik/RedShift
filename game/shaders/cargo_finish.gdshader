shader_type spatial;
#include "res://shaders/common.gdshaderinc"

// Brushed alloys, painted cases and paper all use the same per-vertex
// material data. The softbox reflection is only present in the turntable.
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform bool studio = false;
varying vec3 paint;
varying vec3 finish;
varying vec3 pos;
varying flat float face;                 // relay_forge.gd marks flat rectangles

void vertex(){
	paint=COLOR.rgb;
	finish=CUSTOM0.xyz;
	pos=VERTEX;
	face=COLOR.a;
}
void fragment(){
	vec3 base=pow(max(paint,vec3(0.)),vec3(2.2));
	float metal=finish.y;
	float fine=1.-smoothstep(.001,.006,length(fwidth(pos)));
	vec2 remain=UV2-abs(UV);
	float radius=clamp(min(UV2.x,UV2.y)*.19,.00022,.0026);
	float chamfer=clamp(1.-min(remain.x,remain.y)/radius,0.,1.);
	float grain=vnoise2(UV*vec2(102.,1890.))-.5;
	float mark=vnoise2((UV+pos.xy)*vec2(32.,120.))-.5;
	float patina=grain*.08+mark*.02;
	float worn=chamfer*(.51+.4*mark);
	vec3 coating=mix(base,vec3(.49,.515,.55),worn*.45*metal);
	ALBEDO=coating*(1.+patina*fine);
	ROUGHNESS=clamp(finish.x+.04+(grain*.12+mark*.03)*fine-worn*.17,.12,.91);
	METALLIC=metal;
	SPECULAR=.43;
	EMISSION=base*finish.z*6.;

	vec2 cx=dFdx(UV);
	vec2 cy=dFdy(UV);
	float px=max(length(cx),length(cy));
	vec3 along;
	vec3 up;
	relief_frame(VERTEX,NORMAL,cx,cy,along,up);
	Relief r=relief_flat();
	bool flat_=face>.06;
	if(relief_detail>.5 && finish.z<.01){
		float hard=smoothstep(.10,.30,metal)*(1.-smoothstep(.66,.76,finish.x));
		float narrow=min(UV2.x,UV2.y)*2.;
		if(flat_ && hard>0. && narrow>.045 && px<narrow*.10){
			vec2 run=vec2(dot(VIEW,along),dot(VIEW,up))/max(dot(VIEW,NORMAL),.18);
			// These are small things: always a module of their own, never the narrow-face rule.
			Module m=relief_split(UV,UV2,face,1.35);
			float h=fract(face*31.7);
			int layer=narrow<.07?PLATE:relief_choice(h,1.);
			relief_add(r,relief_show(m,layer,cx,cy,run,px,relief_dither(FRAGCOORD.xy,TIME)),hard*(1.-smoothstep(.05,.10,px/narrow)));
		}
		if(px<.004){
			int stuff=relief_stuff(base,finish.x,metal,fract(face*5.7));
			relief_add(r,relief_grain(stuff,UV+face*vec2(3.7,9.1),false,.28,cx,cy),relief_stuff_gain(stuff)*.8*(1.-smoothstep(.0015,.004,px)));
		}
	}
	if(flat_) r.slope+=relief_round(UV,UV2,radius*1.6,px);
	NORMAL=relief_tilt(NORMAL,along,up,r.slope);
	ALBEDO*=mix(1.,r.ao,.6);
	AO=r.ao;
	AO_LIGHT_AFFECT=.5;
	float rgh=clamp(ROUGHNESS+r.rough,.07,1.);

	ROUGHNESS=relief_rough(filtered_roughness(rgh,NORMAL),r);
	if(studio){
		vec3 r=reflect(-VIEW,NORMAL);
		float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float soft=1.-smoothstep(.07,.29,abs(r.y-.52+r.x*.32));
		float strip=1.-smoothstep(.009,.14,abs(r.x+.55+r.y*.19));
		float low=1.-smoothstep(.03,.23,abs(r.y+.53));
		vec3 card=vec3(.88,.94,1.)*(.04+.93*soft+.72*strip)+vec3(.27,.32,.45)*low;
		ALBEDO*=vec3(.84,.85,.86);
		EMISSION+=card*(metal*coating+.035+fres*.29)*(1.-ROUGHNESS*.8);
		EMISSION+=vec3(.35,.63,.93)*fres*.13;
	}
}
