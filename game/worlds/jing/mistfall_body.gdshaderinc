#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/fall_air.gdshaderinc"
#include "res://worlds/jing/psrdnoise2.gdshaderinc"
#include "spring_domain.gdshaderinc"
#include "cascade_flight.gdshaderinc"
#include "river_trace.gdshaderinc"
#include "river_films.gdshaderinc"
varying float progress;
varying float edge_fraction;
varying vec2 reach;
varying vec3 last_position;
varying float lane_phase;
varying float launch;
varying float distance_m;
varying vec3 label_a;
varying vec3 label_b;
varying vec3 crest_n;
varying vec2 strike_foam;
uniform bool photo = false;
uniform sampler2D bank_scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float energy = 1.;

// Trace the two departures once per simulation node. The mesh follows
// the same 31.25 mm grid as the velocity field, so both the deformed
// surface and its material trajectories use the same interpolation.
vec3 depart(vec2 p,vec2 velocity,float t){
	vec2 mid=section(p-.5*velocity*t).yz;
	vec2 q=p-mix(velocity,mid,.69)*t;
	return vec3(q,drift_grain(q*vec2(3.64,4.8),0.));
}

float crest_height(vec2 p) {
	return spur_height(p,section(p),entrainment(p),TIME);
}

void vertex() {
	crest_n=vec3(.0,1.,.0);
	strike_foam=vec2(.0);
	label_a=vec3(0.);
	label_b=vec3(0.);
	progress=.5-VERTEX.y;
	edge_fraction=.5;
	lane_phase=0.;
	launch=2.;
	reach=UV;
	bool falling=VERTEX.z>=-.01;
	float lane=VERTEX.z;
	reach.y=min(.0,UV.y);
	vec4 flow=section(reach);
	vec4 air=entrainment(reach);
	vec2 site=chart_to_site(reach);
	float h=spur_height(reach,flow,air,TIME);
	float flight=sqrt(2.*stream.x/9.81);
	progress=falling?UV.y*flight:UV.y;
	// The brink is wide enough for each lane to leave at a different
	// speed. Blend adjacent speeds until the water has cleared the lip.
	float s=reach.x;
	float release=spill_edge(s,stream.w);
	site.y+=release*smoothstep(-.7,.0,reach.y);
	launch=max(.91,flow.z)*stream.z/7.5;
	if(falling){
		float age=progress;
		float time_label=age-TIME;
		float split=smoothstep(.02,.23,age);
		float span=photo?.09375:.1875;
		float centre=(lane+.5)*span-1.5;
		float phase=stream.w+centre*9.17;
		lane_phase=phase;
		vec4 mid=section(vec2(centre,.0));
		float angle=VERTEX.x*TAU;
		edge_fraction=VERTEX.x;
		float pulse=sin(phase*.34+time_label*6.9);
		float surge=vnoise2(vec2(phase*.55,time_label*4.3))-.5;
		float twist=vnoise2(vec2(phase*1.84,time_label*9.1))-.5;
		float trim=smoothstep(.63,1.38,abs(centre));
		vec2 kick=spill_velocity(centre,stream.w,time_label,mid);
		// Local jets neck down and regroup, out of phase across the run.
		// Variations advect from the lip; there is no noise fixed in space.
		float tear=vnoise2(vec2(centre*17.3+stream.w,time_label*5.87))-.5;
		kick+=vec2(.31*surge+.17*tear,.34*surge+.28*twist);
		kick=mix(vec2(.0,lip_speed(flow.z)),kick,split);
		launch=kick.y;
		float speed=length(vec2(launch,9.81*age));
		// Preserve the changing mass flux at the lip. The coherent ropes
		// contract first; then entrained air widens the plume in both axes.
		float jet=sqrt(launch/speed)*(.98+.23*pulse+.43*surge-.28*trim);
		float wave=sin(time_label*4.7+stream.w+centre*3.11);
		float mist=(1.-exp(-.37*age*age))*(1.62+age*1.39);
		float expand=mist*max(.126,.74+.27*wave+.83*surge+.24*twist+.53*tear);
		float radius=mix(1.,max(.18,jet)+expand,split);
		site.x+=split*(s-centre)*stream.y*(radius-1.);
		site+=age*kick;
		float lip_ripple=sin(27.*s+time_label*16.51+phase*.5);
		site.x+=split*(.024*lip_ripple+.062*twist);
		site.y+=split*(.016*sin(angle*2.+8.6*time_label)+.078*tear);
		site+=fall_drift(MODEL_MATRIX[3].xyz,mat3(MODEL_MATRIX),age,TIME)*(.88+.33*trim);
		float depth=sin(angle)*span*split*radius*(.39+.16*pulse);
		site.y+=depth*9.81*age/speed;
		h+=depth*launch/speed;
		h+=age*(.085*pulse+.14*surge-.097)-4.905*age*age;
	}else{
		// One central difference per stream node. Interpolate through a
		// rising crest rather than lighting each triangle separately.
		if(photo && length(MODELVIEW_MATRIX[3].xyz)<28.){
			vec2 dx=vec2(.03125,.0);
			vec2 dy=dx.yx;
			vec2 g=vec2(crest_height(reach-dx)-crest_height(reach+dx),
				crest_height(reach-dy)-crest_height(reach+dy));
			crest_n=normalize(vec3(g.x*16./stream.y,1.,g.y*120./stream.z));
			vec4 head=pressure_head(reach);
			strike_foam=head.xy*(.52+.48*strike_pulse(head.z,head.w,TIME));
		}
		float a=fract(TIME*2.42+stream.w);
		label_a=depart(reach,flow.yz,(a-.5)/2.42);
		label_b=depart(reach,flow.yz,(fract(a+.5)-.5)/2.42);
	}
	VERTEX=vec3(site.x,h,site.y);
	last_position=VERTEX;
	distance_m=length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
}

// The paired windows carry both the small waves and bubble film. Even
// during the phase crossover, individual pores never jump to the other
// window. The two frequencies travel at the local section velocity.
vec4 eddy_detail(vec3 label,float salt,float pixel,out vec4 film){
	vec2 p=label.xy;
	vec2 q=vec2(p.x*.82-p.y*.57,p.x*.57+p.y*.82);
	// The three independent reads no longer serialize one another.
	vec4 wave=ripple_band(.75*p+salt,.43*pixel,TIME*.86);
	// Whitewater is stretched downstream. The necks between air pockets
	// are much narrower across the flow than along the material path.
	float grain=drift_grain(vec2(p.x*71.+p.y*9.,p.y*43.-p.x*6.)+1.62*label.z,pixel*48.);
	vec2 where=q*2.62+label.z*vec2(.14,-.09);
	vec3 cells=film_cells(where,pixel*1.83);
	if(pixel<.007){
		float finer=.48*(1.-smoothstep(.002,.007,pixel));
		cells=mix(cells,film_cells(where.yx*2.37+vec2(.17,.31),pixel*4.38),finer);
	}
	film=vec4(cells.g+.62*cells.b,cells.r,label.z,wave.z);
	return vec4(wave.xy*1.53,grain,wave.w);
}

void fragment() {
	vec4 flow=section(reach);
	vec4 air=entrainment(reach);
	float age=max(.0,progress);
	float free=smoothstep(.0,.34,age);
	float detail=1.-smoothstep(19.,57.,distance_m);
	float pixel=max(.0001,length(fwidth(last_position)));
	float micro=(1.-smoothstep(.004,.026,pixel))*detail;
	float lip=smoothstep(-.21,.13,progress);
	float motion=length(flow.yz);
	float froth=air.x;
	float production=air.y;
	float wet=smoothstep(.002,.033,flow.w);
	float alpha=wet;
	vec2 tilt=vec2(.0);
	float foam=.0;
	float bubble=.0;
	float sparkling=.0;
	float spread=.0;
	// An upward normal in site space for the water lying on the bed.
	vec3 dx=dFdx(last_position);
	vec3 dz=dFdy(last_position);
	vec3 n=cross(dx,dz);
	n*=inversesqrt(max(.0000000000001,dot(n,n)));
	if(n.y<.0) n=-n;
	n=normalize(n+vec3(0.,.61,0.));
	if(progress<=.0){
		n=normalize(mix(n,normalize(crest_n+vec3(.0,.38,.0)),.91*(1.-smoothstep(14.,20.,distance_m))));
		float a=fract(TIME*2.42+stream.w);
		// The weight is constant for the entire draw. Skip the inactive
		// trajectory near a reseed, retaining a smooth crossover.
		float blend=smoothstep(.057,.443,abs(a-.5));
		if(wet<.012)discard;
		vec4 w=vec4(.0),cells=vec4(.0);
		// The last 82 cm of channel open onto a curved apron. Carry
		// the integrated displacement in physical metres there, rather
		// than stretching every pore by the chart's Jacobian.
		vec2 shift=last_position.xz-reach;
		vec3 a_local=vec3(label_a.xy+shift,label_a.z);
		vec3 b_local=vec3(label_b.xy+shift,label_b.z);
		if(blend<1.) w=eddy_detail(a_local,stream.w,pixel,cells);
		if(blend>.0){
			vec4 film_b;
			vec4 wb=eddy_detail(b_local,stream.w+19.83,pixel,film_b);
			w=mix(w,wb,blend);
			cells=mix(cells,film_b,blend);
		}
		spread=cells.w;
		tilt=w.xy*(.95+1.07*production+.4*froth)*detail;
		float patch=cells.z;
		float boil=clamp(1.18*froth+.53*production+dot(strike_foam,vec2(.62,.4)),.0,1.);
		// Break the edge first, then add thin highlighted films. Keep
		// open, reflective water between bubbles even at high aeration.
		float grain=.5+.81*(w.z-.5)+.19*w.w+.57*(patch-.5)+.43*(w.x-w.y);
		float lace=smoothstep(.65-.26*boil,.9-.26*boil,grain);
		float net=lace*(.87-.43*cells.y)+cells.x*(.047+.41*lace);
		// Small aerated pockets are carried by the high-frequency
		// velocity residual. Keep clear stretches between the rafts.
		// Split the thick rafts into fine bubbles and windows
		// of clear water. Both octaves travel with the surface.
		vec2 distort=vec2(w.w,grain)*2.65;
		vec2 f1=vec2(84.,103.);
		float caps=mix(drift_grain(a_local.xy*f1+distort,pixel*88.),
			drift_grain(b_local.xy*f1+distort,pixel*88.),blend);
		float tears=smoothstep(.39,.74,caps+.48*(grain-.5)+.21*(cells.x-cells.y));
		net*=mix(1.,.12+1.17*tears,micro);
		net+=.34*tears*strike_foam.y;
		tilt+=vec2(caps-.5,tears-.5)*(.073+boil*.245)*micro;
		foam=.87*net*smoothstep(.081,.72,boil);
		foam=max(foam,dot(strike_foam,vec2(.52,.38))*smoothstep(.23,.76,grain));
		bubble=boil*smoothstep(.34,.91,grain)*(.21+.49*patch+.24*caps);
		tilt+=micro*vec2(.094*(w.z-.5),.056*(cells.x-cells.y))*boil;
		sparkling=(.11*smoothstep(.54,.88,w.w)+.14*cells.x*boil)*micro;
	}else{
		// Follow particles by time of release. A marking travels more
		// metres per second farther down the fall, even within a strand.
		float label=age-TIME;
		float open=smoothstep(.032,.31,age);
		float x=reach.x;
		vec2 jet=vec2(x*7.9,label*10.2);
		float eddy=vnoise2(jet+stream.w);
		vec2 grad;
		float curl=psrdnoise(jet*vec2(2.3,1.5)+.81*eddy,vec2(0.),TIME*.91,grad);
		float thread=vnoise2(vec2(83.*x+1.72*curl,label*27.6+eddy));
		float spray=drift_grain(vec2(167.*x+3.2*thread,label*71.+.68*curl),pixel*84.);
		float rope=drift_grain(vec2(43.*x+.63*curl,lane_phase+6.4*label),pixel*23.);
		float warp=.16*eddy+.21*thread+.17*spray+.26*(.5+.5*curl)+.20*rope;
		// Turbulent air pockets stretch along the local flight path.
		vec2 seed=vec2(x*3.7+curl*.11,label*4.83+thread*.07);
		vec4 mist=texture(foam_film,seed);
		float flecks=.36*mist.b+.64*spray;
		float fluff=mist.r*.36+flecks*.29+mist.g*.13+warp*.32;
		float side=abs(sin(edge_fraction*TAU))*.5;
		float torn=smoothstep(-.025,.265,side+.74*(fluff-.465));
		float broken=smoothstep(.13,1.15,age);
		float hole=smoothstep(.28+.12*broken,.614+.14*broken,.58*warp+.42*fluff);
		// Attenuate by distance fallen. A fade in seconds erased the
		// sheet before it had cleared the new overhanging rock spurs.
		float drop_fraction=4.905*age*age/stream.x;
		float rope_id=vnoise2(vec2(x*3.47+stream.w,label*1.68));
		float pocket=vnoise2(vec2(x*22.58+.41*warp,label*7.15+rope_id));
		float peel=.33*rope_id+.21*eddy+.29*warp+.17*fluff;
		float fade=1.-smoothstep(.26+.29*rope_id,.61+.37*rope_id,drop_fraction);
		fade*=mix(1.,smoothstep(.21,.61,peel),smoothstep(.11,.53,drop_fraction));
		// Integrate unresolved gaps between the narrow white jets at
		// distance. Preserve the split ribbons through the first metres.
		float fine_spray=smoothstep(.39,1.74,age)*smoothstep(.056,.35,pixel);
		float filtered=.09+.48*fluff+.24*rope_id+.13*pocket;
		float coverage=mix(torn*hole,filtered,fine_spray*.56);
		float hollows=smoothstep(.158,.49,pocket*.57+rope_id*.25+.18*warp);
		coverage*=mix(1.,.14+.86*hollows,smoothstep(.31,1.43,age));
		coverage*=1.-.43*smoothstep(1.1,4.37,age);
		// Front and back of each tube contribute without doubling the
		// opacity of the old open surface. Preserve the large discharge
		// groups at distance, including the gaps between adjacent plumes.
		float chords=.53*rope_id+.23*thread+.24*pocket;
		float broken_film=smoothstep(.24,.72,chords);
		float parted=mix(.26,1.13,smoothstep(.22,.68,.47*pocket+.53*eddy));
		coverage=mix(coverage,max(coverage,.13+.52*broken_film),.56*(1.-smoothstep(.08,.44,drop_fraction)));
		coverage*=mix(1.,parted,smoothstep(.12,.7,age)*(1.-fine_spray*.54));
		alpha*=mix(.72,coverage*fade*(.53+.25*side),open);
		float froth_edge=smoothstep(.29,.87,.43*warp+.57*fluff+.18*free);
		foam=mix(froth_edge*(.27+.48*free),.42+.39*fluff,fine_spray*.62);
		bubble+=.21*fluff;
		bubble+=free*(.04+.55*warp)+.24*froth;
		tilt=(grad*.047+vec2(.19*(thread-.5),.14*(eddy-.5)))*detail;
		float a=TAU*edge_fraction;
		vec3 normal_axis=normalize(vec3(.0,launch,age*9.81));
		vec3 radial=normal_axis*sin(a)+vec3(-cos(a),0.,0.);
		n=normalize(mix(normal_axis,radial,free)+vec3(.27*warp-.135,.31*fluff-.154,.043));
		tilt+=free*vec2(mist.r-.5,flecks-.5)*.43*detail;
		sparkling=.41*smoothstep(.64,.91,flecks+.18*mist.g)*detail;
	}
	if(alpha<.012)discard;
	vec3 side=normalize(vec3(.0,-n.z,n.y)+vec3(.0001));
	vec3 face=normalize(n+vec3(tilt.x,.0,.0)+side*tilt.y);
	vec3 direction=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*face;
	if(dot(direction,VIEW)<.0 && age>.0)direction=-direction;
	NORMAL=normalize(direction+VIEW*max(.0,.125-dot(direction,VIEW)));
	float fresnel=.0204+.9796*pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),5.);
	float contact=.0;
	vec3 transmitted=vec3(.0);
	vec4 reflected_scene=vec4(0.);
	if(photo && progress<.0 && detail>.0){
		float path=max(.0,VERTEX.z+eye_z(SCREEN_UV,INV_PROJECTION_MATRIX))/max(.05,VIEW.z);
		contact=(1.-smoothstep(.003,.106,path))*detail;
		vec3 eye_down=VIEW_MATRIX[1].xyz;
		// A few metres cover the whole stream, including the rock
		// lips. The unreflected part still sees the lit sky.
		vec3 reflected=reflect(-VIEW,NORMAL);
		float reflected_weight=(1.-foam)*(.89-.32*bubble)*detail;
		float visible=smoothstep(.018,.048,fresnel*reflected_weight);
		if(dot(reflected,eye_down)>.008 && visible>.0){
			vec3 pick=riffle_ray(VERTEX,reflected,SCREEN_UV,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,path);
			reflected_scene=vec4(min(textureLod(bank_scene,pick.xy,0.).rgb,vec3(4.)),pick.z*reflected_weight*visible);
		}
		vec3 ray=refract(-VIEW,NORMAL,.7502);
		float optical=clamp(min(path,flow.w/max(.25,-dot(eye_down,ray))),.0,.71);
		vec4 guess=PROJECTION_MATRIX*vec4(VERTEX+ray*optical,1.);
		vec2 shift=.5+.5*guess.xy/guess.w-SCREEN_UV;
		vec2 uv=SCREEN_UV+shift*min(.77,.065/max(.0001,length(shift)))*(1.-contact);
		vec4 hit=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,textureLod(depth_map,uv,0.).r,1.);
		float under=-dot(hit.xyz/hit.w-VERTEX,eye_down);
		float valid=smoothstep(.0,.043,under)*(1.-smoothstep(.34,.57,under));
		// Reject the bank at a silhouette and its distant background.
		// Blend the two rays' colours, never slide through the dry
		// stone between the two samples as a crest passes over it.
		float travel=length(hit.xyz/hit.w-VERTEX);
		valid*=1.-smoothstep(.085+path*.39,.26+path*.69,abs(travel-optical));
		vec3 sample_col=mix(textureLod(bank_scene,SCREEN_UV,0.).rgb,
			textureLod(bank_scene,uv,0.).rgb,valid);
		transmitted=sample_col*exp(-optical*vec3(2.92,1.56,1.82))*(1.-lip)*detail;
	}
	// A backwash can return air right up to the stone. Keep open
	// water at the contact in still pools and under small overhangs.
	float runup=contact*smoothstep(.49,2.08,motion)*clamp(production+strike_foam.y,.0,1.);
	foam=clamp(foam*(1.-.48*contact+.72*runup)+.16*runup,.0,.97);
	vec3 body=mix(vec3(.006,.018,.017),vec3(.008,.034,.033),smoothstep(.01,.21,flow.w));
	body=mix(body,vec3(.082,.175,.19),free);
	vec3 scattering=mix(body,vec3(.16,.306,.29),clamp(.46*bubble,.0,.8));
	// A thin film above gravel scatters little light. Keep that
	// response separate from the aerated free-falling sheets.
	scattering*=mix(.41+.55*smoothstep(.02,.28,flow.w),1.,max(free,bubble));
	float diffuse_foam=.51+.23*wet;
	ALBEDO=mix(scattering,vec3(.83,.95,.965)*diffuse_foam,foam)*(1.-.23*contact);
	EMISSION=transmitted*(1.-foam)*(1.-fresnel)*(1.-.79*bubble)*(.91-.24*contact);
	EMISSION+=energy*(.15*foam+.081*bubble+.43*sparkling+.061*free)*vec3(.74,.88,.92);
	BACKLIGHT=mix(vec3(.011,.071,.068),vec3(.15,.25,.26),free);
	ROUGHNESS=.047+.033*min(1.,motion*.4)+.32*foam+.065*bubble+.72*spread;
	SPECULAR=.47-.22*foam;
#ifdef WATER_OWN_ENV
	EMISSION+=water_environment(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL),mat3(INV_VIEW_MATRIX)*NORMAL,
		dot(NORMAL,VIEW),ROUGHNESS,SPECULAR,ALBEDO,reflected_scene,vec2(0.));
#else
	RADIANCE=reflected_scene;
#endif
	ALPHA=alpha*mix(.998,.36+.48*foam,free);
}
