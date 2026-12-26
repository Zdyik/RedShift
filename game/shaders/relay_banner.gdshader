// Festival graphics printed on two sides of a fabric street banner.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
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
	float arc=sin((y+.97)*1.6193776);
	float bend=sin(x*12.+page+2.35*y)*.025+.038;
	VERTEX.x+=bend*arc;
	NORMAL=normalize(vec3(1.,-2.35*.025*cos(x*12.+page+2.35*y)*arc-bend*1.6193776*cos((y+.97)*1.6193776),-.3*cos(x*12.+page+2.35*y)*arc));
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
