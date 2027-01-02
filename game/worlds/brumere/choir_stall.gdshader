shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D wood:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wood_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D scraped:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grit:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D deposits:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 axis;
varying flat float seed;
varying flat int finish;
varying flat float part;

void vertex(){
	seed=INSTANCE_CUSTOM.z;
	finish=int(UV2.x+.5);
	part=UV2.y;
	p=VERTEX;
	axis=NORMAL;
	// Keep a book in each bay, with enough space to lift it over the rail.
	if(finish==8 || finish==9){
		VERTEX.x+=(hash11(seed*11.3+part)-.5)*1.17;
	}
	// A continuous, slight set in the seat and back after years in service.
	VERTEX.y-=max(0.,1.-VERTEX.x*VERTEX.x*.341)*smoothstep(.16,.52,p.y)*(.006+.006*seed);
}

void fragment(){
	vec2 plan=local_chart(p,axis);
	vec2 margin=vec2(3.43,6.15)*seed;
	float near_field=1.-smoothstep(7.,23.,length(VERTEX));
	float dust=texture(grit,plan*1.47+margin).g;
	float patina=texture(deposits,plan*1.36+margin).r;
	float lip=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	vec3 stain=vec3(0.);
	vec2 chart=plan;
	float rough=.46;
	float contact=.43*(1.-smoothstep(.01,.175,p.y));
	float profile=.0;
	float metal=0.;
	float spec=.32;
	float depth=.41;
	vec2 slope=vec2(.5);
	if(finish==4 || finish==7){
		vec3 scratch=texture(scraped,chart*2.09+margin).rgb;
		float verdigris=smoothstep(.42,.79,dust*.52+patina*.55+.41*scratch.r);
		stain=mix(vec3(.57,.31,.105)*(.65+.61*scratch+.24*lip),vec3(.103,.089,.054),verdigris);
		slope=texture(oxide_n,chart*1.83+margin).rg;
		metal=.68-.36*verdigris;
		spec=.46;
		rough=.28+.28*verdigris;
		depth=.28;
		if(finish==7){
			float stitch=smoothstep(.22,.44,abs(fract(p.x*96.)-.5));
			stain*=.58-.41*stitch*near_field;
			metal=.19;
			profile=.0008*stitch;
		}
	}else if(finish==6){
		// Crushed wine-coloured pile. The cord sits proud of the turned seam.
		float nap=texture(grit,plan*3.85+margin).r;
		float groove=1.-smoothstep(.0,.009,abs(p.y-.097));
		stain=vec3(.164,.026,.042)*(.56+1.78*nap+.44*dust+.36*patina+.63*lip);
		stain+=vec3(.062,.022,.026)*lip;
		contact+=.33*groove;
		rough=.78;
		profile=.0014*nap-.002*groove;
	}else if(finish==8 || finish==9){
		float grade=hash11(seed*8.71+part);
		float leaf=sin((p.y+.254*p.z)*1338.)*.5+.5;
		stain=finish==8 ? vec3(.48,.346,.209)*(.7+.23*leaf+.33*dust) :
			mix(vec3(.082,.013,.007),vec3(.014,.031,.024),grade)*(.43+1.08*dust+.42*lip);
		profile=.00073*dust;
		rough=.52;
	}else{
		// The scan is quarter-sawn with the figure running up the image.
		// Rotate long rails across the grain. The carved cap follows the
		// unrolled tool path rather than changing chart on every bend.
		vec2 grain=plan;
		if(finish==1 || (finish==3 && part<10.))grain=vec2(p.z+.79*p.y,p.x);
		if(finish==3 && part>=10.)grain=UV;
		if(finish==10)grain=vec2(p.x+p.z,p.y);
		if(finish==1 && part>=11. && part<=15.)grain=vec2(p.y+.56*abs(p.x),p.z);
		float board=hash11(part*9.31+seed*17.2);
		chart=grain*vec2(.851,1.178)+vec2(board,seed);
		// Bow the figure gently around knots. Fine fibres split lengthwise
		// where the original dark wax has been rubbed off the quarter round.
		chart.x+=.016*(vnoise2(chart*vec2(11.5,5.))-.5);
		vec3 oak=texture(wood,chart).rgb;
		slope=texture(wood_n,chart).rg;
		float pale=texture(wood,chart*vec2(3.27,1.33)).r;
		float fibre=smoothstep(.041,.164,.73*oak.r+.37*pale);
		float vessel=texture(grit,chart*vec2(3.18,.517)).g;
		float cut=smoothstep(.088,.255,vessel+.073*(fibre-.5));
		float rim=smoothstep(.034,.27,min(1.-abs(axis.y),abs(axis.y)));
		float crest=finish==3 ? 1. : (finish==10 ? .77 : .0);
		float caress=max(smoothstep(.32,.93,axis.y),crest);
		float polish=clamp(.49*caress+.15*rim+.23*fibre-.41*patina,.05,.91);
		float scuff=.35*cut+.27*fibre+.71*patina+.53*dust;
		float rubbed=smoothstep(.693,.876,scuff+.083*crest+.051*rim);
		stain=mix(vec3(.056,.035,.026),vec3(.265,.152,.089),.7*fibre+.3*cut);
		stain*=.799+.231*board+.141*crest+.363*dust;
		// Raised carving is dusted pale at its ridges. Deep pores and
		// dents hold the dark wax even on a well used seat.
		stain+=vec3(.061,.041,.024)*polish;
		stain=mix(stain,vec3(.51,.292,.143)*(.83+.26*dust),rubbed*(.43+.43*caress));
		float split=1.-smoothstep(.021,.063,oak.r+.021*cut);
		stain*=1.-.56*split;
		if(finish==5 || (finish==2 && part==14.)){
			// Dark wax collects in the sunk panels at the edge of each stile.
			float gap=abs(fract(p.x/.432+.5)-.5);
			float joint=1.-smoothstep(.027,.152,gap);
			if(finish==2){
				float post=abs(fract(p.z/.165)-.5)*.165;
				float inset=min(abs(p.y-.727),abs(p.y-.116));
				joint=max(1.-smoothstep(.016,.052,inset),1.-smoothstep(.011,.038,post));
				joint*=1.-smoothstep(.51,.731,p.y);
			}
			contact+=.31*joint+.083;
			stain*=finish==5 ? .789 : .84;
		}
		if(finish==1 && part==1.){
			contact+=.45*(1.-smoothstep(-.156,-.063,p.z));
			contact+=.35*smoothstep(1.579,1.739,abs(p.x));
		}
		rough=.61-.276*polish+.077*patina+.062*rubbed+.094*split;
		spec+=.107*caress;
		profile=.00043*cut+.0013*oak.r-.00046*rubbed-.00093*split+.00062*dust;
		depth=.82-.17*polish;
	}
	NORMAL=relief_normal(VERTEX,NORMAL,chart,slope,depth*near_field);
	NORMAL=bump_dd(VERTEX,NORMAL,profile*near_field,.72);
	ALBEDO=stain*(1.-.42*contact);
	// Broad, cool second bounce from the side-aisle limestone reaches
	// the upright panels. The underside of the projecting seat stays dim.
	float fill=(.55+.45*smoothstep(.09,.63,p.y))*(1.+.63*axis.y);
	EMISSION=stain*vec3(.055,.068,.086)*fill*(1.-contact);
	METALLIC=metal;
	SPECULAR=spec;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	AO=1.-min(.82,contact);
	AO_LIGHT_AFFECT=.55;
}
