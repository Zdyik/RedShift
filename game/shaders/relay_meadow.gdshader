// The park's lawn: mown in places, let go in others, worn thin where people cut the corner.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D sparse_grass_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sparse_grass_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D sparse_grass_r : repeat_enable, filter_linear_mipmap;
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
	vec3 cut=mix(vec3(.050,.088,.026),vec3(.092,.140,.042),mid);
	vec3 wild=mix(vec3(.075,.098,.030),vec3(.165,.160,.062),mid);
	vec3 c=mix(cut,wild,smoothstep(.44,.62,big));
	float mow=smoothstep(.40,.60,abs(fract((s*.94+p.z*.34)/7.)-.5)*2.);
	c*=mix(1.,.86+.28*mow,(1.-smoothstep(.40,.52,big))*.8);
	// clover, then bare soil along the paths and across the short cuts
	c=mix(c,vec3(.045,.105,.050),smoothstep(.60,.70,vnoise2(q*.9+31.))*.55);
	float path=min(abs(abs(p.z-430.)-5.4),min(abs(p.z-368.4),abs(p.z-491.6)));
	float bare=smoothstep(1.7,.1,path+1.6*(mid-.5))*.75;
	bare=max(bare,smoothstep(.75,.3,abs((p.z-430.)*.72+42.*sin(s*.011+1.)-14.))*smoothstep(.45,.6,mid)*.6);
	c=mix(c,vec3(.105,.078,.050)*(.7+.6*fine),bare);
	c*=.62+.42*fine+.34*blade;
	// tiny daisies
	vec2 d=fract(q/.42)-.5-(hash22(floor(q/.42))-.5)*.7;
	float daisy=(1.-smoothstep(.028,.045,length(d)*.42))*step(.90,hash12(floor(q/.42)+3.))*step(.5,mid)*near*(1.-bare);
	c=mix(c,vec3(.62,.62,.54),daisy);
	ALBEDO=c*mix(vec3(.74,.96,.93),vec3(1.),bare);
	ROUGHNESS=.92;
	SPECULAR=.15;
	NORMAL=bump_dd(VERTEX,NORMAL,(fine*.6+blade*.4)*near,.012);

	vec2 scan_uv=q*.44;
	float response=clamp(1.-.7*bare,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(sparse_grass_d,scan_uv).g-0.045;
	ALBEDO*=1.+response*clamp(variation*11.,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(sparse_grass_n,scan_uv).rg,response*.77);
	float micro_r=texture(sparse_grass_r,scan_uv).r-0.943;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*1.34*micro_r,NORMAL);
}
