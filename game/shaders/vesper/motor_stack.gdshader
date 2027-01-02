shader_type spatial;
#include "res://shaders/planet_weather.gdshaderinc"
#include "res://shaders/emitter.gdshaderinc"
uniform sampler2D tar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D binder : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform sampler2D mill : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rolled : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D formwork : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Mainline lane pitches, centre to stripe, stripe half-width.
uniform vec4 lane_section;
varying vec3 obj;
varying vec3 n;
varying flat vec4 finish;
float line(float x,float width,float aa){
	return 1.-smoothstep(width-aa,width+aa,abs(x));
}
float phase(float x,float spacing){
	return mod(x+spacing*.5,spacing)-spacing*.5;
}
// Stripe and kerb distances are measured on the asphalt normal to traffic.
// Keep all metalwork on the wet strip outside the paint and fade slots
// before their spacing falls below a pixel.
vec3 runoff(vec3 road,float edge,float kerb,float t,float grime,float grain,float aa,float closed,inout float roughness){
	float strip=smoothstep(.07-aa,.12+aa,edge)*closed;
	float toe=kerb-.331;
	float joint=line(toe-.19,.012,aa);
	float lip=1.-smoothstep(.015,.19,toe);
	float scale=1.-smoothstep(.017,.08,aa);
	float salt=.53*grain+.47*grime;
	vec3 verge=road*(.74+salt*.33)+vec3(.024,.014,.006)*lip*salt;
	verge*=1.-.26*joint*scale-.27*lip;
	float d=phase(t-5.35,12.);
	float grate=line(d,.472,aa)*line(toe-.105,.084,aa)*scale;
	float slots=line(phase(d,.072),.018,aa)*line(toe-.105,.067,aa);
	verge=mix(verge,mix(vec3(.10,.113,.117)*(.5+salt),vec3(.009,.012,.013),slots),grate);
	roughness=mix(roughness,mix(.47-.26*lip,.32,grate)+.14*(grain-.5),strip);
	return mix(road,verge,strip);
}
// Radial occlusion, zinc washer and hex flats. Filter each physical size
// separately so bolt lines fade before they become subpixel sparkles.
vec3 bridge_fastener(vec3 base,vec2 q,float px,float age){
	float crisp=1.-smoothstep(.021,.086,px);
	float d=length(q);
	vec2 a=abs(q);
	float hex=max(a.y,dot(a,vec2(.866025,.5)));
	float stain=exp2(-d*14.)*age;
	float shadow=line(length(q-vec2(.008,-.012)),.046,px);
	float washer=line(d,.043,px);
	float nut=line(hex,.023,px);
	float rim=line(d-.038,.005,px);
	vec3 result=mix(base,vec3(.159,.076,.033),stain);
	result*=1.-.62*shadow;
	result=mix(result,vec3(.151,.164,.166)+.178*rim,washer);
	result=mix(result,vec3(.246,.251,.234)*(1.+q.y*13.)*(1.-age*.21),nut);
	return mix(base,result,crisp);
}
void vertex(){
	obj=VERTEX;
	n=NORMAL;
	finish=CUSTOM0;
	vec3 pole=abs(n.y)>.91?vec3(.0,.0,-1.):vec3(.0,1.,.0);
	TANGENT=normalize(cross(pole,n));
	BINORMAL=cross(n,TANGENT);
}
void fragment(){
	int part=int(round(finish.w*32.));
	float px=max(.0005,.49*length(fwidth(obj)));
	float near_detail=1.-smoothstep(.028,.2,px);
	vec3 metal=pow(COLOR.rgb,vec3(2.2));
	vec2 chart=abs(n.y)>.91?obj.xz:vec2(abs(n.x)>abs(n.z)?-obj.z*sign(n.x):obj.x*sign(n.z),obj.y);
	// Channel and web charts run along the whole alignment. Casting
	// charts on rectangular sections are measured from the street.
	if((part>=3 && part<=6) || part==9 || part==10){chart=UV;}
	if(part==7 && COLOR.a<.04){chart.x=UV.x;}
	float patina=texture(wear,chart*.38).r;
	float rough=finish.x+.21*(patina-.56);
	float alloy=finish.y;
	vec3 color=metal*(.63+.62*patina);
	vec3 light=vec3(.0);
	float occ=1.;
	RADIANCE=vec4(.0);
	NORMAL_MAP=vec3(.5,.5,1.);
	NORMAL_MAP_DEPTH=.0;
	if(part>=27 && part<=29){
		// A directional deck has its own longitudinal chart. Positive x
		// always points to the outside, even on a westbound exit.
		bool bend=part==29;
		float x=UV.x;
		float t=UV.y;
		float halfspan=UV2.x;
		float aa=max(.004,.53*length(fwidth(UV)));
		float pitch=part==27?lane_section.x:lane_section.y;
		float road_x=bend?x:x+UV2.y;
		float span=bend?.0:(part==27?pitch:pitch*.5);
		float edge=abs(road_x)-span-lane_section.z;
		float lateral=bend?x:phase(road_x+(part==28?pitch*.5:.0),pitch);
		float dist=finish.x>.5?192.-t:t;
		float throat=max(1.,finish.y*64.);
		float fork=(!bend && finish.x>.15)?1.-smoothstep(throat*.66,throat,dist):.0;
		float far_edge=bend?1.-smoothstep(.0,.08,UV2.y+halfspan):1.;
		float fade=1.-smoothstep(.09,.36,px);
		vec2 base=UV*vec2(.247,.236);
		float grain=texture(binder,base).r;
		float wear_mask=smoothstep(.24,.75,grain+.164*patina);
		float wet=smoothstep(.26,.78,texture(binder,base*.192).r+.19*grain-.108)*planet_weather.y;
		float tread=line(abs(lateral+.036*sin(.318*t))-.84,.218,.21+aa);
		float shoulder=halfspan-abs(x);
		color=texture(tar,base).rgb*(.89+.25*grain-.23*tread-.21*wet);
		float dash=line(phase(t-3.,12.),2.04,aa);
		float divide=bend?.0:line(abs(road_x)-(part==27?pitch*.5:.0),.088,aa)*dash;
		float stripe=line(edge,lane_section.w,aa);
		float inner=road_x<.0?stripe*far_edge:.0;
		float outer=road_x>.0?stripe*mix(1.,line(phase(dist,4.),1.13,aa),fork):.0;
		float enclosed=road_x<.0?far_edge:1.-fork;
		float arrow_y=phase(t-37.,96.);
		float head=line(arrow_y+1.43*abs(lateral)-1.11,.179,aa*1.55)*line(lateral,.79,aa);
		float stem=line(lateral,.123,aa)*line(arrow_y+.77,1.34,aa);
		float arrow=max(head,stem)*far_edge;
		if(!bend && finish.z>.5 && road_x>span-pitch*.5 && t>106.){
			float arm=line(arrow_y-1.36*lateral+1.53,.166,aa*1.5)*line(lateral-.58,.60,aa);
			float tip=line(lateral-1.17,.104,aa)*line(arrow_y+.32,.41,aa);
			tip=max(tip,line(arrow_y-.02,.114,aa)*line(lateral-.9,.34,aa));
			arrow=max(arrow,max(arm,tip));
		}
		arrow*=1.-smoothstep(-.3,.0,edge);
		rough=clamp(.31+.204*(grain-.67)-.061*tread-.116*wet+.18*(1.-planet_weather.y),.155,.64);
		color=runoff(color,edge,shoulder,t,patina,grain,aa,enclosed,rough);
		float paint=fade*(.36+.47*wear_mask+.08*patina);
		// Retain the outside line through the emergency recess. Diagonal
		// diagonal bars mark only the downstream, narrowing portion.
		if(part==27 && halfspan>6.26 && road_x>.0){
			float end_zone=smoothstep(122.,127.,t)*(1.-smoothstep(166.,171.,t));
			float reserve=smoothstep(.24,.36,edge)*smoothstep(.6,.74,shoulder);
			float hatch=line(phase(t+edge*1.07,3.25),.175,aa*1.45);
			color=mix(color,vec3(.86,.79,.6),end_zone*reserve*hatch*paint);
		}
		float white=max(max(outer,divide),arrow);
		color=mix(color,vec3(.82,.85,.84),paint*white);
		color=mix(color,bend?vec3(.82,.85,.84):vec3(.99,.54,.095),paint*inner);
		if(bend){
			float mouth=smoothstep(.01,.13,UV2.y+halfspan)*(1.-smoothstep(-1.96,-1.36,UV2.y));
			float zone=mouth*(1.-smoothstep(-1.78-aa,-1.78+aa,x));
			color=mix(color,vec3(.98,.68,.27),line(phase(t+x*1.54,2.1),.26,aa)*zone*paint);
		}
		float joint=line(phase(t,32.),.081,aa);
		float teeth=line(phase(x,.18),.032,aa)*near_detail;
		color=mix(color,vec3(.024,.03,.041)+.111*teeth,joint*fade);
		occ=1.-.48*enclosed*(1.-smoothstep(.21,.96,shoulder));
		color*=occ;
		float stud=line(phase(t-2.,8.),.069,aa)*line(edge-.163,.045,aa)*enclosed;
		float lamp_t=t-phase(t-20.,32.);
		float lum=exp2(-.064*pow(abs(t-lamp_t),2.)-.145*pow(abs(x-halfspan+1.72),2.));
		float alignment=finish.y*640.;
		if(bend && (min(lamp_t,alignment-lamp_t)<36. || (alignment>400. && lamp_t<362.))){lum=.0;}
		light=vec3(.084,.061,.036)*lum*(grain+.43)*(1.-fork)+vec3(.64,.46,.26)*stud*fade;
		alloy=.0;
		NORMAL_MAP=texture(grit,base).rgb;
		NORMAL_MAP_DEPTH=.324-.083*tread-.137*wet;
		float sky=smoothstep(.14,.62,dot(VIEW,NORMAL));
		RADIANCE=vec4(vec3(.036,.055,.071)*(.64+.58*grain),.86*(1.-sky));
		CLEARCOAT=(.43+.18*tread+.31*wet)*sky*planet_weather.y;
		CLEARCOAT_ROUGHNESS=.254-.067*wet;
	}else if(part==25 || part==26){
		bool ramp=part==25;
		float x=UV.x;
		float t=UV.y;
		float across=abs(x);
		float a=max(.005,.53*length(fwidth(UV)));
		vec2 sub=UV*vec2(.247,.236);
		float level=texture(binder,sub).r;
		float film=smoothstep(.28,.75,texture(binder,sub*.192).r+.23*(level-.56))*planet_weather.y;
		alloy=.0;
		float lane=ramp?0.:2.2;
		float wheel=abs(across-lane+.029*sin(t*.73))-.82;
		float track=line(wheel,.194,.28+a);
		color=texture(tar,sub).rgb*(.75+.18*level-.19*track);
		float age=.23+.59*smoothstep(.19,.8,level)+.105*patina;
		float boundary=across-lane-lane_section.z;
		float bar=line(boundary,lane_section.w,a);
		float enclosed=(ramp && x<.0)?1.-smoothstep(.01,.15,UV2.x+UV2.y):1.;
		if(ramp && (x<.0 || x<UV2.y+.18))bar*=1.-smoothstep(-2.61,-2.48,UV2.y);
		float gore=.0;
		float hatching=.0;
		// The first and last ramp vertices are coincident with the through
		// lane. UV2.y follows the *trimmed* inside edge, including short
		// tangents and mirrored exit ramps. Keep paint clear of the tyre path.
		if(!ramp && x>.0 && finish.x>.1){
			float open_at=finish.x>.6?192.-t:t;
			float aperture=finish.y<.2?24.:(finish.y>.6?78.:42.);
			float progress=smoothstep(.24,.94,open_at/aperture);
			float split=1.-smoothstep(aperture-4.,aperture,open_at);
			float stripe=line(phase(open_at,4.),1.21,a);
			enclosed=1.-split;
			bar*=mix(1.,max(progress,stripe),split);
			float edge=lane+lane_section.z+.12+.45*(1.-progress);
			float end=UV2.x-.03;
			gore=smoothstep(edge-a,edge+a,x)*(1.-smoothstep(end-a,end+a,x))*progress*split;
			hatching=gore*max(line(phase(open_at+1.13*x,2.44),.253,1.4*a),line(x-edge,.122,a));
		}else if(ramp){
			float slice=smoothstep(-2.62,-2.48,UV2.y)*(1.-smoothstep(-1.75,-1.12,UV2.y));
			gore=slice*(1.-smoothstep(-1.78-a,-1.78+a,x));
			hatching=gore*max(line(phase(t+1.13*x,2.44),.253,1.4*a),line(x+1.85,.08,a));
		}
		float centre=ramp?0.:line(across-.153,.069,a);
		float forward=ramp?1.:sign(x);
		vec2 q=vec2(across-lane,phase(t*forward,48.));
		float arrow=line(q.y+abs(q.x)*1.16-.62,.16,1.5*a)*line(q.x,.88,a);
		arrow=max(arrow,line(q.x,.124,a)*line(q.y+.7,1.21,a));
		if(ramp)arrow*=1.-smoothstep(-2.61,-2.48,UV2.y);
		float joint=line(phase(t,24.),.079,a);
		float rivet=line(abs(phase(t,24.))-.052,.026,a)*line(phase(x,.213),.027,a)*near_detail;
		float stud=line(phase(t,6.),.083,a)*line(boundary-.172,.051,a)*enclosed;
		float mask=1.-smoothstep(.08,.37,px);
		rough=clamp(.261+.226*(level-.62)-.057*track-.081*film+.21*(1.-planet_weather.y),.183,.62);
		color=runoff(color,boundary,UV2.x-across,t,patina,level,a,enclosed,rough);
		color=mix(color,vec3(.83,.86,.82),age*max(bar,arrow)*mask);
		color=mix(color,vec3(.85,.42,.033),centre*age*mask);
		color=mix(color,vec3(.127,.063,.019),.46*gore*mask);
		color=mix(color,vec3(.95,.694,.303),hatching*age*mask);
		color=mix(color,vec3(.038,.049,.062)+.203*rivet,joint*mask);
		// The global night panorama knows nothing about the towers on
		// either side. Occlude it at grazing angles, keeping the local
		// rail, traffic and gantry reflections on the water film.
		float block=(1.-smoothstep(.14,.64,dot(VIEW,NORMAL)))*.865;
		RADIANCE=vec4(vec3(.038,.056,.078)*(.64+.58*level),block);
		color*=.98-.285*film;
		occ=1.-.52*enclosed*(1.-smoothstep(.18,.88,UV2.x-across));
		color*=occ;
		float pool=exp2(-.088*pow(abs(phase(t-10.,24.)),2.)-.197*pow(abs(x+(ramp?-1.:3.12)),2.));
		if(!ramp || obj.y>30.6){light=vec3(.084,.052,.026)*pool*(.45+level);}
		light+=vec3(.71,.61,.45)*stud*.83*mask;
		// Under-rail lamps lie 0.16 m above the deck. Their short grazing
		// reflections persist as the lamps leave the edge of the screen.
		float return_ray=.169/max(.021,dot(VIEW,NORMAL));
		vec3 reflection=reflect(-VIEW,NORMAL)*(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX));
		vec3 right=abs(obj.y-36.6)<.01?vec3(1.,.0,.0):vec3(.0,.0,1.);
		float xr=x+return_ray*dot(reflection,right);
		float projected=t+return_ray*dot(reflection,cross(vec3(.0,1.,.0),right));
		float flare=exp2(-5.8*abs(abs(xr)-UV2.x+.334)-3.6*abs(phase(projected+2.,4.)));
		if(!ramp){light+=vec3(.49,.327,.184)*flare*(.4+film)*mask;}
		NORMAL_MAP=texture(grit,sub).rgb;
		NORMAL_MAP_DEPTH=.34-.11*track-.15*film;
		// The secondary lobe samples the probe separately in Forward+.
		// Crossfade to the local wet film where the skyline hides the sky.
		float sky_open=smoothstep(.16,.56,dot(VIEW,NORMAL));
		CLEARCOAT=(.46+.15*track+.36*film)*sky_open*planet_weather.y;
		CLEARCOAT_ROUGHNESS=.266-.054*film-.062*sky_open;
	}else if(part==3 || part==6 || part==7){
		// Rough cast concrete, form-tie dimples, pour joints and
		// leaching from the metalwork, all in the same metric chart.
		bool shaft=part==7;
		vec2 slab=chart*vec2(.168,.213);
		if(part==6){slab=chart*vec2(.317,.34);}
		vec3 albedo=texture(formwork,slab).rgb;
		vec3 runnel=texture(rust,chart*vec2(.372,.043)+vec2(.2,.0)).rgb;
		float mineral=smoothstep(.112,.403,runnel.r-runnel.g);
		float seams=line(phase(chart.x,shaft?1.83:4.),.014,px);
		if(shaft){seams=max(seams,line(phase(chart.y-.24,3.),.018,px));}
		float tie=length(vec2(phase(chart.x-.18,.91),phase(chart.y-.42,.75)));
		float pocket=1.-smoothstep(.016,.041+px,tie);
		float rim=line(tie-.032,.009,px);
		vec3 raw=metal*(.413+albedo*3.46)*(.53+.65*patina);
		color=mix(raw,vec3(.183,.106,.054),min(.51,.59*mineral));
		color*=1.+near_detail*(.21*rim-.63*pocket-.38*seams);
		NORMAL_MAP=texture(pores,slab).rgb;
		NORMAL_MAP_DEPTH=.59;
		rough=clamp(.55+patina*.27-.168*mineral,.39,.93);
		occ=.61+.39*smoothstep(.15,1.78,obj.y);
		if(shaft){
			// Streaks and grime build up near the pavement. The square
			// side caps carry a segmented safety paint band at eye level.
			float band=line(obj.y-1.828,.125,px);
			float black=step(.49,fract((chart.x+obj.y)*1.73));
			color=mix(color,mix(vec3(.067,.066,.051),vec3(.84,.385,.056),black),band*(.49+.31*patina));
			float seep=texture(wear,chart*vec2(.68,.063)).r;
			float soot=smoothstep(.37,.93,1.-seep)*(.29+.47*mineral);
			color=mix(color,vec3(.095,.057,.031),soot);
			occ*=1.-.54*max(.0,-n.y);
			RADIANCE=vec4(vec3(.054,.072,.091),.75*max(.0,-n.y));
			color*=occ;
		}else if(part==6 || part==3){
			float anchor=abs(phase(chart.x-2.,4.));
			float scale=texture(wear,chart*vec2(.63,.113)).r;
			float residue=exp2(-6.*anchor)*clamp(1.68-1.54*scale,.0,1.);
			float runout=1.-smoothstep(.03,.17,abs(chart.y-.085)+.11*scale);
			float dirt=clamp(residue+.46*runout+mineral*.31,.0,1.);
			color=mix(color,vec3(.115,.048,.022)*(.45+.85*patina),.69*dirt);
			// The drip returns interrupt a continuous wet band. Moisture
			// spreads downwards from the rail feet and edge-plate clamps.
			float slot=abs(phase(chart.x-.48,8.));
			float linework=texture(wear,chart*vec2(1.817,.105)).r;
			float runoff=exp2(-5.2*slot)*smoothstep(.34,.731,1.-linework+.29*mineral);
			float drip=clamp((.11+mineral*.31)*scale+.57*runoff,.0,.73);
			float patch=smoothstep(.17,.74,albedo.b*2.+.28*patina);
			float panel=fract(floor(chart.x*.25)*.618034);
			color*=vec3(.881,.907,.914)+(.22*panel+.13*patch);
			color=mix(color,vec3(.177,.103,.059)*(.42+.68*patina),drip*.73);
			color*=1.-.317*line(phase(chart.x,4.),.013,px)*near_detail;
			float base=part==3 ? .51 : .71+.29*smoothstep(.03,.39,chart.y);
			occ=base*(1.-.58*exp2(-7.*anchor-10.*abs(chart.y-.71)));
			float lens=exp2(-4.*max(.0,anchor-.153)-7.*abs(chart.y-.16));
			light+=vec3(.089,.048,.016)*lens*(.24+patina);
			color*=.32+.72*occ;
			rough-=.22*smoothstep(.44,.72,chart.y)*patina+.18*drip;
		}
	}else if(part==4 || part==5){
		// The jig encodes diaphragm pitch in signed depth. On a trimmed
		// merge there is no fixture where a full frame would have been.
		bool side=part==4;
		float pitch=UV2.y<.0 ? 16. : 8.;
		float depth=abs(UV2.y);
		float width=abs(UV2.x);
		float full=step(.0,UV2.x);
		float beam=abs(phase(chart.x+2.,pitch));
		float splice=phase(chart.x-2.,16.);
		float across=abs(chart.y);
		float lip=side?min(-chart.y-.37,chart.y+depth-.14):width-across;
		float rim=exp2(-6.3*max(.0,lip));
		float bay=floor((chart.x+2.)/pitch);
		float variation=fract(bay*.618034+floor(width*9.)*.23);
		vec2 plate=chart*vec2(.193,.289)+vec2(variation*.132,.0);
		vec3 stock=texture(mill,plate).rgb;
		vec3 aged=texture(rust,chart*vec2(.203,side?.127:.248)).rgb;
		float exposure=texture(wear,chart*vec2(.697,side?.059:.23)).r;
		float grain=smoothstep(.03,.189,dot(stock,vec3(.3,.57,.13)));
		float leak=full*exp2(-3.61*beam)*(.78+.84*(1.-exposure));
		float wet=clamp(.55*leak+.57*(1.-patina)+.25*(1.-exposure),.0,1.);
		float scar=smoothstep(.088,.342,aged.r-aged.g)*(.137+.534*wet+.217*(1.-grain));
		float anchor=full*(1.-smoothstep(.073,.545,beam));
		float oxide=clamp(scar+.267*leak+.26*rim,.0,.885);
		vec3 steel=metal*(.63+grain*1.28)*(.68+.78*patina)*(.871+.247*variation);
		vec3 rust_tone=vec3(.293,.109,.047)*(.3+1.88*aged.g+.32*grain);
		color=mix(steel,rust_tone,oxide);
		// Weld crown with a narrow toe stain. The heat line is broken
		// by exposed mill scale instead of a constant black stripe.
		float seam=phase(chart.x-2.,8.);
		float bead=line(seam,.012,px);
		float toe=line(abs(seam)-.023,.012,px);
		color*=1.+(.47*bead-.51*toe)*near_detail;
		rough=.428+.278*patina+.199*oxide-.241*wet;
		alloy=.504-.39*oxide;
		NORMAL_MAP=texture(rolled,plate).rgb;
		NORMAL_MAP_DEPTH=.58;
		occ=(1.-.61*anchor)*(1.-.62*rim);
		if(side){
			float wall=max(.1,depth-.51);
			float height=(-chart.y-.37)/wall;
			float strap=abs(abs(splice)-.41);
			float cover=(1.-smoothstep(.365,.597,abs(splice)))*step(1.4,depth)*full;
			float down=texture(wear,chart*vec2(1.27,.07)).r;
			float trail=smoothstep(.18,.71,1.-down+oxide*.34);
			float streak=trail*(.297+.57*exp2(-5.7*strap)+.35*leak)*(.79+.21*height);
			color=mix(color,rust_tone,clamp(streak,.0,.74));
			occ*=(1.-.53*cover)*(.59+.41*smoothstep(.0,.55,height));
			float lap=line(lip-.112,.033,px)*near_detail;
			color*=1.+.26*lap;
			vec2 q=vec2(phase(chart.x+.117,.418),lip-.115);
			color=bridge_fastener(color,q,px,oxide);
			// Faded inspection tab and stripes below the rain gutter.
			float patch=line(phase(chart.x+1.096,32.),.361,px)*line(chart.y+.641,.113,px);
			float stripes=line(phase(chart.x+.69*chart.y,.27),.069,px);
			color=mix(color,mix(vec3(.018,.026,.031),vec3(.77,.346,.094),stripes),
					patch*near_detail*(.67+.25*patina-.36*oxide));
			float socket=phase(chart.x+2.-pitch,3.*pitch);
			float dy=chart.y+.687;
			// Each shield casts down the damp web, widening towards the foot.
			float drop=max(.0,-dy);
			float pool=exp2(-.68*socket*socket/(.72+drop)-.91*dy*dy);
			float hood=1.-smoothstep(.0,.44,dy);
			float skim=exp2(-.19*socket*socket-.55*dy*dy);
			light+=vec3(.88,.316,.069)*(.92*pool*hood+.18*skim)
				*(.27+.59*grain+.31*wet)*(.39+.61*occ)*full;
		}else{
			// A flush underside splice crosses the sheet. Each bolt lies
			// between the actual longitudinal stiffeners and cross members.
			float channel=width>2.?exp2(-8.*abs(across-width*.181)):.0;
			float duct=exp2(-8.*abs(chart.y-width*.38-.081));
			float runner=exp2(-5.2*abs(across-width*.66));
			occ*=(1.-.69*runner*full)*(1.-.64*duct*full)*(1.-.53*channel*full);
			float band=1.-smoothstep(.311-px,.325+px,abs(splice));
			float cut=line(abs(splice)-.339,.021,px);
			color=mix(color,vec3(.173,.196,.198)*(.28+.92*grain+.27*patina),band*(1.-.69*oxide));
			color*=1.-.53*cut*near_detail;
			color=bridge_fastener(color,vec2(abs(splice)-.191,phase(chart.y,.266)),px,oxide);
			float lamp=phase(chart.x+2.-pitch,2.*pitch);
			float beam_r=max(.0,across-.77);
			float wash=exp2(-.47*lamp*lamp-.34*beam_r*beam_r);
			if(depth>1.4){
				// Indirect amber light from the louvres. Two shoulders of
				// light around the crossmember, cut off by the stiffeners.
				float cutout=.31+.69*smoothstep(.06,.47,abs(lamp));
				float spill=exp2(-.109*lamp*lamp-.146*beam_r*beam_r);
				light+=vec3(.86,.328,.086)*(wash*cutout+.206*spill)
					*(.32+.55*grain+.23*patina)*occ*full;
				float hatch=phase(chart.x+2.-.84,2.*pitch);
				float grate=max(abs(hatch),abs(chart.y+width*.34));
				occ*=1.-.68*(1.-smoothstep(.412,.695,grate))*full;
			}
			occ*=.824;
		}
		color*=.37+.85*occ;
		RADIANCE=vec4(vec3(.046,.065,.088)*(.268+.732*occ),side?.71:.921);
	}else if(part==11){
		// Bolted side splice. The four outer corners are actual hex heads.
		vec2 mm=UV2-abs(UV);
		vec2 plate=chart*.591;
		vec3 stock=texture(mill,plate).rgb;
		float oxide=texture(rust,vec2(UV.x,UV.y*.29)).r;
		float dirt=smoothstep(.124,.526,oxide+.37*(1.-patina));
		float edge=line(min(mm.x,mm.y),.028,px);
		float join=line(UV.x,.015,px);
		color=mix(metal*(.623+1.53*stock),vec3(.203,.097,.045)*(.58+patina),dirt*.72);
		color*=1.+(.43*edge-.63*join)*near_detail;
		if(UV2.x>.26 && UV2.y>.21){
			float span=max(.025,UV2.y-.093);
			float pitch=span*2./max(1.,round(span*2./.191));
			float offset=min(abs(abs(UV.x)-.295),abs(abs(UV.x)-.104));
			vec2 q=vec2(offset,phase(UV.y+span,pitch));
			color=bridge_fastener(color,q,px,dirt);
		}
		NORMAL_MAP=texture(rolled,plate).rgb;
		NORMAL_MAP_DEPTH=.436;
		rough=.381+.249*dirt;
		alloy=.594-.295*dirt;
		RADIANCE=vec4(vec3(.056,.077,.089),.79);
	}else if(part==9 || part==10){
		bool tube=part==9 && chart.y>.8;
		float seat=abs(phase(chart.x-2.,4.));
		vec2 streak=chart*vec2(.364,.619);
		vec3 stock=texture(mill,streak).rgb;
		float abrasion=smoothstep(.034,.185,stock.r);
		vec3 stained=texture(rust,chart*vec2(.407,.262)).rgb;
		float polish=tube?smoothstep(.1,.87,n.y):.0;
		float oxide=(.29+.57*exp2(-6.*seat))*(1.-polish)*smoothstep(.12,.33,stained.r-stained.g);
		color=mix(metal*(.35+.97*abrasion+.32*polish),vec3(.256,.104,.04)*(.38+.77*patina),oxide);
		occ=tube ? .81-.31*exp2(-5.*seat) : .71;
		if(part==9 && !tube){
			float return_joint=abs(phase(chart.x-.48,8.));
			occ*=1.-.61*exp2(-9.*return_joint);
			color*=1.-.36*line(phase(chart.x-.48,4.),.017,px)*near_detail;
			color=bridge_fastener(color,vec2(phase(chart.x-.044,.667),chart.y+.067),px,oxide);
		}
		color*=.58+.49*occ;
		rough=clamp(.26+.25*patina-.20*polish+.17*oxide,.17,.77);
		alloy=.61-.3*oxide;
		RADIANCE=vec4(vec3(.052,.073,.09),.83-.65*polish);
		NORMAL_MAP=texture(rolled,streak).rgb;
		NORMAL_MAP_DEPTH=.43;
	}else if(finish.z>.0){
		float angle=clamp(dot(VIEW,NORMAL),.0,1.);
		float led=.729+.271*smoothstep(.12,.88,patina);
		float seed=fract(dot(floor(obj),vec3(.19,.93,.31)));
		light=led_lens((metal+.026)*finish.z*14.7,UV,UV2,px,angle,seed)*led;
		color*=.25;
	}else{
		float grime=texture(wear,chart*vec2(.085,.31)).r;
		color*=.63+.51*grime;
		color+=vec3(.009,.013,.018)*pow(1.-max(0.,dot(VIEW,NORMAL)),4.);
		if(part==8){
			vec3 paint=texture(rust,chart*.43).rgb;
			float bloom=smoothstep(.13,.36,paint.r-paint.g);
			color=mix(color*(.76+.67*patina),vec3(.261,.089,.031)*(.32+paint.r),.39*bloom);
			if(COLOR.a>.06){
				vec2 margin=UV2-abs(UV);
				float scuff=line(min(margin.x,margin.y),.009,px);
				color=mix(color,vec3(.321,.304,.265)*(.46+patina),scuff*near_detail*.497);
			}
			rough+=.13*bloom;
			RADIANCE=vec4(vec3(.048,.076,.095),.63+.21*max(.0,-n.y));
		}
	}
	ROUGHNESS=clamp(rough,.1,.98);
	SPECULAR=finish.w>.74?.28:.5;
	METALLIC=alloy;
	AO=occ;
	AO_LIGHT_AFFECT=.48;
	ALBEDO=color;
	EMISSION=light+color*vec3(.085,.077,.073)*max(.0,-n.y)*occ;
}
