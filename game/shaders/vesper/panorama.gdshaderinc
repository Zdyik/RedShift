// One slice spans an entire 16 m room. Eight single-height and five
// double-height systems, each exposed independently behind the outer lite.
uniform sampler2DArray glass_halls : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

// One or two floors at a fixed elevation in a podium. No club, leisure
// suite or equipment hall repeats up the residential or office shaft.
bool uses_curtain_wall(){
	if(frontage==0 || span.x<10. || span.y<3.9)return false;
	if(frontage==1 || frontage==4)return true;
	float floor_id=floor(meters.y*.25)+floor_origin;
	float first=frontage==5?2.*mod(-floor(exposure_age*123.),2.):2.;
	return floor_origin==0. && floor_id>=first && floor_id<first+(frontage>=5?2.:1.);
}

// Intersect the viewing ray with the faces of a structural post set
// back from the glazing. Its sides occlude the desks as the eye moves.
// Project the cross section onto the pane so narrow posts antialias.
vec3 suite_post(vec3 room,vec2 entry,vec2 travel,vec3 hit,vec2 size,float depth,vec2 tenant,float px){
	float offset=size.x*(tenant.y>.5?.70:.30);
	float z=.78+.65*tenant.x;
	float x=entry.x*size.x-offset;
	float slope=travel.x*size.x/depth;
	float d=x+slope*z;
	float half_width=.182+.187*abs(slope);
	float half_px=.5*max(.016,px);
	float cover=clamp((min(d+half_px,half_width)-max(d-half_px,-half_width))/(2.*half_px),.0,1.);
	cover*=smoothstep(z-.19,z+.19,hit.z*depth);
	float face=1.-smoothstep(.17-half_px,.19+half_px,abs(d-.187*slope));
	float y=clamp(entry.y+travel.y*z/depth,.0,1.);
	float shade=(.47+.53*smoothstep(.0,.31,min(y,1.-y)))*(.38+.62*(1.-y));
	vec3 plaster=mix(vec3(.144,.134,.112),vec3(.027,.029,.036),face);
	return mix(room,plaster*shade,cover);
}

void panorama(vec2 mx,vec2 my,vec3 view_ray,float distance_m,inout vec3 n,
		out vec3 base,out vec3 emission,out float roughness,out float metalness,out float ao){
	float floors=max(1.,round(span.y*.25));
	float rise=kind==22?4.:span.y/floors;
	float anchor=tower_code();
	int style=frontage;
	bool mechanical=style==6 || style==8 || style==9;
	bool hall=style>=5;
	int strip=style-1;
	if(hall)strip=mechanical?3:(style==7?1:0);
	float width=span.x/max(1.,round(span.x/15.6));
	vec2 size=vec2(width,hall?2.*rise:rise);
	vec2 chart=meters/size;
	vec2 id=floor(chart);
	float level=id.y*(hall?2.:1.)+floor_origin;
	vec2 q=vec2(fract(chart.x),1.-fract(chart.y));
	vec2 tenant=hash22(vec2(anchor+id.x+suite_key(),level));
	float hand=(style==1 || style==4 || mod(id.x+anchor,2.)==0.)?1.:-1.;
	if(hand<0.)q.x=1.-q.x;
	vec2 rate=vec2(hand,-1.)/size;
	vec2 dx=mx*rate,dy=my*rate;
	vec2 footprint=abs(dx)+abs(dy);
	float px=max(footprint.x,footprint.y);
	float near_weight=1.-smoothstep(.012,.099,px);
	float distant=smoothstep(.056,.31,px);
	// Office workstations and blinds only. Reception, gyms, pools and
	// vehicle workrooms must never appear in the ordinary office stack.
	float index=mod(floor(tenant.x*6.)+floor(seed),6.);
	bool office=style==1 || style==4;
	float page=office?workroom(index):float(strip)*4.+mod(index,4.);
	if(style==4 && mod(level,13.)==3.)page=12.+mod(index,4.);
	if(style==2)page=4.+mod(anchor+id.x,4.);
	if(style==3)page=8.+mod(anchor+id.x,4.);
	if(hall)page=float(style-5)*2.+mod(id.x+anchor,2.);
	vec3 ray=vec3(-dot(view_ray,tangent),-dot(view_ray,up),clamp(dot(view_ray,n),.001,1.));
	float grazing=pow(1.-ray.z,3.);
	vec3 front=vec3(q,page);
	vec4 plate;
	if(hall)plate=textureGrad(glass_halls,front,dx,dy);
	else plate=textureGrad(glass_ribbons,front,dx,dy);
	// A printed mullion on the far wall mustn't bend the outer glass.
	// This skin is divided by the physical pressure plate pitch.
	vec2 glass_uv=vec2(fract(chart.x*10.),q.y);
	vec2 pane=hash22(vec2(floor(chart.x*10.)+lease_side,level+anchor));
	vec3 interior=plate.rgb;
	vec2 bend=vec2(0.);
	float runoff=.0;
	float edge_shadow=.0;
	if(near_weight>.0){
		// Recessed suite behind the rain skin. The first wall hit occludes
		// the others. Keep the facade, object plane and room in metres.
		float depth=hall?(mechanical?2.6:5.65):mix(3.74,5.21,tenant.x);
		float volume=(1.-smoothstep(.014,.086,px))*smoothstep(.055,.27,ray.z);
		vec2 rim=vec2(.006,.382/size.y);
		vec2 aperture=1.-2.*rim;
		vec2 entry=clamp((q-rim)/aperture,vec2(0.),vec2(1.));
		vec2 travel=ray.xy*rate*depth/(max(.13,ray.z)*aperture);
		vec3 hit=room_exit(entry,travel);
		float decor=office?0.:(strip==1?2.:(strip==2?3.:1.));
		if(hall)decor=mechanical?1.:(style==7?2.:3.);
		vec2 back=vec2(.012,.063)+hit.xy*vec2(.976,.874);
		vec2 gx=dx*1.31;
		vec2 gy=dy*1.31;
		vec4 rear;
		if(hall)rear=textureGrad(glass_halls,vec3(back,page),gx,gy);
		else rear=textureGrad(glass_ribbons,vec3(back,page),gx,gy);
		vec3 space=suite_surface(hit,travel,dx,dy,rear.rgb,decor,tenant,size,depth);
		if(office)space+=vec3(office_panel(hit,size,depth,tenant,px*rise));
		if(!mechanical && size.x>6.){
			float solid=(1.-smoothstep(.012,.049,px))*smoothstep(.20,.53,ray.z);
			space=suite_furniture(space,hit,entry,travel,size*aperture,dx,dy,tenant,decor,solid);
		}
		if(office)space=suite_post(space,entry,travel,hit,size,depth,tenant,footprint.x*size.x);
		vec2 border=min(entry,1.-entry)*size;
		edge_shadow=volume*(1.-smoothstep(.0,.19,min(border.x,border.y)));
		interior=mix(interior,space,volume);
		interior*=1.-.67*edge_shadow;
		vec2 rain=vec2(.76,-.111);
		runoff=textureGrad(scuffs,meters*rain+part,mx*rain,my*rain).r-.47;
		bend=near_weight*(vec2(runoff*.008,-runoff*.003)+vec2(.018,.009)*(glass_uv-.5)+.008*(pane-.5));
		n=normalize(n+tangent*bend.x+up*bend.y);
	}
	float fresnel=.065+.935*grazing;
	vec3 tint=glass_tint();
	float sky=smoothstep(12.,218.,meters.y+floor_origin*4.);
	vec3 reflection=vec3(.004,.008,.017)*tint*(.46+.73*sky+1.28*fresnel);
	if(px<.26)reflection+=city_glass(meters,ray,bend,anchor,mx,my,distance_m)*
			(.144+.83*fresnel)*(1.-smoothstep(.029,.26,px));
	float light=mix(.013,1.,night_shift(level,id.x,anchor));
	if(style!=1 && style!=4)light=.39+.22*tenant.y;
	light=mix(light,.35,distant*.72);
	vec2 circuit=office?floor_circuit(level,id.x+lease_side,schedule):vec2(.0);
	light=mix(light,.94,circuit.y)*(1.-.94*circuit.x);
	float value=dot(interior,vec3(.213,.715,.072));
	vec3 calm=mix(vec3(value),interior,office?.65:.45);
	vec3 white=mix(room_white(anchor,level,false),vec3(1.67,.663,.194),circuit.y);
	vec3 behind=calm*white*light;
	float corner_dist=min(meters.x,span.x-meters.x);
	if(!hall && corner_dist<3.72 && near_weight>.0){
		float blend=(1.-smoothstep(3.32,3.72,corner_dist))*near_weight;
		vec3 office=corner_view(q,mx,my,ray,3.72,rise,anchor,level,white,night_shift(level,.0,anchor));
		behind=mix(behind,office,blend);
	}
	// Only the lit contents and their ceiling return show through.
	vec2 drift=ray.xy*rate/max(.33,ray.z);
	behind=room_return(behind,q,drift,tenant,light,px,white,false);
	if(office)behind=screen_room(behind,glass_uv,drift,pane,px,light);
	// Mineral deposits under the gasket dull the lower edge. Different
	// replacement panes have slightly different interference tints.
	float residue=smoothstep(.65,.98,glass_uv.y)*smoothstep(.04,.48,runoff+.24*pane.y);
	float replacement=smoothstep(.78,.95,pane.x);
	// Retain the contrast of desks against lit walls. A closed room
	// reflects the street more clearly than a lit room at the same angle.
	float luminous=smoothstep(.025,.24,value);
	behind*=(.73+.66*luminous)*(.77+.37*pane.x)*(.81+.42*schedule.y);
	behind*=1.-.41*residue;
	reflection*=1.-.39*light*(1.-grazing);
	reflection*=mix(vec3(.81,.89,.93),vec3(1.41,1.36,1.21),replacement)*(1.-.55*residue);
	behind*=vec3(.92,.986,1.)*(.63+.43*ray.z)*(1.-fresnel);
	if(hall && !mechanical)behind*=1.12;
	float peak=max(max(behind.r,behind.g),behind.b);
	behind/=1.+peak*(.062+.21*smoothstep(.046,.20,px));
	float film=(.89+.11*plate.a)*(1.-.32*edge_shadow);
	// Unitised facade. One opaque slab edge per floor and a continuous
	// set of pressure plates across the glass, even in front of lit rooms.
	vec2 physical=max(abs(mx)+abs(my),vec2(.0001));
	float module=width/10.;
	float seam=(fract(meters.x/module+.5)-.5)*module;
	float major=(fract(chart.x*2.+.5)-.5)*width*.5;
	float crossbar=abs(fract(chart.y+.5)-.5)*size.y;
	float border=min(meters.x,span.x-meters.x);
	float fin=line_aa(abs(seam),.043,physical.x);
	float mullion=line_aa(abs(major),.112,physical.x);
	float corner=1.-smoothstep(.28,.43+physical.x,border);
	float pier=max(corner,max(fin,mullion));
	float slab=line_aa(crossbar,.424,physical.y);
	float joint=line_aa(abs(crossbar-.401),.041,physical.y);
	float cap=line_aa(abs(crossbar-.324),.016,physical.y);
	float flute=max(line_aa(abs(major-.081),.022,physical.x),
			line_aa(abs(seam-.03),.009,physical.x));
	// The inner edge of the frame sits 11 cm behind the cap. At grazing
	// angles the inner return covers more of the luminous room.
	vec2 behind_cap=ray.xy*(.11/max(.14,ray.z));
	float return_bar=abs(fract((meters.x+behind_cap.x)/module+.5)-.5)*module;
	float return_slab=abs(fract((meters.y+behind_cap.y)/size.y+.5)-.5)*size.y;
	float reveal=max(line_aa(return_bar,.048,physical.x),line_aa(return_slab,.426,physical.y))*near_weight;
	float frame=max(pier,slab);
	behind*=1.-.94*reveal;
	float contact=(1.-smoothstep(.13,.34+physical.x,abs(major)))+
			(1.-smoothstep(.43,.81+physical.y,crossbar));
	float stain=.89+.32*runoff-.18*residue;
	vec3 steel=mix(vec3(.046,.054,.066),vec3(.119,.131,.142),mullion);
	steel*=stain*(.75+.24*sky)*(.98-.65*joint+1.25*flute+.95*cap);
	float band=smoothstep(.14,.34,crossbar);
	steel*=mix(.48+.41*band,1.,pier);
	film*=1.-frame;
	float cavity=1.-.24*contact*near_weight;
	base=mix(steel,vec3(.006,.010,.016)+.014*plate.rgb,film);
	// A dull return from the interior on the inner lip of a pressure plate.
	vec3 lip=.024*light*white*(cap+.48*flute)*(1.-distant);
	emission=mix(steel*vec3(.10,.146,.194)+lip,(behind+reflection)*cavity,film);
	float broad=smoothstep(.198,.58,px);
	if(broad>.0)emission=mix(emission,skyline_rooms(anchor,mx,my,false),broad);
	base=mix(base,vec3(.016,.023,.032),broad);
	roughness=mix(.42,.168+.10*runoff+.115*residue-.027*replacement,film);
	roughness=filtered_roughness(max(.144+.29*distant,roughness),n);
	metalness=mix(.54,.016,film);
	ao=(1.-.31*edge_shadow-.09*film)*cavity;
}
