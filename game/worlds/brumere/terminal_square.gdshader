shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "setts.gdshaderinc"
#include "res://shaders/rain_shelter.gdshaderinc"
uniform sampler2D weather : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scour : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 plan;
varying vec3 survey;
uniform vec2 origin;

void vertex(){
	plan = VERTEX.xz * 68.;
	survey = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz+vec3(origin.x,0.,origin.y);
}

void fragment(){
	vec2 p = plan + vec2(0., 10.);
	vec2 absolute_plan=survey.xz;
	float r = length(p);
	float a = atan(p.x, p.y + .00001);
	float px = max(.001, length(fwidth(plan)) * .6);
	float patina = texture(weather,plan*.42).r;
	float soot = fbm2(plan*1.33,4);
	float grit = texture(aggregate,plan*.467).r;
	float silt = texture(scour,plan*.116).r;
	// The three queue runs on each side drain into the 47 x 103 cm
	// gratings in Terminal._runoff, 64 cm inboard of the posts.
	float run = plan.y < -11.39 ? -23. : (plan.y < 8.61 ? -5. : 17.);
	vec2 inlet = vec2(abs(plan.x)-11.86,plan.y-run-2.61);
	float drain = length(max(abs(inlet)-vec2(.235,.515),vec2(0.)));
	float track = abs(inlet.x+.48*(soot-.5)+.36*(patina-.16));
	float rill = (1.-smoothstep(.06,.54,track))*(1.-smoothstep(.68,4.15,abs(inlet.y)));
	float rim = 1.-smoothstep(.018,.12+.18*patina+min(.1,px),drain);
	float basin = vnoise2(plan*.46)*.46+vnoise2(plan*.135)*.34+soot*.29+patina*.14-.083;
	float collector = 1.-smoothstep(.15,1.96,track);
	basin += collector*.075+rill*.157+(1.-smoothstep(.05,.84,drain))*.148;
	float exposure = rain_exposure(survey,length(VERTEX));
	float close = 1.-smoothstep(5.,14.,-VERTEX.z);
	Paving scan = cobbles(sett_chart(plan),mat3(INV_VIEW_MATRIX)*VIEW,4.45,close,basin,soot,exposure);
	float shelter = 1.-smoothstep(.13,1.36,min(abs(abs(plan.x)-12.5),abs(abs(plan.x)-31.)));
	drift_leaves(scan,plan,shelter,1.-smoothstep(6.,24.,-VERTEX.z));
	float wet = scan.water;
	float border = min(abs(r-10.83),abs(r-9.82));
	float trim = min(abs(abs(p.x)-7.),abs(abs(p.x)-7.56));
	float cut = min(border,min(abs(r-1.8),trim))+.026*(patina-.16);
	float brass = 1.-smoothstep(.049-px*.5,.068+px*.5,cut);
	float ticks = (1.-smoothstep(.032-px*.5,.05+px*.5,abs(sin(30.*a))*.34)) * step(10.,r)*step(r,10.61);
	float needle = abs(sin(a*4.))*r*1.8+r;
	float star = 1.-smoothstep(7.99,8.11+px,needle);
	float inner = step(needle,8.65)*step(8.1,needle);
	brass = max(brass,max(ticks,inner))*(1.-smoothstep(.081,.26,px));
	vec3 limestone = scan.colour*clamp(.74+grit*1.75+silt*1.42,.65,1.31);
	limestone *= mix(1.,1.46,step(10.,r)*step(r,10.72));
	limestone *= mix(1.,.81,step(r,9.82));
	limestone = mix(limestone,vec3(.23,.171,.083)*(.66+.41*sign(sin(a*8.))),star*.73);
	limestone *= (.65+patina*1.78)*(.65+.78*soot);
	limestone *= mix(vec3(1.),vec3(.53,.41,.32),rim);
	vec3 copper = vec3(.39,.244,.114)*(.39+patina*1.78);
	// Broken edges on the inlay and an oxide seam where it meets wet stone.
	float pit = texture(weather, plan*2.9).g;
	// Old oxidation survives after the puddle evaporates.
	float verdigris = smoothstep(.17,.44,patina+.75*pit)*smoothstep(.42,.67,basin);
	copper = mix(copper,vec3(.042,.098,.086),verdigris*.77);
	brass *= 1.-.67*smoothstep(.21,.39,pit);
	ALBEDO = mix(limestone,copper,brass);
	float relief = .0024*brass+.001*patina+.002*soot+.002*grit;
	relief *= (1.-smoothstep(.015,.12,px))*(1.-wet*.95)*(1.-.48*scan.film);
	NORMAL = bump_dd(VERTEX,NORMAL,relief,.94);
	vec2 relief_xy = texture(grain,plan*.59).rg*2.-1.;
	float proximity = 1.-smoothstep(.012,.07,px);
	vec2 slope = scan.slope*(1.-.74*brass)+relief_xy*proximity*(.091-.086*wet)*(1.-.46*scan.film);
	// Sheets converge on the nearest iron grate. The crossfall steepens
	// into the runnels, where even a receding film carries the ripples.
	vec2 reach = vec2(inlet.x*sign(plan.x),inlet.y);
	vec2 fall = -reach*vec2(1.,.235);
	fall /= max(length(fall),.24);
	vec2 course = vec2(-length(reach*vec2(1.,.485)),plan.y+.21*plan.x);
	float stream = .32*collector+.68*rill;
	slope += runoff_slope(course,fall,basin,stream,px,wet);
	if(close>0. && planet_weather.x>.001 && exposure>.001){
		vec2 current = runoff_velocity(fall,stream,wet);
		vec4 strike=struck_surface(absolute_plan,TIME,px,wet,current,(mat3(INV_VIEW_MATRIX)*VIEW).xz);
		strike*=max(wet,.63*scan.film)*close*exposure;
		slope+=strike.xy;
		ALBEDO*=1.-.55*strike.z;
		ALBEDO+=strike.w*(vec3(.089,.104,.127)+.46*ALBEDO);
		scan.rough=mix(scan.rough,.086,.74*strike.w);
	}
	slope -= wake_slope(absolute_plan)*wet*close;
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y));
	// The view into the free surface changes from the dark stone to
	// the overcast sky as it approaches grazing. At this angle most of
	// the reflected sky is off screen. Tilt this lobe with the moving
	// interface, independently of the relief below the waterline.
	if(wet>.001){
		vec3 look=mat3(INV_VIEW_MATRIX)*VIEW;
		vec3 water_n=normalize(vec3(slope.x,1.,slope.y));
		float cos_i=clamp(dot(water_n,look),0.,1.);
		float fresnel=.02+.98*pow(1.-cos_i,5.);
		float elevation=2.*cos_i*water_n.y-look.y;
		float opening=smoothstep(.045,.34,elevation);
		vec3 overcast=vec3(.155,.192,.22)*(.92+.48*planet_weather.w);
		EMISSION=wet*overcast*fresnel*(.12+.88*opening);
		if(drain<1.5 && px<.015){
			float moving=wet*(1.-smoothstep(.04,1.5,drain));
			// The short crossfall joins a longer rill at each end of
			// the rectangular grating. Split by the nearest open edge.
			float end=smoothstep(-.18,.18,abs(inlet.y)-abs(inlet.x)-.28);
			float foam=inlet_bubbles(vec2(-drain,inlet.y),moving*(1.-end),px);
			foam+=inlet_bubbles(vec2(-drain,inlet.x),moving*end,px);
			EMISSION+=foam*vec3(.205,.215,.203);
		}
		ALBEDO*=1.-wet*(.17+.34*fresnel);
	}
	float metal_finish = mix(.28+.18*verdigris,.152+.085*verdigris,scan.film);
	ROUGHNESS = filtered_roughness(mix(scan.rough,metal_finish,brass*(1.-wet))+.08*pit,NORMAL);
	AO = mix(scan.ao,1.,brass)*(1.-.35*rim);
	AO_LIGHT_AFFECT = .48;
	METALLIC = brass*(.71-.43*verdigris)*(1.-.36*wet);
}
