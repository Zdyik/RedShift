// The hangar floor. Steel plate that has had ships dragged over it for eighty years: scratches in every
// direction, rubber where the tugs turn, oil under every pad, paint renewed only where somebody might die.
// Positions are station-local. rough, grime and groove are the names ch01_light.gd turns for the reflections.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
#include "res://shaders/relay_mill.gdshaderinc"
#include "res://shaders/relay_diode.gdshaderinc"
uniform vec3 origin = vec3(0.);          // where this plate's middle is, station-local
uniform float rough = .42;
uniform float grime = .55;
uniform float groove = 1.6;
uniform float pad = 0.;                  // 1 on the landing plates
uniform vec4 tractors[6];                // fixed centres and local X axes
varying vec3 q;
varying vec3 incident;
void vertex(){
	q=VERTEX+origin;
	// The station turns in world space. Undo the rigid model-view basis
	// once per vertex so even a grazing reflection stays on the same rail.
	incident=VERTEX+transpose(mat3(MODELVIEW_MATRIX))*MODELVIEW_MATRIX[3].xyz;
}

// Off-screen contribution of the fixed service galleries. Intersect the
// reflected ray with the nearest wall or ceiling. Convolve each emitter
// with a lobe that widens with distance and floor roughness.
float strip_light(float gap,float width,float blur){
	float w=width+blur;
	return width*w/(gap*gap+w*w);
}
vec3 hall_return(vec2 p,vec3 ray,float gloss){
	vec3 dist=vec3(145.-sign(ray.x)*p.x,128.1,ray.z<0. ? p.y-218. : 652.-p.y)/max(abs(ray),vec3(.0001));
	float t=max(0.,min(min(dist.x,dist.y),dist.z));
	vec3 hit=vec3(p.x,0.,p.y)+t*ray;
	float blur=.38+t*gloss*gloss*.32;
	vec3 blue=vec3(.35,.684,1.);
	vec3 amber=vec3(1.,.443,.119);
	vec3 light=vec3(0.);
	if(t==dist.x){
		float bay=abs(mod(hit.z-215.,40.)-20.);
		float gaps=1.-smoothstep(12.,18.+blur,bay);
		float fins=strip_light(bay-19.,.43,blur);
		light=amber*(.68*strip_light(hit.y-10.,.73,blur)+gaps*strip_light(hit.y-25.8,.65,blur));
		light+=blue*(.85*strip_light(hit.y-46.,1.,blur)+strip_light(hit.y-92.,.91,blur)+fins*.61*smoothstep(9.,22.,hit.y));
		light+=vec3(.86,.61,.39)*.28*strip_light(hit.y-35.,3.32,blur)*gaps;
	} else if(t==dist.z){
		float x=abs(hit.x);
		if(ray.z<0.){
			float span=1.-smoothstep(90.,110.+blur,x);
			float entry=strip_light(x-11.,.86,blur)*(1.-smoothstep(11.,18.+blur,hit.y));
			light=blue*(span*(strip_light(hit.y-48.5,.79,blur)+strip_light(hit.y-60.6,.83,blur)+strip_light(hit.y-86.1,.85,blur)));
			light+=amber*(1.84*entry+span*.33*strip_light(hit.y-42.,3.1,blur));
			light+=vec3(.51,.779,1.)*strip_light(hit.y-15.,.62,blur)*smoothstep(12.,22.,x);
		} else {
			float portal=max(x-62.,abs(hit.y-65.)-30.);
			light=blue*strip_light(portal,.89,blur);
		}
	} else {
		float bay=abs(mod(hit.z-215.,40.)-20.);
		float batten=min(bay,abs(bay-7.));
		float x=abs(mod(hit.x,70.)-35.);
		light=vec3(.71,.84,1.)*strip_light(batten,1.39,blur)*(1.-smoothstep(20.,27.+blur,x));
	}
	return light;
}
float cover(float d, float w, float a){ return (1.-smoothstep(w,w+a,abs(d)))*min(1.,2.*w/a+.05); }
float path_distance(vec2 p, vec2 a, vec2 b){
	vec2 d=b-a;
	float t=clamp(dot(p-a,d)/dot(d,d),0.,1.);
	return length(p-a-d*t);
}
#include "res://shaders/relay_berth.gdshaderinc"
void fragment(){
	vec2 p=q.xz;
	float px=max(length(fwidth(p)),.001);
	float near=1.-smoothstep(.03,.30,px);
	float mid=1.-smoothstep(.25,1.6,px);
	// Plates 6 m by 4, laid in a stretcher bond, with bolts and tie-down sockets.
	vec2 g=vec2(p.x/4.+.5*mod(floor(p.y/6.),2.),p.y/6.);
	vec2 id=floor(g);
	vec2 f=abs(fract(g)-.5);
	vec2 e=(.5-f)*vec2(4.,6.);
	float edge=min(e.x,e.y);
	float seam=(1.-smoothstep(.012,.012+px,edge))*min(1.,.024/px+.10);
	float tone=hash12(id);
	// The rolled stock has a long grain. Stagger the passes per plate.
	// Project at a constant scale, fading cross-grain before it aliases.
	float roll=(vnoise2(p*vec2(28.,.89)+tone*17.)-.5)*(1.-smoothstep(.008,.052,px));
	float tooth=(vnoise2(p*vec2(88.,9.)+tone*36.)-.5)*(1.-smoothstep(.003,.019,px));
	float mill=roll+.56*tooth;
	// Each plate has a feathered weld shoulder and a short line of
	// anchor dogs along the two long edges. The cover strip is narrower
	// than the pedestrian lane and sits below the safety paint.
	float shoulder=cover(edge-.079,.021,px)*near;
	float bevel=cover(edge-.044,.009,px)*near;
	vec2 anchor=vec2(e.x-.178,abs(fract(p.y/1.5)-.5)*1.5);
	float dog=cover(max(abs(anchor.x),dot(abs(anchor),vec2(.5,.866))),.051,px)*near;
	float pin=cover(length(anchor),.022,px)*near;
	float oxidised=(1.-smoothstep(.025,.216,edge))*near;
	// Keep the socket rim and its recessed fastening distinct from a black hole.
	vec2 sock=(fract(p/3.)-.5)*3.;
	float socket_r=length(sock);
	float ring=cover(socket_r-.115,.018,px)*mid;
	float hole=(1.-smoothstep(.085,.085+px,socket_r))*mid*min(1.,.14/px);
	float socket_key=cover(max(abs(sock.x),dot(abs(sock),vec2(.5,.866))),.049,px)*near;
	vec3 c=mix(vec3(.074,.079,.087),vec3(.109,.112,.117),tone);
	c*=.845+.31*fbm2(p*.07,2);
	// Satin mill finish outside the pad. The actual landing plate is
	// burnished by the gear, with a narrower lobe than the main aisle.
	float r=rough+mix(.094,.049,pad)+.104*(tone-.5)+.17*(fbm2(p*.31+7.,2)-.5);
	float m=mix(.63,.75,pad);
	c*=1.+.321*shoulder-.29*bevel;
	c=mix(c,vec3(.168,.146,.118),dog*.82);
	c*=1.-.89*pin;
	r+=.092*oxidised-.161*shoulder+.135*pin;
	m=mix(m,.86,dog);
	// Scratches: three layers of fine lines, each cell dragged its own way.
	float cut=0.;
	if(near>0.) for(int k=0;k<3;k++){
		float s=k==0?2.3:(k==1?1.1:.47);
		vec2 u=p/s+float(k)*5.7;
		vec2 ci=floor(u);
		float a=hash12(ci+float(k)*3.)*6.283;
		vec2 d=vec2(cos(a),sin(a));
		vec2 w=fract(u)-.5;
		float along=dot(w,d);
		float off=dot(w,vec2(-d.y,d.x))-(hash12(ci+9.)-.5)*.5+.05*sin(along*5.);
		cut+=(1.-smoothstep(.0,.006/s+px/s,abs(off)))*(1.-smoothstep(.2,.46,abs(along)))*step(.35,hash12(ci+17.))*min(1.,.012/px+.1);
	}
	// A scoring tool cuts a fine line with broken edges, never a uniform
	// white streak through an entire sheet.
	cut*=near*(.26+.71*smoothstep(.36,.74,vnoise2(p*5.16)));
	// Rubber. Straight runs up the vehicle lanes, and arcs where tugs swing round the pads.
	float rub=0.;
	float gap=.35+.65*vnoise2(vec2(p.x*1.7,p.y*.09));
	float fine=.55+.45*vnoise2(p*vec2(9.,.7));
	float axle=abs(p.x)+.31*(gap-.61);
	float lanes=min(abs(abs(axle-44.)-1.25),abs(abs(p.x+52.)-1.25));
	rub+=(1.-smoothstep(.108,.36,lanes))*gap*fine;
	// The tyre arcs, hatched rings and oil fields all fit inside a single
	// 176 x 120 m bay. Project onto its centre once instead of visiting all six.
	float row=clamp(floor((p.y-230.)/120.),0.,2.);
	float side=step(0.,p.x);
	float bay_id=row+3.*side;
	vec2 centre=vec2(mix(-88.,88.,side),290.+120.*row);
	vec2 offset=p-centre;
	float radius=length(offset);
	float angle=atan(offset.y,offset.x+1e-5);
	// The tractors peel off towards the shoulders of the ring. Align
	// the twin wakes with the 2.5 m wheel track, not the safety paint.
	vec2 approach=vec2(abs(p.x),abs(offset.y));
	float slip=path_distance(approach,vec2(44.,59.),vec2(73.,32.));
	float tyres=abs(slip-1.25);
	float bend=smoothstep(44.,53.,approach.x)*(1.-smoothstep(65.,74.,approach.x));
	float wake=(1.-smoothstep(.105,.32+px,tyres))*bend;
	float tread_gap=cover(abs(tyres-.072),.016,px);
	float travel=dot(approach-vec2(44.,59.),vec2(.732,-.681));
	float blocks=cover(mod(travel+.45*tyres,.198)-.099,.019,px);
	float pickup=(1.-.57*tread_gap-.36*blocks)*(.25+.46*gap+.35*fine);
	rub=max(rub,wake*pickup);
	if(radius>30. && radius<39.){
		float w=34.6+1.6*sin(angle*2.+bay_id*2.1)+.8*sin(angle*5.+bay_id);
		float on=smoothstep(.35,.7,vnoise2(vec2(angle*1.9+bay_id*7.,1.3)));
		rub+=(1.-smoothstep(.10,.32,abs(abs(radius-w)-1.1)))*on*(.5+.5*vnoise2(vec2(angle*60.,radius*3.)))*.8;
	}
	vec2 turn=offset-vec2(mix(30.,-30.,side),24.);
	float tow=abs(length(turn)-19.);
	if(tow<1.4){
		rub+=(1.-smoothstep(.08,.28,abs(tow-1.)))*smoothstep(.45,.75,vnoise2(vec2(atan(turn.y,turn.x)*2.3,bay_id)))*.6;
	}
	rub=clamp(rub,0.,1.)*mid;
	// Oil and coolant: heavy under the pads, a drip trail along the tow routes, odd spots anywhere.
	float under=1.-smoothstep(5.,27.,length(offset*vec2(1.25,.8)));
	float blot=fbm2(p*.23+3.,3);
	// A replacement plate has cooler steel and cleaner edges. The hotter
	// heat-affected zone runs along the weld, stopping at anchor sockets.
	float repair=smoothstep(.837,.918,tone);
	float weld=cover(edge-.133,.029,px)*near*(1.-dog)*(.53+.47*fine);
	float temper=oxidised*(1.-.7*repair)*smoothstep(.28,.69,blot+.15*gap);
	c*=mix(vec3(1.),vec3(.81,.93,1.032),repair);
	c=mix(c,vec3(.141,.083,.042),.48*temper);
	c=mix(c,vec3(.192,.207,.209),weld*(.39+.57*repair));
	r+=.134*temper-.102*repair-.072*weld;
	float oil=smoothstep(.62-.16*under,.80-.16*under,blot)*(.35+.65*under);
	vec2 dc=floor(p/.9);
	vec2 dw=fract(p/.9)-.5-(hash22(dc)-.5)*.6;
	float drip=(1.-smoothstep(.03+.09*hash12(dc+2.),.05+.09*hash12(dc+2.)+px,length(dw)*.9))*step(.80-.25*under,hash12(dc+31.))*mid*(.35+.65*max(under,1.-smoothstep(1.,4.,lanes)));
	// Grease collects along the low edge of the weld. Break the large
	// isotropic patches into capillary edges and islands of dry steel.
	float fluid=blot+.076*(fine-.68)+.044*mill+.076*oxidised;
	float wet=smoothstep(.567-.115*under,.652-.115*under,fluid);
	float sheen=mix(wet,oil, .28)*(.19+.81*under);
	oil=clamp(max(sheen,drip),0.,1.);
	// Paint. Hatching round each pad, a white edge to the vehicle lanes, and the walk to the concourse.
	float worn=smoothstep(.22,.62,fbm2(p*.9+11.,2)+.25*(1.-rub));
	float chip=mix(1.,smoothstep(.30,.42,vnoise2(p*7.3)),near*.7);
	vec3 ink=vec3(.52,.36,.05);
	float band=cover(radius-31.6,.75,px);
	float hatch=smoothstep(.5-px*.5,.5+px*.5,abs(fract(angle*(83./6.2831853)+radius/2.4)-.5)*2.);
	float paint=band*hatch;
	// Carry the pedestrian guide round the outside of the 32 m safety ring
	// to the aft ramp. One distance drives both painted edges and marker lamps.
	float lane=path_distance(p,vec2(0.,217.),vec2(3.,262.));
	lane=min(lane,path_distance(p,vec2(3.,262.),vec2(22.,316.)));
	lane=min(lane,path_distance(p,vec2(22.,316.),vec2(60.,383.)));
	lane=min(lane,path_distance(p,vec2(53.,371.),vec2(53.,474.)));
	lane=min(lane,path_distance(p,vec2(53.,474.),vec2(47.,480.)));
	float walk_in=1.-smoothstep(1.45,1.45+px,lane);
	// Feet polish a wider band than tyres but leave a matte margin
	// near the paint. Track scuffs across the hot strip stay legible.
	float buff=walk_in*smoothstep(.15,.76,blot+.31*gap);
	c*=1.+.22*buff;
	rub*=1.-.81*walk_in;
	float rim=cover(lane-1.573,.123,px);
	r-=.056*walk_in*(.49+.51*fine);
	float route=1.-smoothstep(1.88,2.47+px,lane);
	float studs=cover(lane-1.557,.073,px)*cover(mod(p.y,6.)-3.,.594,px);
	float edge_mark=cover(lane-1.827,.044,px)*route;
	float edge_lane=max(cover(p.x+40.6,.10,px),cover(p.x+55.6,.10,px))*step(228.,p.y)*step(p.y,640.);
	paint*=worn*chip;
	c=mix(c,ink,paint*.85*(1.-pad));
	float white=max(rim,edge_lane)*worn*chip+walk_in*.082*chip;
	c=mix(c,vec3(.44,.47,.48),clamp(white,0.,1.)*.8*(1.-pad));
	float painted=clamp(max(max(paint,white),edge_mark*chip),0.,1.)*(1.-pad);
	r=mix(r,.564,painted);
	m=mix(m,.018,painted);
	if(studs>0. && pad<.5 && px<.13){
		vec2 at_stud=vec2(mod(p.y,6.)-3.,lane-1.557);
		vec2 lens=relay_diffuser(at_stud,vec2(.594,.073),vec2(px*.71),clamp(dot(NORMAL,VIEW),0.,1.));
		c=mix(c,vec3(.035,.062,.079),studs*(.56+.36*lens.y));
		r=mix(r,.246+.237*lens.y,studs);
		studs*=lens.x;
	}
	// Dirt settles in the seams; feet and wheels keep the open plate clean.
	float dirt=grime*(.45*smoothstep(.4,.75,fbm2(p*.13+31.,2))+.4*exp(-edge*7.)*near);
	c*=1.-dirt*.7;
	c*=1.-.62*seam*min(groove*.6,1.);
	float bare=clamp(cut,0.,1.)*(1.-.69*painted);
	c*=vec3(1.)-vec3(.077,.215,.28)*oxidised*blot*(1.-painted);
	c=mix(c,vec3(.238,.241,.239),bare*.57);
	r=mix(r,.285,bare);
	m=mix(m*(1.-.79*dirt),.94,bare);
	c=mix(c,vec3(.016),rub*.72);
	r=mix(r,.748,rub*.86);
	m*=1.-.97*rub;
	// A thin transparent film retains some of the substrate contrast.
	c=mix(c,c*vec3(.387,.371,.336)+vec3(.003,.003,.002),oil);
	r=mix(r,.165+.047*blot,oil*.91);
	m=mix(m,.116,oil);
	c=mix(c,vec3(.20,.205,.21),ring*.65);
	c*=1.-hole*.86;
	c=mix(c,vec3(.098,.113,.126),socket_key*.92);
	m=mix(m,.9,max(ring,socket_key));
	r=mix(r,.31,max(ring,socket_key));
	// Warm safety paint over a darker, brushed steel runway drain. A coarser
	// outer lip survives after the individually recessed slots become subpixel.
	float strip=abs(abs(p.x)-37.75);
	float drain=cover(strip,.56,px)*mid;
	float slots=cover(strip,.415,px)*cover(mod(p.y,.24)-.12,.064,px)*near;
	float lip=cover(strip-.5,.038,px)*mid;
	float track=cover(radius-29.84,.155,px)+cover(radius-27.5,.59,px);
	float landed=1.-smoothstep(0.,1.8,berth_pose.y);
	float shade=0.;
	float running_lights=0.;
	if(pad>.5){
		// Mounting groove behind the actual lamp rings and four fixed clamp bases.
		track+=cover(radius-24.,.24,px)+cover(radius-16.,.24,px)+cover(radius-8.,.24,px);
		if(long_berth){
			float ship=ship_shadow(offset,px);
			float rig=rig_shadow(offset,px);
			shade=ship+rig*(1.-ship);
		}
	}
	// Wheel, tow bar and undercarriage visibility in each tractor's frame.
	for(int i=0;i<6;i++){
		vec2 d=p-tractors[i].xy;
		if(dot(d,d)<225.){
			vec2 axis=tractors[i].zw;
			vec2 chassis=vec2(dot(d,axis),dot(d,vec2(-axis.y,axis.x)));
			vec2 local=abs(chassis);
			float gap_to_tyre=abs(local.x-1.25);
			float tail=smoothstep(-2.2,-.85,chassis.y)*(1.-smoothstep(3.,14.,chassis.y));
			float tread=cover(gap_to_tyre,.17,px)*(1.-.57*cover(gap_to_tyre-.061,.018,px));
			float imprint=tread*tail*mid*(.48+.49*fine);
			c=mix(c,vec3(.014,.013,.012),imprint*.8);
			r=mix(r,.731,imprint);
			m*=1.-.84*imprint;
			if(dot(d,d)>=27.) continue;
			// Small spill from the two always-on running lamps. Switchable
			// work lights are a separate spot and still belong to BayOps.
			vec2 light_distance=vec2((local.x-.854)*1.28,chassis.y+2.592);
			running_lights+=exp(-dot(light_distance,light_distance)*.98);
			float tug=footprint(chassis/8.+.5,vec2(512.,1792.),vec2(512.,256.),clamp(log2(px*36.),0.,3.));
			shade=max(shade,1.22*tug);
		}
	}
	vec3 berth_light=vec3(0.);
	if(long_berth){
		berth_finish(offset,px,near,mid,worn*chip,fine,c,r,m,painted,track,slots,lip,berth_light);
		lip=min(lip,1.);
		slots=min(slots,1.);
	}
	track=clamp(track,0.,1.)*mid;
	shade=clamp(shade,0.,.97);
	c=mix(c,vec3(.039,.051,.067),max(drain,track)*.81);
	c=mix(c,vec3(.27,.245,.187),lip*.9);
	c*=1.-slots*.88;
	r=mix(r,.46,max(drain,track)*.66);
	r=mix(r,.72,slots);
	// Scuffed collars and dark sealant below the dressed plate edge.
	// Keep these below the applied inks and the grilles.
	float exposed=(1.-painted)*(1.-rub)*(1.-oil)*(1.-max(drain,track))*near;
	float seat=cover(socket_r-.161,.023,px)*exposed;
	float land=cover(socket_r-.132,.006,px)*exposed;
	float polish=clamp((.24+.59*buff+.32*pad+.22*roll)*(1.-oxidised),0.,1.)*exposed;
	float margin=(1.-smoothstep(.056,.111+px,edge))*exposed;
	float tool=cover(edge-.064,.007,px)*exposed;
	float reveal=cover(edge-.102,.009,px)*exposed;
	float cut_edge=clamp(land+.91*tool+.37*shoulder*exposed,0.,1.);
	c*=1.-.52*seat-.295*margin-.55*reveal;
	c*=mix(vec3(1.),mix(vec3(.79,.844,.884),vec3(1.11,1.04,.956),tone),exposed);
	c*=1.+.182*mill*exposed;
	c=mix(c,vec3(.25,.254,.243),cut_edge);
	r+=exposed*(.118*mill+.058*(tone-.5))+.125*(seat+reveal)-.088*polish;
	r=mix(r,.267+.049*mill,cut_edge);
	m=mix(m,.904,cut_edge);
	// Cast non-slip strips flank the pedestrian line. Rounded ribs catch
	// the strip lights, while plain worn steel is visible in the middle.
	float runner=cover(lane-1.25,.162,px)*(1.-pad)*near*(1.-edge_mark);
	float rib=cover(mod(p.y+.113*p.x,.111)-.0555,.024,px)*runner;
	c=mix(c,vec3(.021,.026,.031)*(.81+.43*fine),runner*.87);
	c+=vec3(.064,.066,.067)*rib;
	m=mix(m,.064,runner);
	r=mix(r,.668-.126*rib,runner);
	c*=1.-shade*.62;
	c=mix(c,vec3(.64,.319,.056),edge_mark*chip*(1.-shade));
	// A shadow blocks light but does not turn the coated steel matte.
	r+=mix(.17,.028,pad*landed)*shade;
	// Abraded titanium plates. The rubber tyre deposits, paint and oil
	// remain over the brushed grain, preserving the landing signals.
	vec3 rolled=mill_cut(p.yx*vec2(.219,.55),hash22(id+38.4));
	float coating=near*(1.-.92*oil)*(1.-.84*rub)*(1.-.83*painted)*(1.-.78*slots);
	float grain_height=mill_finish(rolled,.89*clamp(coating,0.,1.),c,r);
	ALBEDO=c;
	METALLIC=m;
	ROUGHNESS=clamp(r+dirt*.12,.08,.95);
	SPECULAR=.5;
	AO=clamp(1.-.5*seam-.6*hole-.6*slots-.88*shade,.045,1.);
	AO_LIGHT_AFFECT=.37+.54*shade;
	float h=-seam*1.2*groove*.6-hole*2.+ring*.8+socket_key*.86-clamp(cut,0.,1.)*.25;
	h+=.19*shoulder-.16*bevel-.25*dog-.43*pin+.13*weld;
	h+=lip*.84-slots*.66-.45*track;
	h+=.13*tool-.177*reveal+.18*land-.20*seat+.058*mill*exposed+.24*rib-.15*runner;
	NORMAL=bump_dd(VERTEX,NORMAL,h*near+.018*grain_height,.012);

	// Random plate offsets must not enlarge the mip footprint at seams.
	vec2 chart=p/vec2(4.,6.);
	vec2 scan_uv=chart+hash22(id);
	vec2 dx=dFdx(chart),dy=dFdy(chart);
	float response=(1.-.81*oil)*(1.-.66*rub)*(1.-.59*painted)*(1.-smoothstep(.026,.16,length(fwidth(chart))));
	float variation=textureGrad(metal_plate_02_d,scan_uv,dx,dy).g-.067;
	ALBEDO*=1.+response*clamp(variation*5.8,-.38,.39);
	NORMAL=relief_normal(VERTEX,NORMAL,chart,textureGrad(metal_plate_02_n,scan_uv,dx,dy).rg,response*(.49-.17*polish));
	float micro_r=textureGrad(metal_plate_02_r,scan_uv,dx,dy).r-.659;
	ROUGHNESS=filtered_roughness(max(mix(.215,.144,oil),ROUGHNESS+response*.62*micro_r),NORMAL);
	if(q.y>-205.08){
		vec3 ray=normalize(incident)*vec3(1.,-1.,1.);
		// Small variations in the brushed topcoat split up long streaks.
		ray.y=max(.001,ray.y+.038*(variation+.67*micro_r)*response);
		float fresnel=.056+.72*pow(1.-clamp(ray.y,0.,1.),4.);
		float visibility=(1.-.86*shade)*(1.-.72*seam)*(1.-.73*rub)*(1.-.59*slots);
		vec3 lamps=hall_return(p,ray,ROUGHNESS);
		float flight=1.-smoothstep(.19,.72,ROUGHNESS);
		EMISSION=lamps*(.153+.345*flight)*fresnel*visibility*(1.-(.45+.19*landed)*pad)*(1.-.63*painted);
		EMISSION+=vec3(.072,.051,.027)*running_lights*visibility;
		// The inset white reflectors repeat on a six-metre cadence. They
		// remain legible at eye height without a separate pass or decal.
		if(lane<3. && pad<.5){
			float spill=exp(-abs(lane-1.557)*3.84)*cover(mod(p.y,6.)-3.,1.13,px+.5);
			EMISSION+=(vec3(.21,.32,.402)*rim*chip+vec3(.72,1.39,1.86)*(studs+.077*spill)+vec3(.451,.174,.029)*edge_mark)*visibility;
		}
		// Diffuse bloom on steel beside the actual recessed pad lamps.
		if(pad>.5){
			float gap_ring=min(abs(radius-27.5),abs(radius-8.*clamp(round(radius/8.),1.,3.)));
			EMISSION+=vec3(.148,.069,.016)*exp(-gap_ring*1.8)*visibility;
			if(long_berth){
				EMISSION+=berth_light;
				vec2 edge=abs(offset)-vec2(31.19,58.99);
				EMISSION+=vec3(.31,.118,.026)*exp(-abs(max(edge.x,edge.y))*2.6)*visibility;
			}
		}
	}
}
