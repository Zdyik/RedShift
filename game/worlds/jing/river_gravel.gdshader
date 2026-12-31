shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
uniform vec2 atlas_offset;
uniform sampler2D stone : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pores : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
varying flat vec3 mineral;
varying vec3 st;
varying float crown;

void vertex(){
	// MODEL_MATRIX includes the patch transform. Each square gets an
	// independent rotation and offset; the absolute atlas seed never moves.
	vec2 seed=hash22(floor((MODEL_MATRIX[3].xz+atlas_offset)*.5));
	vec2 p=mod(UV+seed*2.,2.);
	vec3 pick=hash33(vec3(floor(UV*431.),seed.x*311.));
	vec2 uv=p*.5;
	vec4 h=INSTANCE_CUSTOM;
	vec2 slope=h.yz-h.xx;
	float height=h.x+dot(uv,slope);
	if(uv.x+uv.y>1.){
		slope=h.ww-h.zy;
		height=h.w+dot(uv-1.,slope);
	}
	slope*=.5;
	vec3 centre=MODEL_MATRIX[3].xyz+vec3(p.x,height,p.y);
	float d=distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,centre);
	vec2 address=centre.xz+atlas_offset;
	float strand=.5+.5*sin(dot(address,vec2(.83,4.11))+.73*sin(address.x*3.4));
	float amount=(.44+.33*pick.z+.34*strand)*(1.-smoothstep(3.55,5.6,d));
	amount*=1.-smoothstep(-.22,-.015,height);
	amount*=1.-smoothstep(2.8,3.6,MAIN_CAM_INV_VIEW_MATRIX[3].y);
	vec3 q=VERTEX*amount;
	q.xz=mat2(vec2(1.,seed.y-.5),vec2(.5-seed.y,1.))*q.xz;
	vec2 normal=mat2(vec2(1.,seed.y-.5),vec2(.5-seed.y,1.))*NORMAL.xz;
	NORMAL=normalize(vec3(normal.x-NORMAL.y*slope.x,NORMAL.y,normal.y-NORMAL.y*slope.y));
	crown=max(.0,q.y)*.9;
	VERTEX=vec3(p.x+q.x,height+q.y+dot(slope,q.xz)-.0027,p.y+q.z);
	mineral=mix(vec3(.141,.141,.154),vec3(.38,.204,.126),pick.x);
	mineral=mix(mineral,vec3(.47,.44,.345),smoothstep(.51,.96,pick.y));
	mineral*=.71+.51*pick.z;
	st=q*1.14+pick*7.3;
}
void fragment(){
	vec2 uv=st.xz+st.y*vec2(.36,.61);
	vec3 scan=texture(stone,uv).rgb;
	vec2 micro=texture(pores,uv).xy*2.-1.;
	float seam=abs(sin(dot(st,vec3(61.,-65.,31.))+scan.g*.83));
	float quartz=(1.-smoothstep(.024,.13,seam))*smoothstep(.124,.26,mineral.r);
	float seat=1.-smoothstep(.0,.015,crown);
	ALBEDO=(mineral*(.58+2.13*scan)+vec3(.19,.167,.137)*quartz)*(1.-.26*seat);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(micro.x,0.,-micro.y)*.24);
	AO=1.-.38*seat;
	AO_LIGHT_AFFECT=.44;
	ROUGHNESS=.46+.32*seat;
	SPECULAR=.097;
}
