// The park's lawn: mown in places, let go in others, worn thin where people cut the corner.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D sparse_grass_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sparse_grass_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D sparse_grass_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D root_map : hint_default_black, repeat_disable, filter_linear_mipmap;
uniform float axis_y = 3760.;
uniform float floor_r = 3570.;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	float s=atan(p.x,axis_y-p.y)*floor_r;
	vec2 q=vec2(s,p.z);
	float px=max(length(fwidth(q)),.002);
	float near=1.-smoothstep(.03,.25,px);
	float big=fbm2(q*.045,4);
	float mid=fbm2(q*.31+9.,3);
	float fine=mix(.5,vnoise2(q*vec2(23.,17.)),near);
	float blade=mix(.5,vnoise2(q*vec2(71.,43.)),1.-smoothstep(.006,.024,px));
	float roots=texture(root_map,(q-vec2(-512.,366.))/vec2(1024.,128.)).r;
	// Use the creek's actual centreline and half width. Moisture blooms
	// into the low spots on the bank, even in the distance.
	float shore=abs(q.y-462.-14.*sin(s*.017)-5.*sin(s*.043))
		-(2.4+.9*sin(s*.031+1.)+.5*sin(s*.083));
	float damp=1.-smoothstep(.25,2.75,shore+1.8*(mid-.5));
	vec3 cut=mix(vec3(.013,.046,.021),vec3(.064,.126,.038),mid);
	vec3 wild=mix(vec3(.043,.067,.022),vec3(.128,.139,.051),mid);
	vec3 c=mix(cut,wild,smoothstep(.33,.74,big)*(1.-damp));
	c=mix(c,vec3(.012,.043,.026),damp*.81);
	float growth=smoothstep(.21,.82,vnoise2(q*.68)+.16*sin(dot(q,vec2(.64,-.41))));
	c*=mix(vec3(.78,.91,1.05),vec3(1.16,1.06,.84),growth);
	float mow=sin((s*.94+p.z*.34)*.92);
	c*=1.+mow*.059*(1.-smoothstep(.40,.52,big));
	// clover, then bare soil along the paths and across the short cuts
	c=mix(c,vec3(.045,.105,.050),smoothstep(.60,.70,vnoise2(q*.9+31.))*.55);
	float path=min(abs(abs(p.z-430.)-5.4),min(abs(p.z-368.4),abs(p.z-491.6)));
	float bare=(1.-smoothstep(.1,1.7,path+1.6*(mid-.5)))*.75;
	bare=max(bare,(1.-smoothstep(.3,.75,abs((p.z-430.)*.72+42.*sin(s*.011+1.)-14.)))*smoothstep(.45,.6,mid)*.6);
	bare=max(bare,smoothstep(.39,.92,roots+.33*(fine-.5)));
	c=mix(c,vec3(.105,.078,.050)*(.7+.6*fine),bare);
	c*=.62+.42*fine+.34*blade;
	// Tight clover patches with a dark base and three rounded leaflets.
	vec2 cl=q*7.1;
	vec2 d=fract(cl)-.5-(hash22(floor(cl))-.5)*.39;
	float lobe=.146+.057*cos(3.*atan(d.y,d.x)+hash12(floor(cl))*6.28);
	float clover=(1.-smoothstep(lobe,lobe+.045,length(d)))*smoothstep(.52,.64,mid)*near*(1.-bare);
	c=mix(c,vec3(.072,.164,.042)*(.44+length(d)*4.),clover);
	float contact=1.-.61*roots-.27*(1.-smoothstep(.22,.94,shore));
	ALBEDO=c*mix(vec3(.58,.87,.87),vec3(1.),bare)*contact;
	AO=contact;
	AO_LIGHT_AFFECT=.33;
	ROUGHNESS=.92-.19*damp;
	SPECULAR=.15;
	NORMAL=bump_dd(VERTEX,NORMAL,(fine*.6+blade*.4)*near,.012);

	vec2 scan_uv=q*.44;
	float response=clamp(1.-.7*bare,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	vec2 slant=mat2(vec2(.46,.29),vec2(-.29,.46))*scan_uv;
	float variation=mix(texture(sparse_grass_d,scan_uv).g,texture(sparse_grass_d,slant).g,.34)-.045;
	ALBEDO*=1.+response*clamp(variation*19.,-.67,.72);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(sparse_grass_n,scan_uv).rg,response*.77);
	float micro_r=texture(sparse_grass_r,scan_uv).r-0.943;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*1.34*micro_r,NORMAL);
}
