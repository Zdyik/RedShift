// Sawn aggregate slabs with a bronze guidance strip and edge drainage.
// Recover arc length in station coordinates so the joints follow the wheel.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D concrete_floor_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_r : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	float x=atan(pos.x,3760.-pos.y)*3570.;
	float z=abs(pos.z-430.);
	float across=min(z,abs(z-67.));
	vec2 p=vec2(x,across);
	vec2 px=max(fwidth(p),vec2(.0001));
	vec2 slab=vec2(2.48,1.25);
	vec2 q=p/slab;
	
	float block=hash12(floor(q));
	float w=max(px.x,px.y);
	float close=1.-smoothstep(.012,.078,w);
	float vein=fbm2(p*vec2(.82,3.8),3);
	float stone=mix(.5,vnoise2(p*113.),close);
	float stain=smoothstep(3.6,5.,across)*(.18+.33*vein);
	vec3 sand=mix(vec3(.197,.18,.166),vec3(.325,.285,.243),.55*block+.45*vein);
	vec3 c=sand*(.86+.28*stone)*(1.-stain);
	float kerb=smoothstep(3.73,3.77,across);
	c=mix(c,vec3(.069,.073,.074)*(.65+.59*block),kerb);
	float line=abs(across-3.45);
	float metal=(1.-smoothstep(.014,.019+px.y,abs(line-.055)))*.04/(.04+px.y);
	float slot=(1.-smoothstep(.045,.05+px.y,abs(across-4.42)))*(1.-smoothstep(.025,.03+px.x,abs(fract(x*12.)-.5)/12.))*close;
	Mineral tile=stone_face(p,slab,c,.85);
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	EMISSION=skylight(reflected,2.9)*(.052+.214*fres)*(1.-slot);
	ALBEDO=mix(tile.base,vec3(.52,.297,.099),metal)*(1.-.94*slot);
	ROUGHNESS=mix(tile.polish,.2,metal);
	METALLIC=metal*.74;
	NORMAL=bump_dd(VERTEX,NORMAL,tile.relief-.01*slot,.88);

	vec2 scan_uv=p*.36;
	float response=clamp(1.-metal,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(concrete_floor_d,scan_uv).g-0.244;
	ALBEDO*=1.+response*clamp(variation*3.6,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(concrete_floor_n,scan_uv).rg,response*.51);
	float micro_r=texture(concrete_floor_r,scan_uv).r-0.834;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*1.76*micro_r,NORMAL);
}
