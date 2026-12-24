// The two slabs use local metres, so the inlays stay registered to their
// destinations even when the station is recentered during flight.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D concrete_floor_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_r : repeat_enable, filter_linear_mipmap;
uniform bool upper=false;
varying vec3 local;
void vertex(){local=VERTEX;}
float stripe(float d,float w,float aa){
	return (1.-smoothstep(w,w+aa,abs(d)))*min(1.,2.*w/aa);
}
void fragment(){
	vec2 p=local.xz+vec2(0.,upper?203.5:163.5);
	vec2 step_=max(fwidth(p),vec2(.0002));
	float px=max(step_.x,step_.y);
	float near_=1.-smoothstep(.017,.14,px);
	vec2 unit=upper?vec2(2.44,1.24):vec2(1.8,2.7);
	vec2 grid=p/unit;
	vec2 lip=(.5-abs(fract(grid)-.5))*unit;
	float seam=stripe(min(lip.x,lip.y),.006,px);
	float seed=hash12(floor(grid));
	float patches=fbm2(p*.83,3);
	float fine=mix(.5,vnoise2(p*71.),near_);
	float scuff=vnoise2(p*vec2(4.,32.));
	vec3 stone=upper?vec3(.031,.037,.046):vec3(.067,.073,.085);
	vec3 c=stone*(.71+.23*seed+.21*patches+.17*fine);
	float r=(upper?.35:.32)+.17*(patches-.5)+.06*near_*(scuff-.5);
	float m=upper?.4:.30;
	float h=-.005*seam+.00074*fine;
	Mineral slab=stone_face(p,unit,c*1.33,.52);
	c=slab.base;
	h=slab.relief;
	r=slab.polish;
	float polish=1.;
	float brass=0.;
	float ink=0.;
	float marker=0.;
	if(upper){
		float d=abs(p.y-201.65);
		ink=stripe(d-2.56,.275,step_.y);
		brass=stripe(abs(d-2.56)-.22,.02,step_.y);
		marker=stripe(d-2.56,.065,step_.y)*stripe(fract(p.x/2.)-.5,.26,step_.x*.5);
	}else{
		vec2 t=p-vec2(0.,158.);
		float a=atan(t.y,t.x);
		float radius=length(t);
		float orbit=radius-11.7;
		ink=stripe(orbit,.55,px)+stripe(orbit-1.1,.085,px);
		brass=stripe(abs(orbit)-.48,.037,px)+stripe(orbit-1.1,.025,px);
		brass+=stripe(orbit,.305,px)*stripe((fract(a*30.55775+.5)-.5)*.38,.013,px);
		marker=stripe(orbit,.143,px)*stripe((fract(a*3.819718+.5)-.5)*3.,.069,px);
		// Double rows between the customs gates and the orrery.
		float lane=abs(abs(p.x)-3.5);
		float link=smoothstep(170.,170.2,p.y)*(1.-smoothstep(189.,189.2,p.y));
		ink+=stripe(lane,.24,step_.x)*link;
		brass+=stripe(lane-.21,.017,step_.x)*link;
		marker+=stripe(lane,.046,step_.x)*link*stripe(fract(p.y*.54)-.5,.36,step_.y*.54);
		if(p.x< -28. && abs(p.y-162.)<25.8){
			// Quarter-sawn boards, dark inlaid runner and brass end grain.
			float row=floor(p.y/.328);
			vec2 plank=vec2(p.x/2.93+hash11(row),p.y/.328);
			float cut=hash12(floor(plank));
			float band=abs(p.y-162.);
			float wood=vnoise2(vec2(p.x*.52,p.y*36.)+patches*2.);
			float fibre=sin(p.y*414.+17.*wood+3.*patches)*near_;
			vec2 joint=(.5-abs(fract(plank)-.5))*vec2(2.93,.328);
			seam=stripe(min(joint.x,joint.y),.004,px);
			c=mix(vec3(.033,.014,.009),vec3(.118,.058,.036),.42*cut+.58*mix(.46,wood,near_))*(.98+.11*fibre);
			float carpet=1.-smoothstep(3.61,3.66,band);
			vec2 warp=p*vec2(4.,3.6);
			float thread=abs(abs(fract(warp.x)-.5)-abs(fract(warp.y)-.5));
			float diamond=(1.-smoothstep(.02,.084,thread))*near_;
			c=mix(c,vec3(.044,.018,.015)*(.73+.53*fine+.34*diamond),carpet);
			c+=vec3(.163,.079,.034)*stripe(abs(band-3.31)-.113,.017,step_.y);
			seam*=1.-carpet;
			ink=stripe(band-3.9,.19,step_.y);
			brass=stripe(abs(band-3.9)-.125,.014,step_.y);
			marker=0.;
			h=.001*wood+.00013*fibre-.004*seam;
			m=.045;
			polish=0.;
			r=mix(.34+.13*wood,.86,carpet);
		}
	}
	c=mix(c,vec3(.019,.026,.034),clamp(ink,0.,1.));
	c*=1.-.67*seam;
	c=mix(c,vec3(.54,.321,.123),clamp(brass,0.,1.));
	ALBEDO=c;
	ROUGHNESS=mix(r,.285,clamp(brass,0.,1.));
	METALLIC=mix(m,.81,clamp(brass,0.,1.));
	EMISSION=marker*(upper?vec3(.2,.53,.69):vec3(.93,.58,.25))*.87;
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	EMISSION+=polish*skylight(reflected,3.37)*(.038+.157*fres);
	NORMAL=bump_dd(VERTEX,NORMAL,h+.0013*brass,1.);

	vec2 scan_uv=p*.245;
	float response=clamp((1.-brass)*(.48+.46*polish),0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(concrete_floor_d,scan_uv).g-0.244;
	ALBEDO*=1.+response*clamp(variation*3.4,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(concrete_floor_n,scan_uv).rg,response*.31);
	float micro_r=texture(concrete_floor_r,scan_uv).r-0.834;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*1.51*micro_r,NORMAL);
}
