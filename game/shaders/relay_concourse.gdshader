// The two slabs use local metres, so the inlays stay registered to their
// destinations even when the station is recentered during flight.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/relay_mill.gdshaderinc"
#include "res://shaders/relay_quarry.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D concrete_floor_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D resilient_floor : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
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
	Mineral slab=stone_face(p,unit,c*1.33,.52);
	c=slab.base;
	float h=slab.relief;
	float r=slab.polish+.068*near_*(scuff-.5);
	vec4 rock=quarry_cut(3.+floor(3.*seed),p*.411+hash22(floor(grid)),px*.411);
	c*=1.+.67*rock.rgb;
	h+=.00046*rock.a;
	r-=.138*rock.a;
	float m=0.;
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
		// Repeated turning around the orrery polishes the stone. Leave
		// chalky edges and dirty grout outside the lanes and under benches.
		float route=(1.-smoothstep(.7,2.25,abs(radius-10.4)+.38*(patches-.5)));
		float flow=1.-smoothstep(1.22,3.6,abs(p.x)+.75*(patches-.5));
		float footfall=max(route,flow*smoothstep(165.,176.,p.y));
		vec2 under=abs(t)-vec2(5.656854);
		vec2 seat=abs(vec2(under.x-under.y,under.x+under.y)*.707107);
		float plinth=length(max(abs(t)-4.,vec2(0.)));
		float contact=min(plinth,length(max(seat-vec2(2.,.5),vec2(0.))));
		float dark=.45+.36*smoothstep(.0,.36,contact)+.19*smoothstep(.01,1.41,contact);
		float rim=1.-smoothstep(.002,.039+px,min(lip.x,lip.y));
		float dirt=rim*near_*(.12+.3*patches)*(1.-footfall*.61);
		c*=dark*(1.-dirt)*mix(vec3(.89,.92,.963),vec3(1.035,.992,.942),seed);
		r=clamp(r+.076+.155*dirt-.163*footfall,.316,.83);
		polish*=.54+.46*footfall;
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
			// Take a different cut at the actual staggered ends. The finish
			// follows long grain, with no repeated sine bands across boards.
			vec3 wood=mill_cut(p/vec2(2.51,1.04),hash22(floor(plank)));
			vec2 joint=(.5-abs(fract(plank)-.5))*vec2(2.93,.328);
			seam=max(stripe(joint.x,.004,step_.x),stripe(joint.y,.004,step_.y));
			float roll=1.-smoothstep(.003,.014+px,min(joint.x,joint.y));
			c=mix(vec3(.047,.022,.012),vec3(.103,.049,.028),.16+.68*cut);
			c*=1.-.13*roll+.12*(patches-.5);
			float wood_r=.47+.076*(cut-.5);
			float fibre=mill_finish(wood,.84*near_,c,wood_r);
			float carpet=1.-smoothstep(3.61,3.66,band);
			float bar_edge=1.-smoothstep(.214,.232,abs(band-3.18));
			float braid=abs(abs(fract(p.x*2.51)-.5)*.31-abs(band-3.18));
			float tuft=sin(p.y*141.+p.x*24.)*(1.-smoothstep(.003,.022,px));
			float felt=.86+.22*patches+.26*(scuff-.5)*near_+.063*tuft;
			vec3 wool=mix(vec3(.046,.016,.013),vec3(.024,.012,.009),bar_edge*.74);
			wool+=vec3(.073,.042,.022)*stripe(braid,.013,px)*bar_edge;
			c=mix(c,wool*felt,carpet);
			c+=vec3(.163,.079,.034)*stripe(abs(band-3.31)-.113,.017,step_.y);
			seam*=1.-carpet;
			ink=stripe(band-3.9,.19,step_.y);
			brass=stripe(abs(band-3.9)-.125,.014,step_.y);
			marker=0.;
			h=mix(.00037*fibre-.003*roll,.00047*felt,carpet)-.003*seam;
			polish=0.;
			r=mix(wood_r,.86,carpet);
			// The seven bolted bar stools and the kick rail are permanent.
			float foot=length(vec2(p.x+54.3,p.y-151.-3.4*clamp(round((p.y-151.)/3.4),0.,6.)));
			float bar=length(max(abs(p-vec2(-56.,162.))-vec2(.7,15.),vec2(0.)));
			c*=.25+.46*smoothstep(.28,.41,foot)+.29*smoothstep(.31,.79,foot);
			c*=.36+.64*smoothstep(.0,.53,bar);
		}
	}
	// The dark rubber safety strips are cut from mineral-filled stock.
	// Use each slab's local crop so seams stay under the brass dividers.
	vec2 paving_cut=hash22(floor(grid)+.52);
	vec2 rubber_uv=.59*fract(grid)+.38*paving_cut+.015;
	vec3 chips=textureGrad(resilient_floor,rubber_uv,dFdx(grid)*.59,dFdy(grid)*.59).rgb;
	float grip=clamp(ink,0.,1.);
	float speck=clamp(dot(chips,vec3(.24,.69,.07))/.058-1.,-.55,1.8)*near_;
	c=mix(c,vec3(.019,.026,.034)*(1.+.78*speck),grip);
	r=mix(r,.665-.104*speck,grip);
	h+=grip*speck*.00031;
	c*=1.-.41*seam;
	AO=1.-.57*seam*(1.-clamp(brass,0.,1.));
	AO_LIGHT_AFFECT=.56;
	c=mix(c,vec3(.54,.321,.123),clamp(brass,0.,1.));
	ALBEDO=c;
	ROUGHNESS=mix(r,.285,clamp(brass,0.,1.));
	METALLIC=mix(m,.81,clamp(brass,0.,1.));
	EMISSION=marker*(upper?vec3(.2,.53,.69):vec3(.93,.58,.25))*.87;
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	EMISSION+=polish*skylight(reflected,2.8+r*2.5)*(.021+.102*fres)*(1.-.71*seam);
	NORMAL=bump_dd(VERTEX,NORMAL,h+.0013*brass,1.);

	vec2 scan_uv=p*.245;
	float response=clamp((1.-brass)*polish,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	response*=1.-grip;
	vec2 dx=dFdx(scan_uv),dy=dFdy(scan_uv);
	vec2 sheet=scan_uv+paving_cut;
	float variation=textureGrad(concrete_floor_d,sheet,dx,dy).g-0.244;
	ALBEDO*=1.+response*clamp(variation*3.4,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,textureGrad(concrete_floor_n,sheet,dx,dy).rg,response*.31);
	float micro_r=textureGrad(concrete_floor_r,sheet,dx,dy).r-0.834;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*1.51*micro_r,NORMAL);
}
