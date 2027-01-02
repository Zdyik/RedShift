#include "res://shaders/vesper/bay_grid.gdshaderinc"
// 16 photographed bays per construction system. Mips are per layer:
// a glancing window cannot pull a neighbouring tenant into its frame.
uniform sampler2DArray facade_print : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray facade_relief : filter_linear_mipmap_anisotropic, repeat_disable;

// Stable across floor plates, wings, opposite sides and origin shifts.
// Keep the coating and static occupancy pattern consistent at corners.
float tower_code(){
	return round(exposure_age*511.)+float(ward)*519.+float(kit)*13.;
}

vec3 glass_tint(){
	if(ward==0) return vec3(.68,.96,1.09);
	if(ward==1) return vec3(.93,.89,.84);
	if(ward==2) return vec3(.79,.94,1.13);
	if(ward==3) return vec3(.97,.83,.99);
	if(ward==4) return vec3(.68,.99,.91);
	return vec3(1.06,.89,.75);
}

// Matching pairs of wings often share the exact same dimensions and
// orientation. Use the rebased lot position as well to distinguish them.
float suite_key(){
	return 13.*floor(seed)+floor(part*37.);
}

float night_shift(float level,float wing,float address){
	return room_use(level,wing+lease_side,address,kit>=3 && frontage!=1 && frontage!=4);
}

// Variations in low-E coating and the draw of the blind are independent
// of the light switch. Filter the shade before its edge spans one pixel.
vec3 screen_room(vec3 room,vec2 pane,vec2 travel,vec2 ticket,float aa,float lit){
	float enabled=smoothstep(.58,.89,ticket.y);
	float reveal=.16+.72*ticket.x;
	float y=pane.y+.038*travel.y;
	float obstruction=1.-smoothstep(reveal-.022-aa,reveal+.022+aa,y);
	float cloth=enabled*obstruction*(1.-smoothstep(.096,.38,aa));
	float pleat=cos(y*143.)*(1.-smoothstep(.012,.037,aa));
	return mix(room,room*.18+lit*vec3(.043,.034,.024)*(1.+.34*pleat),cloth);
}

// When a floor covers only a few pixels, take the continuous exposure
// of a 12 by 6 photographed facade. Its mip chain integrates the frames,
// worktops and highlights together. Align the floor line at every setback.
vec3 skyline_rooms(float address,vec2 mx,vec2 my,bool home){
	vec2 parcel=hash22(vec2(address,floor(seed)));
	vec2 scale=vec2(1./(home?41.:47.),-1./24.);
	vec2 pos=vec2(meters.x,meters.y+4.*floor_origin);
	vec2 uv=pos*scale+floor(parcel*vec2(12.,6.))/vec2(12.,6.);
	vec3 photo=textureGrad(distant_bays,uv,mx*scale,my*scale).rgb;
	float luminance=dot(photo,vec3(.213,.715,.072));
	// The variation modulates the photographed light without ever drawing
	// a luminous rectangle across a wall, transom or mullion.
	float offices=vnoise2(pos/vec2(17.,6.)+parcel*31.);
	// A megablock contains both power-saving wings and late shifts.
	// Retain that broad contrast after the lamp filaments disappear.
	float gain=(home?2.64:3.72)*(.15+2.04*offices*offices)*(.57+.81*schedule.y);
	vec3 white=room_white(address,.0,home);
	vec3 light=mix(vec3(luminance),photo,.26)*gain*white;
	return vec3(.004,.007,.010)*glass_tint()+light/(1.+.43*luminance*gain);
}

// Media reflected off an opposing tower. Use the local print collection
// as a low-frequency proxy rather than fetching every moving wall in town.
// Floor height and the neighbouring roof clip the projection before the
// receiving glass introduces its wedge, deflection and seal discontinuity.
vec3 reflected_media(vec2 hit,vec2 bend,vec2 footprint,float anchor,bool distant){
	float height=across.z;
	float high=distant?.72:smoothstep(102.,172.,height);
	if(high<=.0)return vec3(.0);
	vec2 layout=hash22(vec2(anchor+lease_side,height));
	float run=min(104.,height*.52);
	vec2 centre=vec2((layout.x-.5)*24.,53.+run*.5+max(.0,height-66.-run)*layout.y);
	if(distant){
		// Beyond the opposing wall only the diffuse image of the next
		// block survives. No sharp windows or unbounded repeating strips.
		centre=vec2(sign(hit.x)*(83.+21.*layout.x),73.+59.*layout.y);
		run=86.+58.*layout.x;
	}
	vec2 uv=.5-(hit-centre)/vec2(run*.354,run)+bend*1.94;
	vec2 edge=abs(uv-.5);
	float rim=max(edge.x,edge.y);
	if(rim>.84)return vec3(.0);
	float cell=floor(layout.y*12.);
	vec2 slot=vec2(mod(cell,6.),floor(cell/6.));
	vec2 sample_at=(slot+clamp(uv,vec2(.096),vec2(.904)))/vec2(6.,2.);
	float lod=clamp(log2(max(.01,max(footprint.x,footprint.y))*512./run),distant?4.:2.93,4.45);
	vec3 film=textureLod(signs,sample_at,lod).rgb;
	float y=dot(film,vec3(.26,.61,.13));
	float rose=ward==3?1.:smoothstep(.24,.54,layout.x);
	vec3 gel=mix(vec3(.096,.82,1.32),vec3(1.57,.105,.485),rose);
	float scatter=1.-smoothstep(.29,.84,rim);
	float halo=1.-smoothstep(.37,.557,rim);
	return high*(.51*halo*film+gel*(.89*halo*y+.132*scatter));
}

// Sample the neighbouring elevation in the specular direction. The hit
// slides across the street behind the surface, independently of the tenant.
vec3 city_glass(vec2 p, vec3 ray, vec2 bend, float offset, vec2 mx, vec2 my, float camera_m){
	vec2 axis=vec2(1.,-1.)/vec2(46.,24.);
	vec2 start=vec2(p.x-.5*span.x-across.x,p.y+floor_origin*4.+9.);
	vec2 hit=start+ray.xy*(across.y/max(.156,ray.z));
	// A virtual image behind the window is further from the eye than the
	// frame itself. Filter at that distance, before adding surface waviness.
	float ratio=1.+across.y/max(1.,camera_m*ray.z);
	vec2 wall=hit*axis+hash22(vec2(offset,17.));
	vec3 mirror=textureGrad(distant_bays,wall+bend,mx*ratio*axis,my*ratio*axis).rgb;
	float luminance=dot(mirror,vec3(.2126,.7152,.0722));
	mirror=mix(mirror,vec3(luminance),.52)*glass_tint();
	// Neighbouring towers intercept the sky, with a broad falloff at
	// corners and the roof. Only the approximate silhouette is projected.
	float edge=1.-smoothstep(27.,36.,abs(hit.x));
	float wall_mask=edge*(1.-smoothstep(-3.,4.,hit.y-across.z))*step(.5,across.z);
	float open=smoothstep(24.,196.,hit.y)*(1.-.91*wall_mask);
	float horizon=mix(smoothstep(128.,318.,hit.y),open,across.w);
	vec3 veil=vec3(.027,.048,.064)*glass_tint()*(.41+.68*smoothstep(37.,207.,hit.y));
	vec3 facade=mirror*.67+vec3(.002,.004,.005);
	// The reflected building has its own floor line and occupancy. Never
	// project windows onto a plaza, above the actual roof or below the plinth.
	float opposite=wall_mask*across.w*smoothstep(7.,12.,hit.y);
	if(opposite>.001){
		vec2 pitch=vec2(3.65,4.);
		vec2 bay=(hit-vec2(.0,9.)+bend*vec2(21.,-8.))/pitch;
		vec2 footprint=(abs(mx)+abs(my))*ratio/pitch;
		float weight=1.-smoothstep(.14,.61,max(footprint.x,footprint.y));
		vec2 blur=vec2(.058)+.55*footprint;
		vec2 frame=1.-smoothstep(vec2(.377,.283)-blur,vec2(.377,.283)+blur,abs(fract(bay)-.5));
		float lit=room_use(floor(bay.y),floor(bay.x*.25),offset+17.,false);
		float lamps=mix(.187,lit*frame.x*frame.y,weight);
		facade+=vec3(.177,.132,.081)*lamps*opposite*(.22+min(1.,5.1*luminance));
	}
	vec3 reflected=mix(facade,veil,horizon);
	float lateral=abs(hit.x);
	bool adjacent=lateral>36.;
	float media_weight=opposite*(1.-horizon);
	if(adjacent && lateral<154. && across.z>.5){
		media_weight=smoothstep(9.,42.,hit.y)*(1.-smoothstep(177.,245.,hit.y));
	}
	if(media_weight>.001){
		reflected+=media_weight*reflected_media(hit,bend,(abs(mx)+abs(my))*ratio,offset,adjacent);
	}
	return reflected;
}

// Intersect a tangent-space ray with a measured recess. Only near views
// pay for the traversal. Derivatives come from the continuous metre chart.
// Narrow mullions and AC fixtures are closer than the underlying glazing.
vec2 trace_bay(vec3 st,vec2 movement,vec2 dx,vec2 dy,float initial,out float shadow){
	float a=0.,b=0.,za=initial,zb=initial;
	for(int s=1;s<=6;s++){
		b=float(s)/6.;
		zb=textureGrad(facade_relief,vec3(st.xy+b*movement,st.z),dx,dy).b-b;
		if(zb<=.0)break;
		a=b;
		za=zb;
	}
	float hit=mix(a,b,za/max(.0001,za-zb));
	// Refine the first crossing where the glass meets a steep reveal.
	float diff=textureGrad(facade_relief,vec3(st.xy+hit*movement,st.z),dx,dy).b-hit;
	if(diff>.0){a=hit;za=diff;}else{b=hit;zb=diff;}
	hit=mix(a,b,za/max(.0001,za-zb));
	shadow=smoothstep(.09,.47,initial-hit);
	return st.xy+movement*hit;
}

// Office workstations, meeting rooms and blinds from the same suite.
float workroom(float index){
	return index<4.?index:index+14.;
}

// Two adjacent panes share a square corner office. The last bay enters
// across Z=0. The next enters across X=width, with the same local up.
vec3 corner_view(vec2 uv,vec2 dx,vec2 dy,vec3 ray,float width,float rise,
		float address,float level,vec3 lamp,float occupied){
	bool next_face=meters.x<span.x*.5;
	vec2 at=next_face?vec2(width,meters.x):vec2(width-span.x+meters.x,.0);
	vec2 dir=next_face?vec2(-ray.z,ray.x):vec2(ray.x,ray.z);
	vec2 far_side=mix(vec2(.0),vec2(width),step(vec2(.0),dir));
	vec2 t=abs(far_side-at)/max(abs(dir),vec2(.0001));
	float y=uv.y*rise;
	float floor_t=(ray.y<.0?rise-y:y)/max(.0001,abs(ray.y));
	float exit_t=min(min(t.x,t.y),floor_t);
	vec2 hit=clamp((at+dir*exit_t)/width,vec2(.0),vec2(1.));
	float room_y=clamp((y-ray.y*exit_t)/rise,.0,1.);
	vec2 grad=vec2(1./width,1./rise)*min(7.,1.2/max(.075,ray.z));
	vec2 tenant=hash22(vec2(address+7.,level));
	vec3 c;
	if(floor_t<min(t.x,t.y)){
		if(ray.y>.0)c=textureGrad(room_ceilings,vec3(hit,.0),dx*grad,dy*grad).rgb*.63;
		else c=vec3(.019)+textureGrad(plinth_stone,hit*1.82+tenant,1.82*dx*grad,1.82*dy*grad).rgb*.14;
	}else if((t.x<t.y && dir.x<.0) || (t.y<=t.x && dir.y>.0)){
		// Each inner wall owns half a contiguous office photograph.
		// Use a floor-specific crop, so two panes never mirror one desk.
		float along=t.x<t.y?-1.+hit.y:hit.x;
		vec2 scale=vec2(.246,.78);
		vec2 back=vec2(.33+.34*tenant.y,.5)+vec2(along,room_y-.5)*scale;
		float page=workroom(floor(tenant.x*6.));
		c=textureGrad(glass_ribbons,vec3(back,page),dx*grad*scale,dy*grad*scale).rgb;
		c*=.59+.41*smoothstep(.0,.089,abs(along));
	}else{
		// A ray leaves through the other pane into the street canyon.
		vec2 exterior=vec2((hit.x+hit.y)*.29,room_y*.17)+tenant;
		c=vec3(.016,.023,.031)+textureGrad(distant_bays,exterior,dx*grad,dy*grad).rgb*.49;
	}
	return c*lamp*(.15+.94*occupied);
}

// Four consecutive windows see one room. A desk stays in the same place
// when seen through the next pane. Only the fittings in the outer skin
// mirror with the shaft; the rear projection has a continuous metre chart.
vec3 office_view(vec2 chart,vec2 bay,vec2 mx,vec2 my,vec3 ray,float wing,
		float level,float phase,float lit,vec3 lamp){
	vec2 size=bay*vec2(4.,1.);
	vec2 pos=vec2(fract(chart.x*.25),1.-fract(chart.y));
	vec2 rate=vec2(1.,-1.)/size;
	vec2 tenant=hash22(vec2(level+79.,phase+wing+suite_key()));
	float page=workroom(floor(tenant.x*6.));
	vec2 travel=ray.xy*rate*(3.12/max(.16,ray.z));
	vec3 hit=room_exit(pos,travel);
	// Sample only the far wall of the photograph. Tracing a single
	// picture onto every surface bent curtain folds at the sill.
	vec2 scale=vec2(.86,.72);
	vec2 grad=rate*scale*1.22;
	vec3 rear=textureGrad(glass_ribbons,vec3((hit.xy-.5)*scale+.5,page),mx*grad,my*grad).rgb;
	rear=suite_surface(hit,travel,mx*rate,my*rate,rear,.0,tenant,size,3.12);
	float px=max(abs(mx.x)+abs(my.x),abs(mx.y)+abs(my.y));
	float detail=1.-smoothstep(.041,.136,px);
	if(detail>.01)rear=suite_furniture(rear,hit,pos,travel,size,mx*rate,my*rate,tenant,.0,detail);
	float light=dot(rear,vec3(.213,.715,.072));
	rear=mix(vec3(light),rear,.60)*lamp;
	float shade=.57+.43*smoothstep(.0,.47,hit.z);
	rear*=shade*(.092+lit*(1.09+.42*smoothstep(.06,.5,light)));
	rear+=lamp*lit*office_panel(hit,size,3.12,tenant,px);
	return veiled_light(rear,pos,travel/3.12,size,tenant,px,lamp,lit);
}

void elevation(vec2 mx,vec2 my,vec3 view_ray,float distance_m,inout vec3 n,
		out vec3 base,out vec3 emission,out float roughness,out float metalness,out float ao){
	int family=kit;
	bool glasshouse=family==0 || family==2;
	bool mill=family==1;
	bool flats=family==4;
	float pitch=mill?5.3:(family==2?2.97:(family==5?3.26:3.76));
	// Same bay count as the raised piers in architecture._jambs. Make
	// one-storey skybridges and the short podium ends close on a full sill.
	float storeys=max(1.,round(span.y/4.));
	float rise=kind==22?4.:span.y/storeys;
	vec2 bay=vec2(span.x/max(1.,round(span.x/pitch)),rise);
	vec2 chart=meters/bay;
	vec2 cell=floor(chart);
	vec2 uv=vec2(fract(chart.x),1.-fract(chart.y));
	vec2 pix=(abs(mx)+abs(my))/bay;
	float limit=max(pix.x,pix.y);
	float near_weight=1.-smoothstep(.018,.085,limit);
	float subpixel=smoothstep(.09,.39,limit);

	// Keep mullions, drainpipes and AC stacks in one vertical shaft.
	// Lighting varies across leases, the steel and brick do not.
	float phase=tower_code();
	float level=cell.y+floor_origin;
	float wing=floor(cell.x/(flats?2.:4.));
	vec2 shaft=hash22(vec2(cell.x,phase));
	float floor_key=hash12(vec2(level,phase));
	vec2 grid=bay_grid(family,phase,cell.x,level,shaft.y,wing);
	float layer=grid.x;
	float hand=grid.y;
	if(hand<0.)uv.x=1.-uv.x;
	vec2 rate=vec2(hand,-1.)/bay;
	vec2 dx=mx*rate,dy=my*rate;
	vec3 address=vec3(uv,layer);
	float physical=1.-smoothstep(25.,38.,distance_m);
	// The measured transom and centre post have real thickness up close.
	// Continue each pane under the bars, retaining the thinner printed
	// muntins and keeping the room/reflection coordinates undistorted.
	if(physical>.0 && (family==0 || mill || family==5)){
		vec2 delta=uv-vec2(.5,family==5?.42:.318);
		vec2 radius=vec2(family==5?.037:.024,.024);
		vec2 skip=sign(delta)*max(radius-abs(delta)*.45,vec2(.0));
		float opening=smoothstep(.08,.126,min(uv.x,1.-uv.x))*
				smoothstep(family==5?.219:.10,family==5?.257:.135,uv.y)*
				(1.-smoothstep(.84,.89,uv.y));
		if(family==0)skip.x=.0;
		address.xy+=skip*opening*physical;
	}
	vec4 field=textureGrad(facade_relief,address,dx,dy);
	vec3 ray=vec3(-dot(view_ray,tangent),-dot(view_ray,up),clamp(dot(view_ray,n),.001,1.));
	float facing=ray.z;
	float grazing=pow(1.-facing,3.);
	float recess=glasshouse?.109:(flats?.183:(mill?.193:.159));
	float shadow=.0;
	float trace=near_weight*smoothstep(.068,.27,facing)*(1.-physical);
	if(trace>.001){
		vec2 shift=ray.xy*rate*(trace*recess/max(.4,facing));
		if(length(shift/max(pix,vec2(.0001)))>1.45){
			address.xy=trace_bay(address,shift,dx,dy,field.b,shadow);
		}else{
			address.xy+=shift*field.b;
		}
		field=textureGrad(facade_relief,address,dx,dy);
	}
	vec4 sample_bay=textureGrad(facade_print,address,dx,dy);
	float glass=field.a;
	vec2 relief=(field.rg*2.-1.)*vec2(hand,1.);
	vec3 paint=sample_bay.rgb;
	float value=dot(paint,vec3(.213,.715,.072));
	float wet=.0;
	vec2 bend=vec2(.0);
	if(near_weight>.001){
		float streak=textureGrad(scuffs,meters*vec2(.92,-.14)+part,
			mx*vec2(.92,-.14),my*vec2(.92,-.14)).r;
		wet=near_weight*smoothstep(.35,.75,streak)*(.34+.62*exposure_age);
		bend=(uv-.5)*vec2(.012,.008)+vec2(.011,-.003)*(streak-.52);
		vec2 slope=.95*relief+bend*glass;
		n=normalize(n+(slope.x*tangent+slope.y*up)*near_weight);
	}
	// Photograph carries fine dirt, diffuse colour, the transoms and
	// reflected sky. Keep metal, glass and masonry responses separate.
	float metalwork=glasshouse?.47:(family==3?.25:.105);
	metalness=mix(metalwork,.008,glass);
	float frame_rough=glasshouse?.438:(family==3?.514:.695);
	roughness=mix(frame_rough,.167,glass)-wet*.068+.073*(.51-value);
	roughness=filtered_roughness(clamp(max(roughness,.14+.27*subpixel),.095,.91),n);
	ao=clamp(1.-.16*field.b-.47*shadow-.34*length(relief)*near_weight,.38,1.);

	vec3 batch=mix(vec3(.94,.98,1.),glass_tint(),.32);
	float y=meters.y+4.*floor_origin;
	float sky=smoothstep(10.,208.,y);
	float canyon=across.w*step(.5,across.z)*(1.-smoothstep(-39.,28.,y-across.z));
	float polish=mix(.94,1.13,sky)*(1.-.20*canyon);
	vec3 coating=paint*batch*mix(.93,.57,exposure_age);
	coating*=polish*(.93+.10*shaft.y+.045*floor_key);
	float margin=min(meters.x,span.x-meters.x);
	float reveal=.63+.37*smoothstep(.0,.44,margin);
	base=mix(coating,vec3(.004,.008,.015)+.045*paint,glass)*reveal;
	vec3 bounce=vec3(.125,.167,.209)+ink*.105*(1.-smoothstep(.0,4.,meters.y));
	float occupancy=night_shift(level,wing,phase);
	vec2 circuit=floor_circuit(level,wing+lease_side,schedule);
	float lit=mix(occupancy,.31,subpixel*.74);
	lit=mix(lit,.92,circuit.y)*(1.-.95*circuit.x);
	vec3 kelvin=room_white(phase,level,family>=3);
	kelvin=mix(kelvin,vec3(1.73,.647,.219),circuit.y);
	// Closed rooms show cool reflections and the faint blind, not a
	// luminous print. Open rooms get warm practicals and ceiling wash.
	float neutral=dot(paint,vec3(.213,.715,.072));
	vec3 room=mix(vec3(neutral)*glass_tint(),mix(vec3(neutral),paint,.64)*kelvin,.21+.75*lit);
	room*=.063+lit*(1.05+2.82*sample_bay.a);
	// A second intersection behind the shallow reveal, separately masked
	// by bars, balcony railings and mechanical fixtures on the front plate.
	float depth_read=(1.-smoothstep(.011,.065,limit))*smoothstep(.12,.42,facing);
	if(depth_read>.0 && glass>.01){
		float opening=1.-smoothstep(.023,.19,value);
		if(glasshouse){
			vec3 rear=office_view(chart,bay,mx,my,ray,wing,level,phase,lit,kelvin);
			if(margin<pitch && span.x>pitch*3.){
				float corner_light=night_shift(level,.0,phase);
				float seam=smoothstep(.0,.16,pitch-margin);
				rear=mix(rear,corner_view(uv,mx,my,ray,pitch,rise,phase,level,kelvin,corner_light),seam);
			}
			room=mix(room,rear,depth_read*(.82+.17*opening));
		}else{
			vec2 unit_size=bay*vec2(2.,1.);
			vec2 chart_rate=vec2(1.,-1.)/unit_size;
			vec2 travel=ray.xy*chart_rate*(2.47/max(.17,ray.z));
			vec2 entry=vec2(fract(chart.x*.5),uv.y);
			vec3 hit=room_exit(entry,travel);
			float decor=mill?1.:(family==3?2.:(family==5?3.:0.));
			vec2 tenant=hash22(vec2(phase+floor(cell.x*.5)+suite_key(),level));
			vec2 rx=mx*chart_rate,ry=my*chart_rate;
			vec3 rear=textureGrad(room_panels,vec3(hit.xy,decor),rx,ry).rgb;
			rear=suite_surface(hit,travel,rx,ry,rear,decor,tenant,unit_size,2.47);
			float detail=1.-smoothstep(.009,.041,limit);
			if(detail>.01)rear=suite_furniture(rear,hit,entry,travel,unit_size,rx,ry,tenant,decor,detail);
			rear=mix(vec3(dot(rear,vec3(.213,.715,.072))),rear,.49);
			rear*=kelvin*(.085+1.09*lit);
			if(!mill)rear=veiled_light(rear,entry,travel/2.47,unit_size,tenant,limit*bay.y,kelvin,lit);
			room=mix(room,rear,depth_read*(.68+.27*opening));
		}
	}
	vec3 reflection=vec3(.006,.012,.021)*(.52+.68*sky+1.17*grazing)*glass_tint();
	if(limit<.21){
		float clear=1.-smoothstep(.032,.21,limit);
		reflection+=city_glass(meters,ray,bend,phase,mx,my,distance_m)*(.29+.88*grazing)*clear;
	}
	// Preserve the broad pool of light across occupied floors when
	// the shades and furniture converge into the lower mip levels.
	float far_band=smoothstep(.012,.083,limit)*(1.-smoothstep(.22,.57,limit));
	room*=1.+far_band*(.26+.14*lit);
	reflection*=1.17-.34*canyon;
	float rooms_per_lease=flats?2.:4.;
	vec2 suite_pos=vec2(fract(chart.x/rooms_per_lease),uv.y);
	vec2 drift=ray.xy*vec2(1./rooms_per_lease,-1.)/(bay*max(.33,facing));
	vec2 occupant=hash22(vec2(phase+wing+suite_key(),level+93.));
	room=room_return(room,suite_pos,drift,occupant,lit,limit,kelvin,family>=3);
	vec2 pane=hash22(vec2(cell.x+lease_side,level+phase));
	room=screen_room(room,uv,drift,pane,limit,lit);
	// The repair date varies by individual glazing unit, not by floor.
	// A replaced lite is darker at normal incidence and less visibly etched.
	float renewed=smoothstep(.84,.97,pane.x);
	room*=mix(.68,1.33,pane.x)*mix(.80,1.31,schedule.y);
	reflection*=.78+.37*pane.y+.47*renewed;
	roughness+=glass*(.044*wet-.024*renewed);
	float transmission=(.58+.48*facing)*(1.-.56*grazing);
	vec3 lit_bay=room*transmission+reflection*(1.-.19*wet);
	// Occlude both the reflection and light at the glazing bead.
	vec2 perimeter=min(uv,1.-uv)*bay;
	float stop=min(perimeter.x-.085*bay.x,perimeter.y-.14*bay.y);
	lit_bay*=1.-physical*.55*(1.-smoothstep(-.021,.184,stop));
	float pool=1.-smoothstep(.0,.55,abs(stop));
	vec3 spill=lit*kelvin*(.002+.049*pool)*smoothstep(.21,.65,field.b);
	emission=mix(coating*bounce+spill,lit_bay,glass);
	emission*=reveal*(1.-.65*shadow);
	base*=1.-.53*shadow;
	// Low-pass tenant contrast when a full window is barely resolvable.
	// Retain the same family, palette and average energy out to the skyline.
	float peak=max(max(emission.r,emission.g),emission.b);
	emission/=1.+.49*subpixel*max(.0,peak-.21);
	float grey=dot(emission,vec3(.213,.715,.072));
	emission=mix(emission,vec3(grey),.13*subpixel);
	float merge=smoothstep(.198,.58,limit);
	if(merge>.0)emission=mix(emission,skyline_rooms(phase,mx,my,family>=3),merge);
	base=mix(base,glasshouse?vec3(.025,.036,.047):vec3(.049,.047,.043),merge);
}
