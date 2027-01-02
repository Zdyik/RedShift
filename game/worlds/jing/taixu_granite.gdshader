shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/rock_weather.gdshaderinc"

uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cleavage : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
varying vec3 at;
varying vec3 local_n;
varying vec3 slab_uv;
varying vec3 detail_uv;
varying float wear;
void vertex(){
	at=VERTEX;
	local_n=NORMAL;
	float fold=vnoise3(at*.115);
	float dip=-at.y+.21*at.x-.28*at.z;
	float fracture=vnoise3(vec3(at.x*.134,at.z*.11,dip*.219)+5.4);
	slab_uv=vec3(at.x+.78*fold,dip+.77*fracture,at.z+.48*fold)*vec3(.063,.109,.071);
	detail_uv=vec3(at.x,-at.y+.17*dip,at.z)*.181+.113*fracture;
	wear=.55*fold+.45*fracture;
}
void fragment(){
	vec3 n=normalize(local_n);
	vec3 w=tri_w(n,4.0);
	vec3 veins=stone_color(marble,slab_uv,w);
	vec3 grit=stone_color(cliff,detail_uv,w);
	vec2 arm=texture(weather,slab_uv.zy).rg*w.x+
		texture(weather,slab_uv.xz).rg*w.y+texture(weather,slab_uv.xy).rg*w.z;
	float h=texture(strata,slab_uv.zy).r*w.x+texture(strata,slab_uv.xz).r*w.y+texture(strata,slab_uv.xy).r*w.z;
	float direct=UV.x;
	float wet=UV.y;
	float pore=dot(grit,vec3(.27,.57,.16));
	float layer=dot(veins,vec3(.27,.57,.16));
	float stain=vnoise2(at.xz*vec2(.79,.94)+vec2(.04,-.032)*at.y+.12*grit.xy);
	float split=1.-smoothstep(.29,.62,h+.18*arm.r);
	float wash=.62*wet+.38*stain;
	float runoff=smoothstep(.51,.86,wash+.29*split);
	float band=smoothstep(.31,.82,.54*wear+.39*arm.r+.36*pore-.26*runoff-.14*split);
	// Warm exposed feldspar, cooler recessed beds and narrow iron seeps.
	vec3 tint=mix(vec3(.51,.565,.602),vec3(1.19,1.11,.97),band);
	float iron=smoothstep(.54,.83,.43*wet+.57*stain+.36*max(0.,veins.r-veins.b));
	tint=mix(tint,vec3(1.54,.763,.326),iron*.91);
	vec3 col=(.052+.504*layer+.253*pore)*tint*(.68+1.56*pore)*(.69+1.08*layer);
	col*=mix(.67,1.09,wear)*(1.-.39*split)*(1.-.27*runoff);
	float ledge=smoothstep(-.29,.64,n.y);
	float growth=.48*wash+.26*wear+.51*ledge+.14*pore+.22*smoothstep(-21.,-6.,at.y);
	float moss=smoothstep(.735,1.11,growth);
	vec3 cover=vec3(.071,.102,.025)*(.41+2.36*grit)*(.46+1.17*stain);
	col=mix(col,cover,moss*.93);
	vec3 micro=stone_grain(cleavage,slab_uv,w);
	float close=1.-smoothstep(48.,128.,length(VERTEX));
	if(close>0.){
		vec3 fine=vec3(at.x,-at.y,at.z)*.81;
		vec3 grit2=stone_color(vein,fine,w);
		col*=mix(vec3(1.),.72+2.24*grit2,close);
		micro+=close*(stone_grain(relief,detail_uv,w)+.52*stone_grain(burr,fine,w));
	}
	vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(face,NORMAL)<0.)face=-face;
	vec3 direction=normalize(mix(NORMAL,face,.17+.18*band));
	vec3 bump=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(micro-n*dot(n,micro))/length(MODEL_MATRIX[1].xyz);
	NORMAL=bump_dd(VERTEX,normalize(direction+.86*bump),h*.145+pore*.053,.69);
	// Baked visibility is integrated around the actual rock. Preserve
	// contrast inside fissures even beyond directional shadow coverage.
	ALBEDO=col*(.59+.41*direct)*(1.+.35*smoothstep(.1,.82,-n.y));
	AO=clamp((.13+.87*direct)*(.32+.68*arm.r),.125,1.);
	AO_LIGHT_AFFECT=.38;
	ROUGHNESS=clamp(.37+.51*arm.g-.23*runoff+.2*moss,.42,.99);
	SPECULAR=.261;
}
