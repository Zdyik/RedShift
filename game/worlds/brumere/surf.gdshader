shader_type spatial;
render_mode cull_disabled, blend_mix, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/water_field.gdshaderinc"
#include "bank_contact.gdshaderinc"
#include "breaking.gdshaderinc"
#include "froth.gdshaderinc"

uniform vec2 origin;
uniform bool close_breakup;
varying vec3 film;
varying vec2 surface_uv;
varying vec3 bead;
varying vec4 section;

// Intersect a packet with the displaced sea. Keep the tangent plane of
// this shore segment as a second catcher so spray cannot fall through it.
float catcher(vec2 p,vec2 ofs,vec2 slope,float t,float salt,float near_lake){
	vec2 hit=p+ofs;
	float h=swell_height(hit-jetty,t,.0,salt);
	if(near_lake>0.) h+=inland_waves(hit,t,near_lake).x;
	if(dot(slope,slope)==.0) h+=pile_runup(hit-jetty,t);
	else h=max(h,dot(ofs,slope));
	return h+wake_height(hit);
}

// A small patch sewn to each contact. Reconstruct recent pressure in
// wave time rather than sampling a screen history. The two shoulders
// wet at different times and can drain after the spray has detached.
vec3 wash_patch(vec2 q,vec2 axis,vec2 side,vec2 uv,vec2 bank,float close,float salt,
		out vec3 layers,out vec2 flow,out vec3 density){
	float u=uv.x,v=uv.y;
	float margin=smoothstep(.0,.06,min(u,1.-u))*(1.-smoothstep(.79,1.,v));
	vec2 ofs;
	float h;
	if(bank.y<.0){
		float angle=(u-.5)*5.73;
		vec2 dir=axis*cos(angle)+side*sin(angle);
		float bow=cos(angle);
		float skirt=max(.0,1.-3.*v);
		float spread=max(.0,1.5*v-.5);
		float gap=spread*(.34+.39*spread);
		float travel=.205*(1.-bow);
		vec4 stamp=swell_phase(q+.425*mix(axis,dir,.41),TIME-travel);
		float hit=impact_pressure(stamp);
		float spill=impact_pressure(stamp-OMEGA*.23);
		float drain=impact_pressure(stamp-OMEGA*.51);
		float tail=impact_pressure(stamp-OMEGA*.86);
		float force=.12+.88*smoothstep(-.75,.92,bow);
		float pressure=force*(.64*hit+.36*spill);
		float trailing=force*max(max(spill,drain*.89),tail*.54);
		float run=swell_height(q+dir*.432,TIME,.0,salt)+.011+.19*pressure;
		float streak=fleck_noise(dir*7.4+q+vec2(.41*TIME,-.29*TIME));
		float climb=(.115+.165*streak)*pressure+(.089+.127*streak)*trailing;
		float top=run+skirt*climb;
		// Pipe diameter 850 mm. The wider iron collar occupies .32–.54 m.
		// Flow spills over the bottom lip instead of sliding through it.
		float collar=smoothstep(.20,.32,top+.10*trailing)*(1.-smoothstep(.54,.62,top));
		float skin=(.011+.023*streak)*(.31+pressure+.66*trailing);
		float r=.433+.109*collar+skin+gap;
		ofs=dir*r;
		float sea=catcher(q+jetty,ofs,vec2(.0),TIME,salt,.0);
		float push=smoothstep(.0,.70,gap);
		float air=mix(max(pressure,trailing),max(drain,tail*.79)*force,push);
		air*=1.-smoothstep(.23,.70,gap);
		float lump=fleck_noise(ofs*10.+q+vec2(.0,-TIME*1.14));
		float swell=exp(-9.*gap)*(.023+pressure*.052)+.013*air;
		h=sea+swell*(.68+.73*lump)+skirt*max(.0,run+climb-sea);
		// Use the signed distance along each shoulder for transport.
		// Tracing it back toward the bow keeps eddies moving into the lee.
		float sweep=.089*sin(angle)*(.56+pressure+.5*trailing);
		flow=vec2((.56+.25*gap)*angle-sweep,gap-(h-run)*.81-.079*pressure-.11*trailing);
		flow+=vec2(.014*sin(TIME*2.6+angle*3.),-.079*TIME);
		density=vec3(air,skirt,pressure);
		layers=vec3(v,close*margin*smoothstep(.0,.26,air)*(1.-smoothstep(.52,1.,skirt)),6.);
	}else{
		// Reconstruct a short moving high-water mark at each actual
		// point on this surveyed triangle. Thin films can survive above
		// the falling sea, but cannot migrate arbitrarily far uphill.
		float reach=min(1.31,.47/bank.y);
		float d=(1.-2.*v)*reach;
		ofs=side*((u-.5)*bank.x)+axis*d;
		float bed=d*bank.y;
		vec4 phase=swell_phase(q+ofs,TIME);
		vec2 now=breaker_state(phase,salt);
		vec2 prev=breaker_state(phase-OMEGA*.24,salt);
		vec2 last=breaker_state(phase-OMEGA*.49,salt);
		vec2 old=breaker_state(phase-OMEGA*.83,salt);
		float water=now.x+wake_height(q+jetty+ofs);
		float crest=max(max(prev.x-.008,last.x-.043),old.x-.104);
		float slump=smoothstep(.0,.16,crest-water);
		float swash=max(water,crest)+.032*max(now.y,prev.y);
		float wet=smoothstep(-.012,.051,swash-bed);
		float recent=max(max(now.y,prev.y),max(.81*last.y,.56*old.y));
		float pressure=recent*(1.-smoothstep(.048,.31,water-bed));
		float age=smoothstep(.0,.25,bed-water);
		float return_flow=slump*(.91-.64*age);
		flow=q+ofs+axis*(.096*return_flow-.083*now.y)+side*(.026*sin(7.*d+TIME));
		float lump=fleck_noise(flow*13.);
		h=max(water,bed)+(.006+.034*lump*pressure)*(1.-.55*age);
		density=vec3(pressure,age,now.y);
		layers=vec3(v,close*margin*smoothstep(.0,.095,v)*wet*pressure*(1.-.38*age),6.);
	}
	return vec3(ofs.x,h,ofs.y);
}

void vertex(){
	vec2 centre=MODEL_MATRIX[3].xz+origin;
	vec2 q=centre-jetty;
	float salt=smoothstep(22900.,23900.,centre.y);
	float distance_m=distance(CAMERA_POSITION_WORLD.xz,MODEL_MATRIX[3].xz);
	float close=1.-smoothstep(11.,17.,distance_m);
	bool pile=INSTANCE_CUSTOM.w<0.;
	bool spray=UV2.x!=0.;
	bool crown=UV2.x<0.;
	bool fine=spray && UV2.y>1.5;
	bool roller=UV2.y<-.5;
	bool fork=UV2.y< -8.5; // First eight belong to the broad roller.
	bool rib=UV2.y>=32. && UV2.y<64.;
	bool raft=UV2.y>=64.;
	bool bound=raft && UV.y>2.5;
	bool wash=UV2.y==28.;
	bool volume=rib || raft || wash;
	bool mist=spray && !fine && UV2.y>.0;
	vec2 axis=pile?-normalize(tide):INSTANCE_CUSTOM.xy;
	vec2 side=vec2(axis.y,-axis.x);
	float id=hash12(q);
	float u=UV.x;
	float v=UV.y;
	vec3 particle=VERTEX;
	bead=vec3(0.);
	section=vec4(0.);
	film=vec3(0.);
	surface_uv=vec2(0.);
	VERTEX=vec3(0.);
	// Discard the entire source outside a conservative, expanded frustum,
	// before any wave probes. Only the close tier carries the fine mist.
	vec4 clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(.0,.35,.0,1.);
	float margin=2.7+2.7*max(PROJECTION_MATRIX[0].x,PROJECTION_MATRIX[1].y);
	if(fine || volume || fork) close*=1.-smoothstep(3.8,7.5,distance_m);
	if(volume) close*=smoothstep(.4,.8,salt);
	bool active=close>.0 && max(abs(clip.x),abs(clip.y))<clip.w+margin;
	if(active && wash){
		VERTEX=wash_patch(q,axis,side,UV,INSTANCE_CUSTOM.zw,close,salt,film,surface_uv,bead);
		// A separate metric coordinate bounds the size of individual
		// pores even where the stagnating flow stretches its UVs.
		section.xyz=VERTEX+vec3(.014*TIME,TIME*.093,-.064*TIME);
	}else if(active){
		float sheltered=1.-smoothstep(.0,.56,salt);
		float size_factor=1.-.59*sheltered;
		float length_scale=pile?1.:mix(.70,1.,smoothstep(.12,.72,INSTANCE_CUSTOM.w));
		float duration=(pile?.258:.226)*sqrt(size_factor*length_scale);
		float age=duration*v;
		float tuft=step(.5,UV2.y);
		vec2 tag=abs(UV2);
		vec3 rnd=hash33(vec3(tag,id*33.));
		float rate=mist?1.37:(fine?1.04:.89);
		vec3 scatter=hash33(vec3(tag.x,tag.y,id*18.7));
		if(roller){
			// Separately seeded strokes sample one incident wave. As each
			// travels away from the stagnation point, its support narrows.
			u+=(rnd.x-.5)*(fork?.044:.078);
			age*=fork?(.64+.61*rnd.y):(.42+.33*rnd.y);
		}else if(raft){
			// Stable groups detach from a small patch at the crest, then
			// travel through the air and relax on the moving receiver.
			float cycle=TIME*1.08+rnd.x;
			age=fract(cycle)/1.08;
			rnd=hash33(vec3(tag.y,id*45.,floor(cycle)));
			u+=.011*(rnd.y-.5);
			if(bound){
				v-=3.;
				if(pile) u=.5+(u-.5)*.69;
			}
		}else if(rib){
			// Keep each folded lip on a narrow range of take-off times.
			// Otherwise one end can already be falling while the other
			// stretches all the way back to the rising face of the crest.
			u+=(v-.5)*(.016+.018*rnd.z)+.015*(rnd.x-.5);
			age=duration*(.78+.25*v+.35*(rnd.y-.5));
		}else if(spray){
			float group=fine?floor(tag.x/6.)+1317.:tag.x;
			float delay=fine?hash12(vec2(group,id))+.036*scatter.x:rnd.x;
			float cycle=TIME*rate+delay;
			age=fract(cycle)/rate;
			rnd=hash33(vec3(group,id*33.,floor(cycle)));
			u=rnd.x+(fine?.047*(scatter.y-.5):.0);
			if(pile && fine) u=.5+(u-.5)*.81;
		}else if(tuft>.0){
			// Lobes stay rooted in a finite patch of the leading edge.
			u=rnd.x+(u-.5)*(.024+.068*rnd.z)*(1.-.77*v);
			age*=.83+.43*rnd.y;
		}
		float angle=(u-.5)*4.48;
		vec2 radial=axis*cos(angle)+side*sin(angle);
		vec2 along=pile?vec2(radial.y,-radial.x):side;
		vec2 push=pile?radial:axis;
		vec2 offset=pile?radial*.436:side*((u-.5)*INSTANCE_CUSTOM.z);
		vec2 locus=q+offset;
		float t=TIME-age;
		vec4 phase=swell_phase(locus,t);
		float y=breaker_state(phase,salt).x;
		float strength;
		if(pile){
			vec2 pulse=pile_impulse(q,radial,.011,t);
			y+=.011+.173*pulse.x+.012*pulse.y;
			// Start on the outer face of the wider metal band as the
			// water climbs into it. Otherwise the jet emerges through steel.
			offset+=radial*.105*smoothstep(.155,.321,y);
			strength=pulse.x*close;
		}else{
			// Estimate where the shoaling front meets the surveyed slope,
			// correcting for swell phase between datum and launch point.
			float grade=INSTANCE_CUSTOM.w;
			if(sheltered>.0) y+=inland_waves(centre+offset,t,sheltered).x;
			float reach=clamp((y-.072*size_factor)/grade,-1.26,1.26);
			float residual=swell_height(locus+axis*reach,t,.0,salt)-swell_height(locus,t,.0,salt);
			reach+=clamp(residual/(grade+.19),-.36,.36);
			offset+=axis*reach;
			phase=swell_phase(q+offset,t);
			y=breaker_state(phase,salt).x;
			strength=impact_pressure(phase)*smoothstep(.32,.77,salt);
			if(sheltered>.0){
				vec4 wave=inland_waves(centre+offset,t,sheltered);
				y+=wave.x;
				strength+=.85*smoothstep(.064,.238,wave.w+wave.x*2.8)*sheltered;
			}
			strength*=close*smoothstep(-.06,.027,y-grade*reach);
			strength*=.39+.61*smoothstep(-.38,.74,dot(axis,normalize(tide)));
		}
		y+=wake_height(centre+offset);
		float bias=pile?sin(angle):.0;
		// Coherent filaments: the same local packet controls sheet height,
		// the ejection speed of beads and the direction of the spray fan.
		vec2 label=locus+tide*t*.48;
		float tufting=vnoise2(label*6.85);
		float crest=vnoise2(label*2.6);
		float clump=.51+.51*tufting+.33*crest;
		float energy=sqrt(max(.0,strength*size_factor*length_scale));
		float up=(pile?2.74:2.11)*energy*clump;
		float slip=.98*bias+.68*(tufting-.5);
		vec2 outflow=push*(.49+.45*crest)+along*slip;
		if(roller){
			// The decelerated front piles up at the obstacle before
			// splitting left and right. On an incline the returning water
			// folds *down* the slope, through the incoming wave.
			float noise=vnoise2(label*12.1+vec2(v*1.82,id*14.));
			float thrust=up*(fork?(.61+.45*rnd.z):(.39+.30*rnd.z));
			float mass=smoothstep(.016,.35,strength);
			float turn=smoothstep(.23,1.,v);
			float radius=energy*size_factor*(fork?.053:.09)*(.64+.38*crest+.43*noise);
			float forward=pile?.33+.88*turn+.22*tufting:-(.21+.59*turn);
			float sideways=slip*(pile?1.21:.72)+(rnd.x-.5)*(.48+.45*turn);
			offset+=energy*age*(push*forward+along*sideways);
			offset+=push*radius*(pile?.49:-.46);
			float flight=y+age*(thrust-4.905*age);
			vec2 grade=pile?vec2(.0):axis*INSTANCE_CUSTOM.w;
			float contact=catcher(centre,offset,grade,TIME,salt,sheltered);
			float root=1.-smoothstep(.0,.57,v);
			float height=mix(flight,contact-.098*size_factor,root);
			// Rotate the cross section with the leading edge, maintaining
			// an undercut and a cluster of broken tips in its forward arc.
			float angle_r=(pile?1.:-1.)*turn*(1.18+.69*rnd.z);
			float bend=cos(angle_r), lift=sin(angle_r);
			float neck=smoothstep(.15,.57,noise+.13*sin(14.*v+TAU*rnd.x));
			float head=smoothstep(.71,.93,v);
			float roll=sqrt(max(.0,1.-pow(abs(2.*v-1.),2.)));
			float section_r=radius*roll*mix(1.23,.29+.62*neck+.35*head,turn);
			section_r*=.76+.46*hash13(particle+vec3(v,rnd.yz));
			float width=pile?1.:clamp(INSTANCE_CUSTOM.z/1.46,.24,1.);
			float cross_r=section_r*particle.y;
			float across=section_r*particle.x*width*(fork?1.05:1.45);
			offset+=along*across+push*(cross_r*bend);
			height-=cross_r*lift;
			if(!pile) mass*=smoothstep(-.034,.016,height-dot(offset,grade));
			VERTEX=vec3(offset.x,height,offset.y);
			vec2 dir=along*particle.x+push*particle.y*bend;
			vec3 normal=vec3(dir.x,-particle.y*lift,dir.y);
			normal+=vec3(push.x*lift,bend,push.y*lift)*(head-.75*root);
			section=vec4(mat3(VIEW_MATRIX)*normal,section_r);
			bead=VERTEX*27.+vec3(rnd.x*14.,age*9.-TIME*7.1,rnd.y*6.);
			film=vec3(v,mass,5.);
			surface_uv=vec2(height-contact,neck);
		}else if(raft){
			float climb=up*(bound?.37+.25*rnd.x:.69+.38*rnd.x);
			float fall=clamp((age-climb/9.81)*3.5,0.,1.);
			float life=smoothstep(.008,.101,age)*(1.-smoothstep(.56,.92,age));
			float mass=smoothstep(.036,.44,strength)*life*size_factor;
			// Shore backwash pulls the collapsed packets down the bank.
			// The front and the two trailing lobes spread apart in shear.
			float time_out=min(age,.36)+max(age-.36,0.)*(pile?.53:-.79);
			float spread=.017+age*(.064+.058*rnd.z);
			float wing=v==.0?.0:(v<1.5?-1.:1.);
			if(bound){
				// Some air stays trapped in the foot, then spills around the
				// cylinder or runs back through the incoming shore break.
				// The flight and return use the same seed and take-off age.
				spread*=.84;
				float travel=age*(.19+.38*rnd.x);
				vec2 drift=pile?push*(.16+.49*rnd.z)+along*slip*1.57:-axis*(.67+.86*fall)+along*slip;
				offset+=energy*(travel*drift+along*spread*wing+push*(.014+.041*abs(wing)));
			}else{
				offset+=energy*(time_out*(outflow+push*(rnd.z-.37))
					+along*spread*wing+push*spread*abs(wing)*(.47+.23*wing));
				if(!pile) offset-=axis*age*energy*(.49+(.36+.55*rnd.x)*fall);
			}
			float flight=y+age*(climb-4.905*age);
			vec2 grade=pile?vec2(.0):axis*INSTANCE_CUSTOM.w;
			float sea=catcher(centre,offset,grade,TIME,salt,.0);
			// On descent the rising face can overtake the packets before
			// they finish their arc. Flatten the submerged side immediately.
			float landing=smoothstep(-.035,.014,sea-flight)*smoothstep(.0,.088,age);
			float h=max(flight,sea-.002);
			if(!pile && !bound) mass*=smoothstep(-.004,.046,h-dot(offset,grade));
			float size=(.017+.025*rnd.y)*mass*(1.-abs(wing)*.31)*(.91+.47*landing);
			if(bound) size*=1.24;
			float twist=rnd.z*TAU+age*(6.+8.*rnd.y)+wing;
			vec3 shell=particle;
			shell.xy=mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*shell.xy;
			shell*=.89+.35*hash12(particle.xy+particle.z+rnd.xy);
			// Pull apart the flying lobes along their instantaneous velocity.
			// Stop stretching as soon as the moving receiver catches them.
			vec3 heading=vec3(energy*slip,climb-9.81*age,energy*.72);
			vec3 stretch=heading/max(length(heading),.001);
			shell+=stretch*dot(shell,heading)*.35*(1.-landing);
			vec2 xz=(along*shell.x*(1.23+.61*landing)+push*shell.z*(1.+.55*landing))*size;
			// Settle on the local wave at each end. A horizontal patch
			// balanced on the middle sample hangs in mid-air on a slope.
			if(landing>.02 && mass>.026){
				float receiver=catcher(centre,offset+xz,grade,TIME,salt,.0);
				h+=(receiver-sea)*landing;
			}
			h+=size*(shell.y*(1.02-.32*landing)-.11*landing);
			VERTEX=vec3(offset.x+xz.x,h,offset.y+xz.y);
			vec2 radial_n=along*shell.x+push*shell.z;
			section=vec4(mat3(VIEW_MATRIX)*vec3(radial_n.x,shell.y*(1.+landing),radial_n.y),size);
			bead=particle;
			film=vec3(landing,mass,4.);
			surface_uv=rnd.xy*25.+vec2(v,age);
		}else if(rib){
			// An arc is a short curved cylinder across the breaking edge.
			// Its centre follows the launch parabola, its section rotates
			// over the shoulder, and the thin ends pinch out independently.
			float knot=vnoise2(label*13.1+vec2(t*1.26,id));
			float climb=up*(.81+.26*knot+.15*rnd.x);
			float roll=age*9.81/max(.7,climb);
			float angle_r=roll*1.8;
			float rise=age*(climb-4.905*age);
			offset+=age*energy*(push*(.47+.31*roll+.16*rnd.y)+along*slip);
			float neck=sin(PI*v)*smoothstep(.20,.61,knot+.24*sin(17.*v+angle_r));
			float mass=smoothstep(.034,.42,strength);
			float radius=(.014+.030*rnd.z)*neck*mass*energy;
			float cross_x=particle.x*cos(angle_r)-particle.y*sin(angle_r);
			float cross_y=particle.x*sin(angle_r)+particle.y*cos(angle_r);
			offset+=push*radius*cross_x;
			float h=y+rise+radius*cross_y*(.66+.48*knot);
			if(!pile) mass*=smoothstep(-.023,.04,h-dot(offset,axis)*INSTANCE_CUSTOM.w);
			VERTEX=vec3(offset.x,h,offset.y);
			// Include metric displacement along the trajectory. Stretching
			// the rim opens up new holes instead of drawing long streaks.
			bead=vec3(particle.xy,v*2.)+vec3(offset.x,h,offset.y)*19.;
			film=vec3(neck,mass,3.);
			surface_uv=rnd.xy*23.+vec2(v*.43,age);
		}else if(spray){
			float climb=up*(.66+.68*rnd.y);
			float lateral=hash12(rnd.yz*87.3)-.5;
			vec2 drift=outflow+push*(1.58*rnd.z-.28)+along*2.14*lateral;
			if(fine){
				climb=up*(.55+.67*rnd.y+.27*scatter.z);
				drift=outflow+push*(.83*rnd.z-.23+.47*(scatter.x-.5))+along*(1.32*lateral+.51*(scatter.z-.5));
			}
			drift*=energy;
			if(mist){
				y+=.126*up*energy;
				offset+=.111*outflow*energy;
				climb*=.58;
				drift=drift*.63+tide*.37;
			}
			// Small beads lose forward momentum to air and drift with
			// the wind. Heavy drop and re-entry paths stay ballistic.
			vec2 accel=(mist || fine)?tide*.62-drift*(.29+.23*scatter.z):tide*.19;
			vec2 pos=offset+age*(drift+age*accel);
			float h=y+age*(climb-4.905*age);
			vec2 slope=pile?vec2(0.):axis*INSTANCE_CUSTOM.w;
			// Only descending beads or beads near the interface need a
			// receiver probe. A crown performs its own crossing solve.
			float head=.0;
			float size=smoothstep(.054,.49,strength)*size_factor;
			if(crown){
				// Reconstruct the downward crossing of the parent's parabola.
				// Only the near tier and the first 16 heavy droplets pay for it.
				float tau=clamp(2.*climb/9.81,.0,.95);
				for(int i=0;i<2;i++){
					vec2 at=offset+tau*(drift+tau*accel);
					float receiver=catcher(centre,at,slope,t+tau,salt,sheltered);
					tau=(climb+sqrt(max(.0,climb*climb+19.62*(y-receiver))))/9.81;
				}
				float life=clamp((age-tau)/.184,.0,1.);
				size*=smoothstep(1.3,2.64,climb)*(1.-smoothstep(4.,8.,distance_m));
				float arc=UV.x*TAU;
				vec2 dir=vec2(cos(arc),sin(arc));
				float finger=vnoise2(dir*2.71+rnd.xy*8.1);
				float radius=size*(.012+.141*life+.038*v);
				pos=offset+tau*(drift+tau*accel)+radius*dir;
				head=catcher(centre,pos,slope,TIME,salt,sheltered);
				float rise=size*sin(PI*life);
				h=head-.018+v*rise*(.044+.077*finger);
				if(!pile) rise*=smoothstep(.0,.044,head-dot(pos,slope));
				VERTEX=vec3(pos.x,h,pos.y);
				film=vec3(v*.72,rise,0.);
				surface_uv=dir*3.61+rnd.yz+life;
			}else{
				vec3 speed=vec3(drift.x,climb-9.81*age,drift.y);
				vec3 travel=speed/max(length(speed),.001);
				float scale=(.0035+.0082*rnd.z*rnd.z)*size;
				scale*=smoothstep(.13,.56,length((MODELVIEW_MATRIX*vec4(pos.x,h,pos.y,1.)).xyz));
				scale*=smoothstep(.0,.024,age)*(1.-smoothstep(.86,1.,age*rate));
				if(size>.0 && (!pile || h<.69)){
					head=catcher(centre,pos,slope,TIME,salt,sheltered);
					scale*=smoothstep(-.014,.027,h-head);
				}
				if(mist) scale*=.57;
				if(fine){
					vec3 vel=(MODELVIEW_MATRIX*vec4(speed,.0)).xyz;
					vec2 dir=vel.xy/max(.001,length(vel.xy));
					vec2 xy=particle.x*vec2(dir.y,-dir.x)+dir*particle.y*(1.+.39*length(vel.xy));
					scale*=(.22+.59*scatter.y);
					VERTEX=vec3(pos.x,h,pos.y)+scale*mat3(INV_VIEW_MATRIX)*vec3(xy,.0);
					bead=vec3(particle.xy,scatter.z);
					film=vec3(.0,strength,2.);
				}else{
					vec3 shape=particle+travel*dot(particle,travel)*min(2.03,length(speed)*.57);
					VERTEX=vec3(pos.x,h,pos.y)+scale*shape;
					bead=particle;
					film=vec3(.0,strength,1.);
				}
			}
		}else{
			float extra=tuft*(.047+.245*rnd.x);
			float tip=vnoise2(label*20.8+vec2(id,1.3*t));
			float turn=salt*smoothstep(.33,1.,v);
			float lift=age*(up*(.56+.44*tip+extra+.07*turn)-4.905*age);
			// Turn away from the wall at the lip, while the foot remains
			// submerged. Gravity folds the thin leading edge back over.
			vec2 reach=push*(.36+v*v*(.64+extra)+.39*tip)+along*(slip+.81*tuft*(rnd.y-.5));
			offset+=reach*(age*energy);
			offset+=turn*energy*(push*.048+along*.057*(tip-.5));
			float h=y+lift-(.065*(1.-v)+.043*(1.-strength))*size_factor;
			if(pile && v<.34){
				float contact=catcher(centre,offset,vec2(.0),TIME,salt,sheltered);
				h=mix(contact-.063,h,smoothstep(.0,.32,v));
				strength*=smoothstep(-.016,.093,h-contact);
			}
			VERTEX=vec3(offset.x,h,offset.y);
			film=vec3(v,strength,0.);
			section.w=tuft;
			// A separate, metric coordinate keeps tears small even when
			// the sheet stretches from the collar to a fast-moving crest.
			bead=vec3(offset.x,h,offset.y)*22.+vec3(id,-TIME*1.4,id);
			// Launch coordinates follow the ejected patch as it curls.
			// Gradually stretch the holes along the falling edge.
			surface_uv=(locus+.38*offset)*vec2(19.,24.)+vec2(h*13.+id*42.,-t*16.1);
		}
	}
}

void fragment(){
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(n,VIEW)<0.) n=-n;
	if(film.z>3.5 && film.z<5.5){
		vec3 rounded=section.xyz;
		if(dot(rounded,VIEW)<0.) rounded=-rounded;
		n=normalize(n*.32+rounded);
	}
	float rim=1.-clamp(abs(dot(VIEW,n)),0.,1.);
	float white=.92;
	float alpha=1.;
	float scatter=.0;
	float shade=1.;
	if(film.z>5.5){
		// A mottled interior and a broken bubble rim share one drifting
		// material coordinate. Losing water exposes the thin walls between
		// bubbles first. Fade their contrast before they reach subpixel size.
		vec2 p=surface_uv*9.7;
		float pixel=max(length(dFdx(p)),length(dFdy(p)));
		if(film.y<.009) discard;
		float lobe=fleck_noise(p);
		float grain=fleck_noise(p*3.26+lobe*1.43);
		float curl=vnoise3(section.xyz*46.+lobe*2.54+grain);
		vec2 eddy=p*10.7+vec2(lobe+curl,grain-curl)*3.96;
		vec3 cell=bubble_distances(eddy,pixel*10.7);
		float detail=1.-smoothstep(.18,.83,pixel*10.7);
		float fleck=fleck_noise(p*11.3+curl*2.3);
		float air=.38*lobe+.25*grain+.22*curl+.15*fleck;
		float pores=1.-smoothstep(.06,.28,cell.y);
		float lace=smoothstep(.40,.71,air+.042*bead.x-.057*bead.y);
		float wall=mix(.46,pores,detail*.35);
		float body=bead.z*(1.-smoothstep(.12,.58,film.x));
		alpha=film.y*(lace*(.09+.48*wall+.53*fleck)+body*.11);
		if(alpha<.017) discard;
		scatter=lace*wall;
		white=clamp(.14+.39*lace+.16*wall+.40*air-.23*body,.0,1.);
		shade=.59+.41*smoothstep(.18,.73,air);
		n=normalize(n+vec3(grain-lobe,lobe-wall,wall-grain)*.51);
	}else if(film.z>4.5){
		if(film.y<.008) discard;
		// Use the local chord through the rolled edge. Dense aerated
		// centres occlude the hardware behind them. The ragged margin
		// thins into small, partially transparent bubbles.
		float chord=2.*section.w*max(.085,1.-rim);
		float water=1.-exp(-10.*chord);
		float whorl=vnoise3(bead);
		float bubbles=vnoise3(bead*3.63+1.6*whorl);
		float pits=vnoise3(bead*9.4+1.4*bubbles);
		float air=.45*whorl+.32*bubbles+.23*pits;
		float torn=smoothstep(.22,.83,film.x);
		float pores=smoothstep(.31+.18*torn,.62+.14*torn,air+.07*surface_uv.y);
		float thick=water*(1.-.78*torn);
		alpha=film.y*mix(.65*pores,.70,thick)*(.53+.47*smoothstep(.2,.59,air));
		alpha*=(1.-.73*smoothstep(.82,1.,film.x))*smoothstep(-.044,.06,surface_uv.x);
		alpha*=.5+.5*smoothstep(.0,.32,1.-rim);
		if(alpha<.018) discard;
		scatter=smoothstep(.07,.53,film.x)*smoothstep(.35,.72,air);
		white=clamp(.08+.77*scatter+.17*pores+.13*rim-.10*thick,.0,1.);
		shade=.73+.27*smoothstep(.05,.71,film.x);
		n=normalize(n+vec3(pits-bubbles,whorl-pits,bubbles-whorl)*(.29+.61*scatter));
	}else if(film.z>2.5){
		if(film.y<.012) discard;
		// Churn and cavities live in the packet's own rotating coordinates.
		// Keep both the front and rear surface partially transmissive.
		vec3 cell=bead*2.6+vec3(surface_uv,film.x);
		float density=vnoise3(cell);
		float fleck=vnoise3(cell*3.1+density);
		float bubbles=vnoise3(cell*7.42+fleck);
		float froth=.38*density+.39*fleck+.23*bubbles;
		float pores=smoothstep(.393,.685,froth);
		alpha=film.y*pores*(.62+.15*rim);
		if(film.z<3.5) alpha*=smoothstep(.0,.63,film.x);
		else{
			float water=1.-exp(-29.*section.w*(1.-rim));
			alpha=mix(alpha,.65*film.y,water*(.61-.23*film.x))*(.87+.13*film.x);
			float edge=length(bead)+(.51-fleck)*.31+(.49-bubbles)*.19;
			alpha*=(1.-smoothstep(.69,1.029,edge))*(1.-.74*film.x*smoothstep(.46,.88,edge));
			shade=.67+.33*clamp(bead.y+.53,.0,1.);
			scatter=water*pores;
		}
		if(alpha<.022) discard;
		white=.17+.74*smoothstep(.31,.69,froth+.063*rim);
		n=normalize(n+.47*vec3(fleck-bubbles,density-fleck,bubbles-density));
	}else if(film.z<.5){
		float noise=vnoise2(surface_uv);
		float fine=vnoise2(surface_uv*3.16+noise*3.1);
		float pores=vnoise2(surface_uv*6.68+fine*1.23);
		float holes=.43*noise+.34*fine+.23*pores;
		float threshold=.18+.53*film.x-.041*film.y;
		alpha=smoothstep(threshold,threshold+.16,holes)*smoothstep(.09,.47,film.y);
		alpha*=mix(.62,.85,rim)*(1.-smoothstep(.74,1.,film.x));
		if(close_breakup && film.x>.1 && dot(bead,bead)>.0 && length(VERTEX)<8.){
			float stretch=smoothstep(.1,.48,film.x)*(1.-smoothstep(5.,8.,length(VERTEX)));
			float lace=vnoise3(bead+noise);
			float cells=vnoise3(bead*2.76+lace);
			float open=smoothstep(.39,.65,lace*.54+cells*.46);
			alpha*=mix(1.,open,stretch);
			alpha*=1.-stretch*smoothstep(.33,.94,film.x)*(.32+.24*section.w);
			n=normalize(n+stretch*vec3(cells-lace,noise-cells,lace-noise)*.64);
			holes+=stretch*(.29*cells+.24*lace-.18);
		}
		if(alpha<.017) discard;
		n=normalize(n+vec3(pores-fine,noise-pores,fine-noise)*.46);
		white=.093+.81*smoothstep(.34,.86,holes+.11*film.x+.076*rim);
		shade=.70+.30*smoothstep(.06,.57,film.x);
	}else if(film.z>1.5){
		float r2=dot(bead.xy,bead.xy);
		n=normalize(vec3(bead.xy,sqrt(max(.001,1.-r2))));
		white=.24+.39*bead.z+.22*smoothstep(.12,.64,r2);
		alpha=.78*(1.-smoothstep(.26,1.,r2));
	}else{
		// Project onto the plane perpendicular to this viewing ray. The
		// octahedral carrier encloses the softer, rounded drop silhouette.
		vec3 ray=mat3(VIEW_MATRIX)*bead;
		vec3 radial=(ray-VIEW*dot(ray,VIEW))*1.62;
		float r2=dot(radial,radial);
		n=normalize(radial+VIEW*sqrt(max(.001,1.-r2)));
		white=.39+.53*min(r2,1.);
		alpha=.85*(1.-smoothstep(.33,1.,r2));
	}
	// The strip extends below its launch point so a trough can't open
	// a gap. Seen from the water that overlap would form a white hoop
	// around every pile. Keep only broken air pockets and falling drops.
	float wet=0.;
	if(CAMERA_POSITION_WORLD.y<.63){
		vec2 p=CAMERA_POSITION_WORLD.xz+origin;
		float salt=smoothstep(22900.,23900.,p.y);
		float level=bank_level(p,TIME,0.,salt,lake_fade(salt,0.))+wake_height(p);
		// Fade over the last near-clip distance, ahead of the crossing.
		wet=smoothstep(-.062,-.008,level-CAMERA_POSITION_WORLD.y);
		float pockets=smoothstep(.53,.89,white)*smoothstep(.06,.37,film.x);
		float visible=mix(.24*pockets,.55,min(1.,film.z))*exp(-length(VERTEX)*.53);
		alpha*=mix(1.,visible,wet);
	}
	NORMAL=dot(n,VIEW)<0.?-n:n;
	ALBEDO=mix(vec3(.024,.086,.094),vec3(.72,.82,.83),white)*mix(vec3(1.),vec3(.3,.65,.76),wet)*shade;
	float sky=clamp((mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n)).y*.8+.28,.0,1.);
	EMISSION=vec3(.11,.143,.16)*(.43*rim+.67*sky)*(.52+.41*min(2.,film.z))*(1.-.87*wet)*shade;
	BACKLIGHT=vec3(.12,.24,.26)*scatter*(1.-wet);
	ALPHA=alpha;
	ROUGHNESS=.082+.29*white;
	SPECULAR=.42;
}
