// Festival graphics printed on two sides of a fabric street banner.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_draft.gdshaderinc"
uniform sampler2D artwork : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D rough_linen_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_linen_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough_linen_r : repeat_enable, filter_linear_mipmap;
varying flat float page;
varying vec2 cloth;
void vertex(){
	page=INSTANCE_CUSTOM.r;
	cloth=UV;
	float x=VERTEX.z-.699;
	float y=VERTEX.y-3.75;
	// One pressure sample per sheet. The two bars at y = 2.78 and
	// y = 4.72 pin the cloth even on the reverse-facing side of the road.
	vec2 centre=(MODEL_MATRIX*vec4(0.,3.75,.699,1.)).xz;
	vec3 flow=air_wind(centre,TIME-.21,2.);
	vec2 draft=deck_plane(MODEL_MATRIX,vec3(flow.x,0.,flow.y));
	float phase=dot(centre,vec2(.57,.39))+page;
	float a=x*11.8+phase+2.35*y-3.42*TIME+flow.z;
	float b=x*5.3-phase-6.1*y-5.69*TIME;
	float swell=.008+.023*flow.z;
	float flutter=.004+.012*abs(draft.y);
	float v=clamp((y+.97)/1.94,0.,1.)*PI;
	float arc=sin(v);
	float bend=.024+.114*draft.x+swell*sin(a)+flutter*sin(b);
	VERTEX.x+=bend*arc;
	float dy=(2.35*swell*cos(a)-6.1*flutter*cos(b))*arc+bend*(PI/1.94)*cos(v);
	float dz=(11.8*swell*cos(a)+5.3*flutter*cos(b))*arc;
	NORMAL=normalize(vec3(1.,-dy,-dz));
}
void fragment(){
	vec2 uv=vec2(.5+cloth.x/.862,.5-cloth.y/1.94);
	if(!FRONT_FACING){uv.x=1.-uv.x;NORMAL=-NORMAL;}
	vec2 dp=max(fwidth(cloth),vec2(.0001));
	float px=max(dp.x,dp.y);
	float lod=clamp(log2(max(1.,px*554.)),0.,6.);
	vec2 guard=vec2(.003,.001)*exp2(ceil(lod));
	vec2 art_uv=(vec2(page,0.)+clamp(uv,guard,1.-guard))/vec2(3.,1.);
	vec3 ink=textureLod(artwork,art_uv,lod).rgb;
	vec2 chart=cloth*vec2(1.12,-1.12);
	float fade=1.-smoothstep(.004,.042,px);
	vec2 lip=vec2(.431,.97)-abs(cloth);
	float hem=1.-smoothstep(.013,.028+px,min(lip.x,lip.y));
	float stitch=(1.-smoothstep(.0007,.002+px,abs(min(lip.x,lip.y)-.017)))*fade;
	float linen=texture(rough_linen_d,chart).g-.41;
	ALBEDO=ink*(.93+linen*1.29)*(1.-.51*hem)+stitch*vec3(.168,.104,.047);
	NORMAL=relief_normal(VERTEX,NORMAL,chart,texture(rough_linen_n,chart).rg,fade*.71);
	BACKLIGHT=ink*.25;
	EMISSION=ink*.092;
	ROUGHNESS=.76+(texture(rough_linen_r,chart).r-.718)*.44;
	SPECULAR=.24;
}
