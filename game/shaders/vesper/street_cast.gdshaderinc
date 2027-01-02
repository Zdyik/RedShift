// Rain on wood, turned steel and old painted iron. The same local normal
// drives highlights from the sky, shop windows and each fixture's strips.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"
uniform sampler2D metal_r : repeat_enable,filter_linear_mipmap;
uniform sampler2D metal_n : hint_normal,repeat_enable,filter_linear_mipmap;

void cast_finish(vec3 p,vec3 n,vec2 st,float seed,float px,float lip,float contact,
		float grip,inout vec3 base,inout float rough,inout float metal,inout vec3 bump) {
	float reach=1.-smoothstep(.006,.042,px);
	vec2 sheet=st*vec2(1.21,-1.36)+seed;
	float plate=texture(metal_r,sheet).r;
	base*=.55+.94*plate;
	rough+=(plate-.5)*.26;
	if(reach>.0){
		vec3 q=p*vec3(1.82,-1.45,1.63)+vec3(seed,.43,.23);
		vec3 w=tri_w(n,4.);
		vec3 photo=texture(enamel,q.xy).rgb*w.z+texture(enamel,q.zy).rgb*w.x+texture(enamel,q.xz).rgb*w.y;
		float scale=texture(scale_rough,sheet).r;
		float pits=1.-smoothstep(.024,.18,photo.g);
		float scoring=smoothstep(.09,.43,texture(scrapes,sheet*vec2(1.,1.93)).r);
		float sand=vnoise3(p*268.+seed);
		float lost=.492*pits+.18*sand+.137*scale+.23*contact+.102*lip;
		float oxide=smoothstep(.615,.911,lost)*(1.-.95*grip)*reach*mix(.31,1.,smoothstep(.08,.42,metal));
		float polished=clamp(.41*grip+(.44+.53*sand)*(scoring+.39*lip)*metal,.0,1.)*reach;
		vec3 rust=vec3(.054,.022,.012)+photo*vec3(.216,.13,.084);
		base=mix(base,vec3(.28,.245,.204)*(.42+.81*plate),polished);
		base=mix(base,rust,oxide);
		base*=.72+.57*sand;
		metal=mix(metal,.83,polished)*(1.-.86*oxide);
		rough=mix(rough,.218+.1*scale,polished)+.19*oxide+.161*(scale-.52);
		vec2 slope=texture(metal_n,sheet).rg*2.-1.;
		slope*=mix(.235,.073,grip);
		slope+=(texture(scale_normal,sheet).rg*2.-1.)*(.076+.38*oxide+.18*pits);
		bump=reach*(w.z*vec3(slope,.0)+w.x*vec3(.0,slope.yx)+w.y*vec3(slope.x,.0,slope.y));
	}
}

// A water bead flattens along the face and stretches down vertical surfaces.
// Fade single droplets once their highlights become smaller than a pixel.
vec3 rain_beads(vec2 uv,vec3 n,float px,float seed,inout vec3 bump,inout float rough) {
	float macro=1.-smoothstep(.00094,.0037,px);
	if(macro<=.0 || n.y<-.42) return vec3(.0);
	vec2 tile=uv*47.+seed;
	vec2 cell=floor(tile);
	vec2 q=fract(tile)-.5-.625*(hash22(cell)-.5);
	float size=hash12(cell+.516);
	q.y*=mix(.72+.24*size,1.,abs(n.y));
	q.x+=q.y*q.y*.37;
	q/=.042+.124*size;
	float r=length(q);
	float water=(1.-smoothstep(.74,1.07,r))*smoothstep(.36,.79,hash12(cell+7.16))*macro;
	vec2 d=q*water*1.36;
	vec3 w=tri_w(n,5.);
	bump+=w.z*vec3(d,.0)+w.x*vec3(.0,d.yx)+w.y*vec3(d.x,.0,d.y);
	rough=mix(rough,.114,water);
	float spark=exp2(-22.*dot(q-vec2(.28,.45),q-vec2(.28,.45)));
	float rim=exp2(-29.*abs(r-.789))*max(.0,-q.y);
	return vec3(.31,.38,.416)*water*(spark+.415*rim);
}

vec3 wet_sheen(vec3 normal,vec3 eye,vec3 base,float metal,float rough) {
	vec3 ray=reflect(-eye,normal);
	float sky=smoothstep(-.74,.92,normal.y+.33*normal.x-.315*normal.z);
	float fres=pow(1.-clamp(dot(eye,normal),.0,1.),3.);
	float shop=exp2(-17.*abs(ray.y-.175))*smoothstep(-.88,.57,ray.x+ray.z);
	vec3 light=(base*vec3(.19,.225,.252)+vec3(.014,.018,.023)*metal)*(.43+.62*sky);
	light+=vec3(.056,.081,.09)*fres*(.26+metal);
	light+=vec3(.42,.292,.144)*shop*clamp(.59-rough,.0,1.)*(.3+metal);
	return light;
}
