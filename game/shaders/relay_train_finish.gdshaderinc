// Coach material accents. Only line 03 assigns a lot number. Varying 'at'
// records the original stock before the door motor translates it.
uniform float train_lot=-1.;
// Signed metres from this platform's centre, and the live door opening.
uniform vec2 berth=vec2(128.,0.);

// Metric strokes resolve to their area coverage before disappearing at range.
float coach_stroke(float d,float width,float px){
	return (1.-smoothstep(width,width+px,abs(d)))*min(1.,2.*width/px);
}

// One continuous matte polycarbonate panel over a translucent print.
// The second and third mip levels approximate scattering beneath the
// ink, constrained to the same sign even at the edge of the atlas.
void route_lightbox(inout Finish f,vec2 uv,vec2 half_size,vec3 n,vec3 eye,float px){
	vec2 grid=vec2(4.,8.);
	vec2 tile=floor(uv*grid);
	float id=tile.x+4.*tile.y;
	if(id<12.||id>15.)return;
	vec2 p=fract(uv*grid);
	vec2 q=(p-.5)*2.*half_size;
	vec2 border=half_size-abs(q);
	float rim=min(border.x,border.y);
	float facing=clamp(dot(n,eye),.0,1.);
	vec2 safe=(tile+clamp(p,vec2(.022,.044),vec2(.978,.956)))/grid;
	vec3 scatter=textureLod(art,safe,1.72).rgb*.77+textureLod(art,safe,3.14).rgb*.23;
	float gasket=smoothstep(.001,.052+px,rim);
	vec2 chart=q*vec2(.57,.93)+seed;
	float scuff=texture(metal_plate_02_r,chart).r-.659;
	float wet=vnoise2(q*vec2(23.,1.63)+tile);
	float etch=clamp(scuff*1.39,-.34,.39);
	float deposit=smoothstep(.45,.78,wet)*(.2+.8*smoothstep(.63,.97,p.y));
	float grain=texture(metal_plate_02_d,chart*1.81).g-.067;
	// Diffused hot spots at each bank of backlights. The cyan route
	// strip retains the same registration as the original artwork.
	float bank=.5+.5*cos(q.x*19.71+.18*sin(q.y*9.1));
	float strip=smoothstep(.70,.78,p.y)*(1.-smoothstep(.84,.89,p.y));
	float flux=.76+.14*bank+.078*cos(q.y*13.51+bank)+.113*etch-.19*deposit;
	flux*=mix(1.,.84+.31*bank+.19*cos((p.y-.798)*62.8),strip);
	flux*=mix(.54,1.,sqrt(facing))*(.12+.88*gasket);
	f.glow=(f.glow*.88+scatter*.215)*max(.12,flux);
	f.glow+=scatter*vec3(.043,.055,.079)*gasket;
	f.albedo=(f.albedo*.76+vec3(.008,.011,.014))*(.46+.54*gasket);
	f.albedo+=vec3(.021,.022,.024)*max(0.,deposit+etch+grain);
	f.metal=.045;
	f.rough=clamp(.375+.17*deposit+.13*etch,.27,.57);
}

// Project the opening of the nearest of eight doors onto the deck.
// The penumbra grows with distance to the sill. Both end cars have a
// shorter window bay, so their doors have a different pitch.
void platform_return(inout Finish f,vec3 eye,float fade){
	vec2 p=at.xz;
	float run=max(0.,-p.y);
	float x=abs(p.x-berth.x);
	float cabin=1.-smoothstep(33.5,36.2,x);
	float dx=min(abs(abs(x-8.8)-4.152),abs(abs(x-25.1)-3.528));
	float blur=.052+.25*run;
	float aperture=berth.y*(1.-smoothstep(.82*berth.y-blur,.82*berth.y+blur,dx));
	float fall=1./(1.+run*run*1.51);
	float shadow=cabin*fall*(1.-.75*aperture);
	float wall=smoothstep(3.52,4.39,run);
	float anisotropy=vnoise2(p*vec2(12.7,3.3));
	float access=1.-.51*shadow-.48*wall;
	f.ao*=access;
	f.albedo*=.71+.29*access;
	vec3 surface=f.albedo*(1.-.74*f.metal);
	float gap=abs(fract(p.x*.5)-.5);
	float joint=(1.-smoothstep(.43,.5,gap));
	float dotline=1.-smoothstep(.01,.29,run);
	float aisle=smoothstep(.17,1.,run)*(1.-smoothstep(2.83,4.16,run));
	float slot=abs(fract(p.x/9.)-.5);
	float fixture=1.-smoothstep(.26,.5,slot);
	float sign_wash=1.-smoothstep(.13,.34,slot);
	vec3 incident=vec3(1.,.696,.428)*(.23+.53*fixture)*aisle;
	incident+=vec3(.115,.64,1.)*(dotline*joint*.75+sign_wash*wall*.77);
	incident+=vec3(.72,.84,1.)*aperture*fall*3.02;
	// Project a rough reflection towards the actual slot and visor.
	// Broaden the lobe on grippy tiles. Break it at the grout lines.
	float reflected=run*eye.y+eye.z*.053;
	float lobe=exp(-abs(reflected)/(.034+.21*run*f.rough));
	float glint=(.29+anisotropy)*mix(.087,.023,f.rough)*lobe;
	f.glow+=fade*(incident*surface*f.ao+vec3(.198,.704,1.)*joint*glint);
}

void saloon_return(inout Finish f,vec3 n,float fade){
	float z=abs(at.z);
	float y=at.y;
	if(y<.064 && y>-.034 && n.y>.62){
		float tread=1.-smoothstep(.39,.74,z);
		float hot=.65+.35*cos(at.x*4.05);
		float kick=smoothstep(.63,1.25,z);
		float sill=smoothstep(1.16,1.55,-at.z);
		float strip=1.-smoothstep(.004,.144,abs(z-.668));
		f.ao*=1.-.45*kick*(1.-sill);
		vec3 floor_light=vec3(1.,.78,.55)*tread*(.43+.53*hot);
		floor_light+=vec3(.11,.61,.96)*strip*.95;
		floor_light+=vec3(.59,.8,1.)*sill*(.2+door*1.93);
		f.glow+=floor_light*f.albedo*f.ao*fade;
	}
	if(y>2.22 && y<2.71 && z<1.31){
		// The warm perforated centre and blue side coves have distinct
		// reflectors. Keep the pocket behind each recess in shadow.
		float centre=1.-smoothstep(.131,.58,z);
		float edge=1.-smoothstep(.042,.45,abs(z-1.008));
		float metal=1.-f.metal*.68;
		float bound=1.-smoothstep(.0,.16,abs(y-2.51));
		vec3 lift=vec3(.36,.73,1.)*edge*(.22+.55*bound)+vec3(.79,.58,.39)*centre;
		f.glow+=lift*metal*f.albedo*f.ao*fade;
		f.ao*=.68+.32*max(centre,edge);
	}
	if(z>1.371){
		// Reveal and sliding kick plate receive the nearest light guide.
		float visor=1.-smoothstep(.014,.294,abs(y-2.37));
		float guide=1.-smoothstep(.02,.43,abs(y+.226));
		float panel=1.-smoothstep(.01,.187,abs(y-.315));
		float marker=panel*smoothstep(6.19,7.74,abs(at.x));
		vec3 lamp=at.x>0.?vec3(.73,.9,1.):vec3(1.,.092,.026);
		vec3 wash=vec3(.16,.69,1.)*(visor*.97+guide*.61)+marker*lamp;
		f.glow+=fade*wash*(f.albedo+.019)*f.ao;
		if(kind==29){
			f.ao*=.8+.2*smoothstep(.0,.3,y);
			f.rough=clamp(f.rough+.062,.26,.8);
		}
	}
}

void carriage_finish(inout Finish f,vec2 uv,vec2 tag,float footprint,
		inout vec2 chart,inout vec2 slopes,inout float strength,inout float height,
		vec3 n,vec3 eye){
	float px=max(.00016,footprint*.68);
	float closeup=1.-smoothstep(.003,.016,px);
	float fade=1.-smoothstep(.012,.056,px);
	if(kind==0 && abs(tag.y-998.)<.1){
		// Contract moquette. A larger broken chevron repeat is woven over
		// the coloured ground. Offsets follow the individual upholstery cuts.
		float cut=fract((at.x-uv.x)*3.71);
		vec2 weave=uv+vec2(cut,.172*cut);
		chart=weave*2.03;
		textile(chart,false,closeup,f,slopes,strength);
		float margin=tag.x-abs(uv.x);
		float field=smoothstep(.05,.062,margin)*(1.-smoothstep(.788,.813,at.y));
		vec2 grid=(weave*vec2(1.,1.16))/.108;
		vec2 key=floor(grid);
		vec2 q=fract(grid)-.5;
		float dist=q.y-.61*abs(q.x)+.13;
		float thread=coach_stroke(.108*dist,.0056,px)
			*(1.-smoothstep(.295,.391,abs(q.x)));
		float tint=hash12(key);
		float node=coach_stroke(.108*max(abs(q.x),abs(q.y-.262)),.007,px);
		float rub=smoothstep(.061,.211,margin)*(1.-smoothstep(.51,.78,at.y));
		float seam=coach_stroke(margin-.057,.0027,px);
		vec3 pick=mix(f.albedo*.34,vec3(.38,.56,.57),step(.66,tint));
		if(paint_.r>paint_.b)pick=mix(f.albedo*.43,vec3(.73,.47,.24),step(.69,tint));
		float motif=clamp(.88*thread+.69*node,0.,1.);
		f.albedo=mix(f.albedo,pick,motif*fade*field*.64);
		f.albedo*=1.+.19*rub-.37*seam;
		f.rough=clamp(f.rough-.11*rub+.07*seam,.56,.95);
		height+=.00034*motif*field*closeup-.0017*seam;
	}else if(kind==0 && (abs(tag.y-978.)<.1 || abs(tag.y-979.)<.1)){
		// Recycled rubber flecks, polished centre lane and compressed
		// ribs at the shoe of the seat. The coloured chips sit flush.
		vec2 ground=at.xz;
		float patch=vnoise2(ground*vec2(3.7,5.3));
		float granule=vnoise2(ground*149.);
		float chip=smoothstep(.68,.88,granule);
		float pore=1.-smoothstep(.09,.31,granule);
		float traffic=(1.-smoothstep(.13,.545,abs(at.z)))*(.42+.58*patch);
		float tread=coach_stroke((fract(ground.x/.031)-.5)*.031,.0028,px)*step(978.5,tag.y);
		float gasket=coach_stroke(tag.x-abs(uv.x),.005,px);
		float lip=coach_stroke(tag.x-.013-abs(uv.x),.0021,px);
		f.albedo*=.79+.39*patch+.13*traffic-(.39*pore+.32*tread)*closeup-.41*gasket+.31*lip;
		f.albedo=mix(f.albedo,vec3(.31,.355,.361),chip*closeup*.47);
		f.rough=clamp(.767+.14*(granule-.5)*closeup-.224*traffic+.051*tread,.39,.91);
		height=closeup*(.00019*granule-.0012*tread)-.0016*gasket+.00047*lip;
		f.metal=0.;
	}else if(kind==0 && abs(tag.y-980.)<.1){
		// Rounded perforations in the acoustic backing beside each lamp.
		// The mask terminates against solid webs at the brackets.
		float z=abs(uv.y);
		float end=tag.x-abs(uv.x);
		float web=smoothstep(.061,.079,end)*smoothstep(.544,.561,z)*(1.-smoothstep(.862,.879,z));
		vec2 lattice=uv*65.;
		lattice.x+=.5*mod(floor(lattice.y),2.);
		float hole=coach_stroke(length(fract(lattice)-.5)/65.,.00245,px);
		float puncture=mix(.125,hole,closeup)*web;
		float groove=coach_stroke(z-.538,.0034,px)+coach_stroke(z-.883,.0034,px);
		float bolt=coach_stroke(length(vec2(end-.038,z-.835)),.012,px);
		float shadow=1.-smoothstep(.001,.065,min(end,abs(z-.184)));
		f.albedo*=1.-.56*puncture-.52*groove-.65*bolt-.19*shadow;
		f.rough+=.113*puncture-.125*bolt;
		height-=.0011*puncture+.002*groove+.003*bolt;
	}else if(kind==0 && abs(tag.y-981.)<.1){
		// Pressed intake vanes terminate at the cross bars in their frame.
		float vane=coach_stroke(.034*(fract(uv.y/.034)-.5),.0062,px);
		float pin=coach_stroke(.188*(fract(uv.x/.188)-.5),.0042,px);
		f.albedo*=.39+.93*vane+.47*pin;
		f.rough=.47+.15*(1.-vane);
		height+=.004*vane+.003*pin;
	}else if((kind==0 || kind==29) && abs(tag.y-976.)<.1){
		// Folded skirts and sliding kick plates. UV2.x remains the motor
		// travel on door leaves, while fixed bays store their half width.
		float half_width=kind==29?.401:tag.x;
		float edge=half_width-abs(uv.x);
		float y=at.y;
		float joint=coach_stroke(edge-.052,.005,px);
		float grime_band=1.-smoothstep(.179,.426,y);
		float drip=vnoise2(at.xy*vec2(59.,3.9));
		float water=smoothstep(.36,.82,drip)*(.34+.66*grime_band);
		float fold=coach_stroke(y-.281,.0085,px)*smoothstep(.067,.088,edge);
		float score=texture(metal_plate_02_d,at.xy*vec2(1.7,2.2)).g-.067;
		float strip=smoothstep(.192,.198,y)*(1.-smoothstep(.274,.28,y));
		float rub=strip*smoothstep(.028,.087,edge);
		f.albedo*=1.-.32*joint-.25*fold-.165*water-.11*grime_band;
		f.albedo=mix(f.albedo,vec3(.253,.287,.313)*(1.+clamp(score*8.,-.42,.49)),.77*rub);
		f.rough=clamp(.33+.15*water+.097*rub+.13*grime_band,.28,.69);
		f.metal=mix(.065,.68,rub);
		height-=.0026*joint+.0024*fold;
	}else if(kind==0 && abs(tag.y-977.)<.1){
		// Roof cap. Drain tracks sit outside the air-conditioning packs.
		float station=abs(fract((at.x-(tag.x-700.))*.643)-.5);
		float seal=coach_stroke(station/.643,.009,px);
		float track=coach_stroke(abs(at.z)-.832,.022,px);
		float rain=vnoise2(at.xz*vec2(19.,3.5));
		f.albedo*=vec3(1.)-(.34*seal+.27*track+.146*rain)*vec3(1.17,1.,.82);
		f.rough+=.11*rain;
		height-=.005*seal+.008*track;
	}else if(kind==0 && abs(tag.y-973.)<.1){
		// Platform surfacing between the existing two-metre joints.
		vec2 ground=at.xz;
		vec2 tile=ground*vec2(1.,1.25);
		tile.y+=.83;
		vec2 cell=abs(fract(tile+.5)-.5);
		float grout=coach_stroke(min(cell.x,cell.y*.8),.004,px);
		float bevel=coach_stroke(min(cell.x,cell.y*.8)-.011,.003,px);
		float tone=hash12(floor(tile)+seed);
		float ballast=vnoise2(ground*89.);
		float abrasion=vnoise2(ground*vec2(2.6,4.7));
		float path=smoothstep(.58,1.58,abs(ground.y))*(1.-smoothstep(1.69,3.42,abs(ground.y)));
		f.albedo*=.728+.255*tone+.18*abrasion-.49*grout+.14*bevel+.43*(ballast-.5)*closeup;
		f.rough=.67-.19*path+.09*(ballast-.5)+.08*grout;
		height+=.00069*(ballast-.5)*closeup-.0038*grout+.0014*bevel;
	}else if(kind==0 && abs(tag.y-974.)<.1){
		// The warning line stays yellow across the full length. Its
		// tactile studs and joints are expressed in height and roughness.
		vec2 pos=vec2(at.x,at.z+.55);
		vec2 stud=(fract(pos/.05)-.5)*.05;
		float raised=coach_stroke(length(stud),.011,px);
		float joint=coach_stroke(abs(fract(pos.x+.5)-.5),.004,px);
		f.albedo*=1.-.34*joint-.29*raised+.17*vnoise2(pos*73.)*closeup;
		height+=.004*raised-.0016*joint;
		f.rough-=.17*raised;
	}else if(kind==0 && abs(tag.y-975.)<.1){
		float rib=coach_stroke((fract(uv.y/.164)-.5)*.164,.009,px);
		float rinse=vnoise2(at.xz*vec2(5.1,1.36));
		f.albedo*=.74+.46*rinse+.49*rib;
		f.rough=.18+.21*rinse+.16*rib;
		height+=.004*rib;
	}
	if(kind==13)route_lightbox(f,uv,tag,n,eye,px);
	if(train_lot>=100.){
		if(abs(at.y-12.75)<.035 && at.z<.0 && n.y>.56 && kind==0){
			platform_return(f,eye,fade);
		}else if(at.z< -3.8 && at.y>13.44 && at.y<15.61 && kind==0){
			float seam=abs(at.y-14.096);
			f.glow+=vec3(.024,.183,.28)*(1.-smoothstep(.03,.32,seam))*fade*(f.albedo+.08);
		}
	}else{
		if(kind==0 || kind==29)saloon_return(f,n,fade);
		if(kind==1 && abs(tag.y-972.)<.1){
			// Moulded TIR lens over a central LED die, with two layers of
			// silvered flutes, a dark shoulder and a rubbed clear dome.
			vec2 v=uv/vec2(tag.x,.0345);
			float rho=length(v);
			float shell=1.-smoothstep(.68,1.12,rho);
			float core=exp(-dot(v,v)*6.);
			float facets=.78+.22*cos(23.*rho)*closeup;
			float facing=clamp(dot(eye,n),.0,1.);
			f.glow*=mix(1.,(.13+shell*facets+core*2.7)*(.53+.47*facing),fade);
			f.glow+=vec3(.27,.15,.103)*core*fade;
			f.rough=.185+.14*(1.-shell);
			f.albedo*=.34+.51*shell;
			height+=.003*shell;
		}
		if(kind==1 && at.z< -1.54 && abs(at.y-2.339)<.041){
			f.glow=mix(vec3(1.09,.318,.054)*f.glow.b,f.glow,door);
		}
	}
}
