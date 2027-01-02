#include "res://shaders/vesper/reflected_frontage.gdshaderinc"
#include "res://shaders/vesper/motor_probe.gdshaderinc"
// Road fleet. Markings use one sheet of Rajdhani sorts shared by all models.
// The cell borders stay independent even as the paint recedes to a few pixels.
#ifndef MOTOR_GLASS
uniform sampler2D badge_atlas : filter_linear_mipmap_anisotropic, repeat_disable;

float motor_print(vec2 uv, float count, int message, float registration) {
	vec2 q=vec2(uv.x*count,1.-uv.y);
	vec2 dx=dFdx(q), dy=dFdy(q);
	float i=floor(q.x);
	float g=0.;
	if(message==0) {
		// The serial is stable across LOD swaps and rebases. Prefix and
		// both pairs of numerals are determined by the vehicle serial.
		if(i==.0)g=31.;
		else if(i==1.)g=10.+floor(23.*hash11(registration+8.1));
		else if(i==2.)g=36.;
		else g=floor(10.*hash11(registration+i*1.957));
	} else if(message==1){
		g=i<1.?29.:(i<2.?10.:(i<3.?33.:18.));
	} else if(message==2) {
		g=i<1.?31.:(i<2.?14.:(i<3.?20.:(i<4.?29.:(i<5.?24.:27.))));
	} else if(message==4) {
		// BOREAL, the refrigerated distribution contractor.
		g=i<1.?11.:(i<2.?24.:(i<3.?27.:(i<4.?14.:(i<5.?10.:21.))));
	} else if(message==5) {
		g=i<1.?15.:(i<2.?27.:(i<3.?14.:(i<4.?28.:17.)));
	} else if(message==6) {
		g=floor(10.*hash11(registration+i*1.957));
	} else {
		g=i<1.?12.:(i<2.?10.:(i<3.?27.:(i<4.?16.:24.)));
	}
	vec2 sheet=vec2(8.,5.);
	vec2 cell=vec2(mod(g,8.),floor(g/8.));
	vec2 local=vec2(fract(q.x),q.y);
	float pixel=max(.0001,max(length(dx),length(dy)));
	float keep=min(1.,.081/pixel);
	float guard=.012+pixel*keep;
	float ink=textureGrad(badge_atlas,(cell+clamp(local,guard,1.-guard))/sheet,dx*keep/sheet,dy*keep/sheet).a;
	float fade=1.-smoothstep(.11,.39,pixel);
	return ink*fade*step(.0,min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y)));
}

// Paint and vinyl follow the panel rather than floating on a door-sized
// rectangle. Measurements are metres in the uncrushed body frame.
float motor_band(float x,float half_width,float aa) {
	return 1.-smoothstep(half_width-aa,half_width+aa,abs(x));
}

vec3 motor_livery(vec3 base,vec3 p,vec3 n,int m,float order,float px){
	float aa=max(.0006,px*.78);
	float contract=hash11(order+2.35);
	vec3 soot=vec3(.008,.013,.018);
	vec3 ivory=vec3(.76,.714,.553);
	if(m==9 && n.y>.55 && p.z< -1.08){
		float band=abs(p.x)-.212;
		float race=max(motor_band(band,.137,aa),motor_band(abs(band)-.16,.007,aa));
		base=mix(base,soot,race*.88*smoothstep(.1,.41,contract));
	}
	if(abs(n.x)<.5 || abs(p.x)<.551)return base;
	float span=p.z;
	float u=-span*sign(p.x);
	float y=p.y;
	float flank=smoothstep(.52,.84,abs(n.x));
	vec3 marked=base;
	if(m==0){
		float stripe=motor_band(y-.595,.055,aa)*motor_band(span,.98,aa);
		float squares=mod(floor((span+.043)/.055)+floor((y-.54)/.055),2.);
		marked=mix(base,mix(soot,ivory,squares*.9),stripe);
		float id=motor_print(vec2((u-.506*sign(p.x))/.271,(y-.471)/.084)+.5,4.,6,order);
		marked=mix(marked,soot,id);
	} else if(m==9 || m==16 || m==7){
		float line=y-(m==9?.738:(m==16?.807:.744))-.019*span;
		float d=m==9?.029:.0042;
		float stripe=max(motor_band(line,d,aa),motor_band(line+d+.014,.0037,aa));
		float clip=1.-smoothstep(1.82,2.09,abs(span));
		marked=mix(base,m==9?soot:vec3(.61,.455,.281),clip*stripe*(m==7?.45:.85));
	} else if(m==15){
		float slash=span+y*.823;
		float flank_mark=motor_band(slash-.94,.197,aa);
		float orange=motor_band(slash-1.197,.032,aa);
		marked=mix(base,vec3(.009,.037,.082),flank_mark);
		marked=mix(marked,vec3(.97,.171,.018),orange);
		vec2 q=vec2((u-.147*sign(p.x))/.388,(y-.539)/.295);
		float number=motor_print(q*vec2(1.3,1.36)+.5,2.,6,order+7.);
		float card=motor_band(max(abs(q.x),abs(q.y)),.5,aa*3.);
		marked=mix(marked,mix(ivory,soot,number),card);
		float sponsor=motor_print(vec2((u-.147*sign(p.x))/.377,(y-.339)/.063)+.5,6.,4,.0);
		marked=mix(marked,soot,sponsor);
	} else if(m==14 || m==13 || m==2){
		float x=m==14?-.524:(m==13?-.943:-.626);
		vec2 q=vec2(u+x*sign(p.x),y-.788);
		float id=motor_print(q/vec2(.281,.081)+.5,4.,6,order);
		float lum=dot(base,vec3(.21,.72,.07));
		marked=mix(base,lum>.195?soot:ivory,id);
		if(m==14){
			float tape=motor_band(y-.547,.064,aa);
			float chevron=smoothstep(.41,.52,fract((span+.73*y)*4.56));
			marked=mix(marked,mix(ivory,vec3(.69,.076,.008),chevron),tape);
		}
	} else if(m==8 || m==17 || m==12){
		float line=y-(m==8?.691:(m==17?.551:.816));
		float secondary=1.-smoothstep(-.2,.17,line+.051*span);
		vec3 second=m==8?vec3(.031,.165,.169):(m==17?vec3(.048,.06,.078):vec3(.139,.159,.17));
		float edge=motor_band(line+.051*span,.009,aa);
		marked=mix(base,second,secondary*.76);
		marked=mix(marked,ivory,edge*.79);
		flank*=smoothstep(.22,.58,contract);
	}
	return mix(base,marked,flank*(1.-smoothstep(.014,.056,px)));
}

// Fan of dried spray behind the wheels. The radius, release angle and
// trailing edge move with each axle so a microcar and a truck age differently.
float motor_silt(vec3 p,vec3 n,vec3 wheels,float wear,float pixel){
	float track=min(abs(p.z-wheels.x),abs(p.z-wheels.y));
	float dz=p.z-(p.z<(wheels.x+wheels.y)*.5?wheels.x:wheels.y);
	float edge=abs(length(vec2(track,p.y-wheels.z))-wheels.z-.065);
	float arch=exp2(-edge*11.);
	float plume=smoothstep(.01,.42,dz)*exp2(-2.4*max(.0,dz-wheels.z));
	float spray=plume*(1.-smoothstep(.21,.7,p.y+.15*dz));
	float flank=smoothstep(.41,.8,abs(n.x));
	float shelter=1.-smoothstep(.24,.59,p.y);
	float zone=flank*(.59*arch+.76*spray)+.51*shelter;
	if(zone<.005)return .0;
	vec2 q=vec2(p.z+p.x*.65-.62*p.y,p.y)+wear*16.;
	float sediment=vnoise2(q*vec2(9.,25.));
	float spatter=vnoise2(q*vec2(157.,246.));
	float fleck=smoothstep(.51,.87,spatter+.35*(sediment-.5));
	float resolve=1.-smoothstep(.002,.012,pixel);
	return zone*wear*(.13+.41*sediment+mix(.16,fleck,resolve));
}

// Tread, moulded markings and machined rotor are sampled in the wheel's
// *rest* chart. Only the spindle rotates. Resolve the relief by distance.
vec3 motor_rubber(vec3 rest, vec3 axle, vec2 uv, float pixel, float rolling, int model_id) {
	float r=length(rest.yz);
	float turn=atan(-rest.z*sign(uv.x),rest.y)*.159154943;
	float wall=max(.035,rolling-abs(uv.x));
	float flank=(r-abs(uv.x))/wall;
	float side=smoothstep(.54,.94,abs(axle.x));
	float detail=1.-smoothstep(.0025,.011,pixel);
	float fine=1.-smoothstep(.00045,.003,pixel);
	// Four rain grooves. Each row of shoulder blocks drains out to the
	// edge on a staggered diagonal, continuing just around the corner.
	bool truck=model_id==3 || model_id==6 || model_id==14;
	float across=abs(uv.y);
	float wave=turn*(truck?28.:64.)+step(.0,uv.y)*.37;
	float pitch=wave+across*(1.42-.58*across)+.22*smoothstep(.65,.94,across);
	float lane=abs(fract(across*2.68)-.5);
	float drain=(1.-smoothstep(.066,.126,lane))*(1.-smoothstep(.61,.79,across));
	float block=1.-smoothstep(.055,truck?.17:.122,abs(fract(pitch)-.5));
	float slit=1.-smoothstep(.019,.053,abs(fract(wave-across*.31)-.5));
	float vents=mix(.48*slit,block,smoothstep(.42,.62,across));
	float tread=max(drain,vents)*(1.-side*.84)*detail*smoothstep(.76,.91,flank);

	// Moulded STRATA and the rim diameter on opposing arcs. Letters
	// share the transit type atlas and lift the rubber, without white ink.
	bool size_code=abs(turn)>.25;
	float arc=fract(turn)-.5;
	vec2 q=vec2((size_code?arc:turn)*(size_code?68.:44.)+(size_code?1.5:3.),.5-(flank-.49)*(size_code?3.6:2.66));
	vec2 dx=dFdx(q),dy=dFdy(q);
	float stamp=.0;
	if(q.x>=.0 && q.x<(size_code?3.:6.) && q.y>.0 && q.y<1. && detail>.0){
		float i=floor(q.x);
		float g=i<1.?28.:(i<2.?29.:(i<3.?27.:(i<4.?10.:(i<5.?29.:10.))));
		if(size_code){
			float inches=floor((abs(uv.x)-.011)/.0127+.5);
			g=i<1.?27.:(i<2.?floor(inches*.1):mod(inches,10.));
		}
		vec2 sheet=vec2(8.,5.);
		vec2 cell=vec2(mod(g,8.),floor(g/8.));
		float scale_uv=min(1.,.082/max(.001,max(length(dx),length(dy))));
		stamp=textureGrad(badge_atlas,(cell+clamp(fract(q),vec2(.085),vec2(.915)))/sheet,dx*scale_uv/sheet,dy*scale_uv/sheet).a;
	}
	float edge=min(abs(flank-.687),abs(flank-.25))*wall;
	float bead=1.-smoothstep(.0004,.0022+.26*pixel,edge);
	float hatch=cos(6.2831853*turn*276.)*smoothstep(.688,.718,flank)*(1.-smoothstep(.75,.78,flank));
	float emboss=(.85*stamp+.51*bead+.13*hatch*fine)*side*detail;
	float grain=(vnoise2(rest.yz*192.)-.5)*detail;
	float chalk=(vnoise2(rest.yz*32.)-.5)*(.23+.17*side);
	float seat=.53+.47*smoothstep(.006,.023,r-abs(uv.x));
	// Road grit clings to the seam below the rolled shoulder. The narrow
	// wet edge faces the street, so its glint stays upright during a turn.
	float outer=(flank-.783)*wall;
	float edge_fade=1.-smoothstep(.003,.018,pixel);
	float lip=(1.-smoothstep(.001,.0048+.42*pixel,abs(outer)))*edge_fade;
	float scuff=smoothstep(.39,.64,flank)*(1.-smoothstep(.72,.82,flank))*side;
	float speck=smoothstep(.65,.89,vnoise2(rest.yz*127.))*detail*scuff;
	float sheen=(.21+1.07*lip)*smoothstep(.63,.764,flank)*(1.-smoothstep(.826,.935,flank));
	float glint=.67+.71*abs(rest.x)+.42*chalk;
	float wet=planet_weather.y*(.093+.058*(1.-side)+.055*lip);
	float base=.96+emboss-.89*tread+.57*grain+chalk+sheen*glint+.21*scuff+2.26*speck;
	return vec3(seat*max(.12,base),.0013*emboss-.0024*tread+.00027*grain+.00038*speck,
			.157*tread-.16*emboss+.18*grain-.122*sheen-wet+.13*speck);
}

vec3 motor_disc(vec2 p, float pixel, int model_id) {
	float r=length(p);
	// A swept iron track on the commuter fleet. Only the high performance
	// packages have drilled rotors. Hole diameter stays constant in metres.
	float cut=1.-smoothstep(.0008,.0034,pixel);
	float ring=(cos(1770.*r)+.37*cos(961.*r))*cut+.38*cos(327.*r)*(1.-smoothstep(.003,.009,pixel));
	float bore=.0;
	if(model_id==1 || model_id==10 || model_id==15){
		float a=atan(p.x,p.y)*.159154943;
		vec2 hole=fract(vec2(19.*a+r*5.8,r*68.)+.5)-.5;
		float d=length(hole*vec2(.330694*r,.014706));
		bore=(1.-smoothstep(.0016,.0028+pixel*.32,d))*(1.-smoothstep(.001,.005,pixel));
	}
	return vec3(max(.065,.91+.14*ring-.78*bore),-.0019*bore+.000064*ring,.19*bore-.046*ring);
}

// Continuous light guides use physical lengths all the way around the
// corner. Resolve individual diodes only if their spacing covers pixels.
// The narrow lens return is separate from the brighter diffusing core.
vec3 motor_guide(vec3 flux,vec2 metre,vec2 half_size,float pixel,float facing,bool stop){
	vec2 dims=half_size.x>half_size.y?half_size:half_size.yx;
	vec2 pos=half_size.x>half_size.y?metre:metre.yx;
	float depth=max(.001,dims.y);
	float pitch=stop?.018:.014;
	float phase=abs(fract((pos.x+dims.x)/pitch+.5)-.5);
	float y=abs(pos.y)/depth;
	float resolve=1.-smoothstep(.18,.78,pixel/pitch);
	float band=1.-smoothstep(.35,1.14,pixel/depth);
	float bead=exp2(-28.*phase*phase-6.*y*y);
	float film=exp2(-3.46*y*y);
	float halo=exp2(-1.5*y*y);
	float guide=mix(.84,.17+.75*film+.35*halo,band);
	float bulbs=mix(.08,bead,resolve);
	float distance_to_edge=min(depth-abs(pos.y),dims.x-abs(pos.x));
	float lip=smoothstep(-.73*pixel,.23*depth+.34*pixel,distance_to_edge);
	float edge=mix(1.,.063+.937*lip,band);
	float fresnel=.64+.36*sqrt(facing);
	float i=(guide+.87*bulbs)*fresnel*edge;
	vec3 glass=mix(flux,vec3(max(flux.r,flux.b)),.163*bulbs);
	return glass*i+vec3(.113,.169,.218)*band*exp2(-98.*(y-.77)*(y-.77))*edge;
}
#endif

// Silhouettes of warm shop awnings and pools of orange street light in
// the lower doors. Project in the city's 192 m grid so rebasing cannot
// reset the reflection. The horizon rolls across curved bodywork.
vec3 motor_horizon(vec3 ray,vec3 world,vec3 local,vec3 n,float rough,float rim){
	vec2 p=mod(world.xz+96.,192.)-96.;
	bool north=abs(p.x)<abs(p.y);
	float cross_street=north?ray.x:ray.z;
	float along=north?ray.z:ray.x;
	float wall=north?p.x:p.y;
	float street=north?p.y:p.x;
	float t=(sign(cross_street)*14.-wall)/max(.043,abs(cross_street))*sign(cross_street);
	float range=clamp(t,1.1,38.);
	float z=street+along*range;
	float height=world.y+ray.y*range;
	float slot=abs(fract(z/8.)-.5)*8.;
	float facade=smoothstep(.02,.28,abs(cross_street))*(1.-smoothstep(.74,1.,rough));
	float glazing=.54+.46*smoothstep(.03,.27,slot);
	float windows=(1.-smoothstep(1.21,2.78,abs(height-2.62)))*glazing;
	float neon=exp2(-abs(height-3.87)*1.8)*glazing;
	float vertical=exp2(-slot*4.3)*(1.-smoothstep(1.06,6.,abs(height-2.31)));
	float lamps=.42+.58*sin(z*.785398+sign(cross_street)*2.);
	vec3 storefront=mix(vec3(.12,.175,.23),vec3(.33,.221,.146),.42+.28*lamps);
	// Intersect the fascia plane in world space. Fade at each tenancy edge
	// so narrow, moving highlights cannot jump directly between colours.
	float hit=(sign(cross_street)*12.33-wall)*sign(cross_street)/max(.043,abs(cross_street));
	if(hit>.0 && hit<39. && abs(cross_street)>.04 && facade>.001){
		float offset;
		float cross_hit=(north?world.x:world.z)-wall+sign(cross_street)*12.33;
		float u=(north?world.z:world.x)+along*hit;
		ivec2 index=frontage_index(north,cross_street,cross_hit,u,offset);
		if(index.y>=0){
			vec4 bay=texelFetch(sign_map,index,0);
			if(bay.z>.01 && bay.w>=0.){
				float height_delta=world.y+ray.y*hit-bay.y-.13-.125*bay.z;
				// Only the projected sign carries saturated light. Widen the
				// reflection on rough paint without washing out the door.
				float distance_y=max(.0,abs(height_delta)-.077*bay.z);
				float backlight=exp2(-distance_y/(.36+.86*rough));
				float coverage=(1.-smoothstep(.31,.54,abs(offset-bay.x)/bay.z))
					*(1.-smoothstep(29.,39.,hit))*(1.-smoothstep(.24,.73,rough));
				vec3 ink=texelFetch(sign_map,index+ivec2(0,1),0).rgb;
				coverage*=smoothstep(.0,3.,abs(street)-abs(wall));
				storefront=mix(storefront,shop_spill(ink)*(.63+.28*backlight),coverage*(.29+.68*backlight));
				neon=mix(neon,backlight,coverage);
			}
		}
	}
	float run=abs(fract((street+along*6.)/16.)-.5)*16.;
	float orange=exp2(-run*.64);
	float lower=1.-smoothstep(.23,1.12,local.y);
	float side=smoothstep(.21,.92,abs(n.x));
	float pool=smoothstep(-.63,-.31,ray.y)*(1.-smoothstep(-.28,.034,ray.y))+.35;
	// Broad cool skylight and a finer return off the illuminated fascia.
	// Both slide in reflection space as the panel and view rotate, so one
	// light describes the bonnet, shoulder and roof with different widths.
	float blur=.018+.1*rough;
	float tilt=.024*along+.037*sin((street+along*4.)*.392699);
	float opening=ray.y-.46-tilt;
	float gradient=exp2(-opening*opening/(.041+blur));
	float trim=exp2(-abs(opening-.11)/blur);
	float horizon=exp2(-abs(ray.y-.058-tilt)/(.024+blur));
	float broad=exp2(-abs(ray.y+.19-tilt)/(.061+blur));
	float width=1.-smoothstep(.26,.61,rough);
	// Narrow suspended fixtures above a shop window occupy far fewer
	// pixels in a probe than in a reflection at grazing incidence. Recover
	// their cores using the same facade intersection and tenancy pitch.
	float bay=fract(z*.125);
	float mullion=abs(fract(z*.5)-.5);
	float core=exp2(-abs(height-5.83)/(.112+.61*rough));
	float upper=exp2(-abs(height-9.18)/(.17+.76*rough));
	float span=(1.-smoothstep(.273,.412,abs(bay-.5)))*(.34+.66*smoothstep(.048,.148,mullion));
	float overhead=span*facade*width*smoothstep(.06,.24,ray.y)*(1.-smoothstep(1.,4.,world.y));
	overhead*=smoothstep(.0,5.,abs(street)-abs(wall))*(1.-smoothstep(18.,31.,range));
	vec3 ceiling=mix(vec3(1.,.631,.329),vec3(.73,.89,1.),.5+.5*sin(floor(z*.125)*6.02138));
	ceiling*=overhead*(core*3.8+upper*2.1);
#ifdef MOTOR_GLASS
	ceiling*=.38;
#endif
	vec3 skylight=vec3(.199,.362,.488)*(.29*gradient+.68*trim);
	vec3 rail=vec3(.609,.324,.152)*(.4*horizon+.096*broad);
	return storefront*(.19*windows+.58*neon+.36*vertical)*facade*(.31+.67*rim)
		+vec3(.211,.072,.025)*pool*lower*side*(.095+.69*orange)
		+(skylight+rail)*(.36+.44*rim)*width+ceiling;
}

#ifndef MOTOR_GLASS
// Anti-aliased hexagonal grille with a dark cavity, and a satin twill weave.
float motor_grille(vec2 uv,float pixel) {
	vec2 pitch=vec2(1.73205,1.);
	vec2 q=uv/.021;
	vec2 a=mod(q,pitch)-pitch*.5;
	vec2 b=mod(q+pitch*.5,pitch)-pitch*.5;
	vec2 p=abs(dot(a,a)<dot(b,b)?a:b);
	float line=max(p.y,dot(p,vec2(.866025,.5)));
	float blur=min(.17,.017+pixel*19.);
	return mix(.21,smoothstep(.417-blur,.47+blur,line),1.-smoothstep(.003,.016,pixel));
}

float motor_twill(vec2 uv,float pixel) {
	vec2 cell=mat2(vec2(.81,.585),vec2(-.585,.81))*uv*287.;
	float course=step(2.,mod(floor(cell.x)+floor(cell.y),4.));
	float light=mix(.76,1.24,course)*(.54+.46*sin(fract(mix(cell.x,cell.y,course))*3.14159));
	return mix(.85,light,1.-smoothstep(.00042,.0023,pixel));
}
#endif
