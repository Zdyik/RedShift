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
// The bar shares the furniture's walnut scan, at board scale.
uniform sampler2D wood_table_001_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_table_001_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_table_001_r : repeat_enable, filter_linear_mipmap;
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
	// Cut different faces from the same layer of blue-grey quartzite.
	c*=mix(vec3(.83,.92,1.02),vec3(1.06,1.017,.975),seed);
	Mineral slab=stone_face(p,unit,c*1.18,.975);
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
	float occlusion=0.;
	float timber=0.;
	float pile=0.;
	vec2 wood_uv=p.yx/vec2(.728,-2.93);
	vec2 wood_dx=dFdx(wood_uv), wood_dy=dFdy(wood_uv);
	vec2 veneer=vec2(.5);
	float bevel=1.-smoothstep(.002,.018+px,min(lip.x,lip.y));
	float shoulder=stripe(min(lip.x,lip.y)-.026,.008,px)*near_;
	// Narrow polished arris between a honed slab and the recessed grout.
	h-=(.0014*bevel+.00076*seam)*near_;
	c*=1.-.23*bevel*near_+.076*shoulder;
	r+=.123*bevel*near_-.115*shoulder;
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
		// RelayOrrery and its four diagonal benches, in slab metres.
		float plinth=length(max(abs(t)-4.03,vec2(0.)));
		float contact=min(plinth,length(max(seat-vec2(2.04,.52),vec2(0.))));
		occlusion=.52*(1.-smoothstep(.0,.14+px,contact))+.34*(1.-smoothstep(.0,.86,contact));
		// Ground the raised bronze inlays. Fold the 72 graduations onto
		// one local axis, retaining the longer mark at each hour.
		if(radius<10.65 && near_>0.){
			float band=min(abs(radius-10.45)-.04,min(abs(radius-4.8),abs(abs(radius-5.19)-.04))-.033);
			if(radius>9.5){
				float graduation=round(a*11.459156);
				float angle=a-graduation*.08726646;
				vec2 tick=vec2(radius*cos(angle)-10.02,radius*sin(angle));
				vec2 half_size=vec2(mod(graduation,6.)<.5?.345:.125,.0325);
				band=min(band,length(max(abs(tick)-half_size,vec2(0.))));
			}
			occlusion=max(occlusion,.63*near_*(1.-smoothstep(.0,.051+px,band)));
		}
		float dark=.45+.36*smoothstep(.0,.36,contact)+.19*smoothstep(.01,1.41,contact);
		float rim=1.-smoothstep(.002,.039+px,min(lip.x,lip.y));
		float dirt=rim*near_*(.12+.3*patches)*(1.-footfall*.61);
		c*=dark*(1.-dirt)*mix(vec3(.89,.92,.963),vec3(1.035,.992,.942),seed);
		r=clamp(r+.025+.192*dirt-.209*footfall,.247,.84);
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
			timber=1.;
			float row=floor(p.y/.328);
			vec2 plank=vec2(p.x/2.93+hash11(row),p.y/.328);
			float cut=hash12(floor(plank));
			float band=abs(p.y-162.);
			// Quarter-sawn wood changes at the staggered ends, with a
			// broad crown following the grain and a separate fine fibre.
			float pitch=step_.y+.017*step_.x;
			float depth=(fract(plank.y)-.5)*.328;
			float run=fract(plank.x)*2.93;
			float cut_y=depth+cut*.97+.009*sin(run*2.+cut*13.);
			float wood=vnoise2(vec2(run*1.19,cut_y*19.));
			float cut_grain=sin(cut_y*125.+3.2*wood);
			float fibre=sin(cut_y*374.+7.*wood+2.*patches)*(1.-smoothstep(.002,.009,pitch));
			float growth=.061*cut_grain*(1.-smoothstep(.005,.023,pitch))+.047*fibre;
			vec2 joint=(.5-abs(fract(plank)-.5))*vec2(2.93,.328);
			seam=max(stripe(joint.x,.004,step_.x),stripe(joint.y,.004,step_.y));
			float roll=1.-smoothstep(.003,.014+px,min(joint.x,joint.y));
			c=mix(vec3(.033,.014,.009),vec3(.118,.058,.036),.58*cut+.42*mix(.46,wood,near_));
			c*=1.+growth-.13*roll+.12*(patches-.5);
			// Independent cut per plank with continuous gradients, so the
			// timber stays crisp across the staggered end joints.
			vec2 sample_at=wood_uv+hash22(floor(plank)+.47);
			veneer=textureGrad(wood_table_001_n,sample_at,wood_dx,wood_dy).rg;
			vec3 fibre_color=textureGrad(wood_table_001_d,sample_at,wood_dx,wood_dy).rgb;
			float pores=textureGrad(wood_table_001_r,sample_at,wood_dx,wood_dy).r-.234;
			float wood_grain=clamp(dot(fibre_color,vec3(12.,31.,15.)),.285,1.945);
			c*=vec3(.91,.795,.679)*(.47+.53*wood_grain);
			float carpet=1.-smoothstep(3.61,3.66,band);
			pile=carpet;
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
			h=mix(.00063*wood+.000099*fibre-.003*roll,.00047*felt,carpet)-.003*seam;
			polish=.49*(1.-carpet);
			r=mix(.297+.068*wood+.091*(cut-.5)+.56*pores+.162*roll,.86,carpet);
			// The seven bolted bar stools and the kick rail are permanent.
			float foot=length(vec2(p.x+54.3,p.y-151.-3.4*clamp(round((p.y-151.)/3.4),0.,6.)));
			float bar=length(max(abs(p-vec2(-56.,162.))-vec2(.7,15.),vec2(0.)));
			float edge=min(foot-.309,bar);
			occlusion=.56*(1.-smoothstep(.0,.09+px,edge))+.3*(1.-smoothstep(.0,.49,edge));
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
	AO=(1.-.57*seam*(1.-clamp(brass,0.,1.)))*(1.-.94*occlusion);
	AO_LIGHT_AFFECT=.56+.38*occlusion;
	float trim=clamp(brass,0.,1.);
	float hairline=(vnoise2(p*vec2(92.,3.))-.5)*near_;
	c=mix(c,vec3(.53,.297,.103)*(1.+.26*hairline),trim);
	ALBEDO=c*(1.-.14*occlusion);
	ROUGHNESS=mix(r,.264+.14*hairline,trim);
	METALLIC=mix(m,.876,trim);
	EMISSION=marker*(upper?vec3(.2,.53,.69):vec3(.93,.58,.25))*.87;
	vec3 flat_n=NORMAL;
	NORMAL=bump_dd(VERTEX,NORMAL,h+.0013*trim,1.);

	vec2 scan_uv=p*.245;
	float response=(1.-timber)*(1.-trim)*polish*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	response*=1.-grip;
	vec2 dx=dFdx(scan_uv),dy=dFdy(scan_uv);
	vec2 sheet=scan_uv+paving_cut;
	float variation=textureGrad(concrete_floor_d,sheet,dx,dy).g-0.244;
	ALBEDO*=1.+response*clamp(variation*3.4,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,textureGrad(concrete_floor_n,sheet,dx,dy).rg,response*.31);
	float micro_r=textureGrad(concrete_floor_r,sheet,dx,dy).r-0.834;
	if (timber>.5) {
		NORMAL=relief_normal(VERTEX,NORMAL,wood_uv,veneer,(1.-pile)*near_*(1.-trim)*.59);
	}
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*1.05*micro_r,NORMAL);
	// The local environment capture follows the slab's finished normal.
	// Open grain and grout scatter the reflected skylights more than the
	// traffic-polished lane or a flush brass insert.
	vec3 surface_n=normalize(mix(flat_n,NORMAL,.54));
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,surface_n));
	float fres=arch_fresnel(dot(surface_n,VIEW));
	float lobe=clamp((.67-ROUGHNESS)*2.31,0.,1.);
	// The captured ceiling is added separately from the lit material.
	float strength=mix(polish,1.,trim)*(.68+.66*lobe)*(1.-.83*seam)*(1.-.95*occlusion);
	vec3 tint=mix(vec3(1.),vec3(1.,.724,.36),trim);
	EMISSION+=tint*strength*skylight(reflected,.69+ROUGHNESS*6.4)*(.029+.172*fres);
}
