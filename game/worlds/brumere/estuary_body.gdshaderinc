#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/shallows.gdshaderinc"
#include "res://worlds/jing/psrdnoise2.gdshaderinc"
#include "estuary_level.gdshaderinc"
#include "res://shaders/ripple_spectrum.gdshaderinc"
#include "froth.gdshaderinc"
#include "rapid_air.gdshaderinc"
#include "res://shaders/dive_surface.gdshaderinc"
#include "res://shaders/dive_flux.gdshaderinc"
#include "receiver_flux.gdshaderinc"
#include "shore_optics.gdshaderinc"
uniform vec2 survey;
uniform int packet_count=0;
uniform vec4 packets[6];
uniform sampler2D elevation : repeat_enable, filter_nearest;
varying vec2 bed;
varying float ridge;
varying vec4 inland;
varying vec2 obstacle;
varying vec2 rapid_slope;

varying float support_y;

// Sub-mesh rings radiate from each impact in the frame of the current.
// Propagate the crests at phase speed and the Gaussian envelopes at
// group speed, d(omega)/dk for omega² = g*k + sigma/rho*k³. Sum signed
// gradients, including the envelope derivative, before computing light.
vec2 impact_ripples(vec2 p,float pixel,out float cloud){
	vec2 slope=vec2(.0);
	cloud=.0;
	const vec3 k=vec3(22.4,36.8,57.6);
	vec3 w=sqrt(k*(9.81+.000073*k*k));
	vec3 speed=(9.81+.000219*k*k)/(2.*w);
	vec3 weights=vec3(.0045,.0033,.0019)*(1.-smoothstep(vec3(.51),vec3(2.63),k*pixel));
	for(int i=0;i<packet_count;i++){
		vec4 hit=packets[i];
		vec2 d=p-hit.xy;
		float r=length(d);
		float t=hit.z;
		if(r>.65+.40*t || r<.001) continue;
		// Resolve the radial wall of a small impact faster than the
		// main packet, then send its signed crest and trough outwards.
		bool returning=hit.w>=2.;
		if(returning)hit.w-=2.;
		// Light scattered by air under the crest. Each packet already
		// travels in the solver's current. Let the plume expand before
		// the bubbles reach the free surface and drain away.
		if(t<1.17 && hit.w>.0 && r<.57 && pixel<.052){
			float reach=(returning?.059:.182)+(returning?.16:.32)*sqrt(t);
			float q=r/reach;
			float age=smoothstep(.01,.12,t)*(1.-smoothstep(.26,1.17,t));
			float core=exp(-q*q*2.3);
			float roll=exp(-17.*(q-.82)*(q-.82));
			cloud+=(core+.61*roll)*age*min(1.,hit.w*(returning?3.1:.91));
		}
		if(returning && t<.54 && r<.33 && pixel<.018){
			float radius=.022+.052*sqrt(min(1.,t/.117));
			float bowl=(1.-smoothstep(.0,radius,r))*smoothstep(.0,.022,t)*(1.-smoothstep(.055,.129,t));
			float u=(r-.033-.39*t)*85.;
			float crest=sin(u)*exp(-.10*u*u)*smoothstep(.012,.067,t)*(1.-smoothstep(.19,.54,t));
			float slope_r=1.88*bowl-1.27*crest;
			// A clump hit was injected with amplitude .0049 * lift.
			// The tip is below field resolution, so its return only
			// contributes an optical wave and adds no extra momentum.
			if(t>.18){
				float lift=hit.w*.062/.0049;
				float dt=t-TIP_RETURN*sqrt(1.45+2.58*smoothstep(.72,2.89,lift));
				float ring=(r-.008-.32*dt)*161.;
				slope_r-=.84*sin(ring)*exp(-.17*ring*ring)*smoothstep(.0,.021,dt)*(1.-smoothstep(.081,.175,dt));
			}
			slope_r*=smoothstep(.0,.018,r);
			slope+=d/r*slope_r*min(hit.w,.31)*(1.-smoothstep(.004,.018,pixel));
		}
		if(r<.024)continue;
		vec3 phase=k*(r-.108)-w*t;
		vec3 width=vec3(.104,.081,.062)+t*vec3(.082,.059,.05);
		vec3 q=(r-.108-t*speed)/width;
		vec3 amp=weights*exp(-.5*q*q-t*vec3(.42,.57,.74));
		float fade=smoothstep(.025,.107,r)*smoothstep(.0,.093,t)*(1.-smoothstep(1.59,2.65,t));
		float radial=dot(amp,k*cos(phase)-sin(phase)*q/width);
		slope+=d*(hit.w*fade*radial/(r*sqrt(1.+3.14*r)));
	}
	return slope;
}

// Sample the same diagonal as the collision triangles, not a bilinear
// average. Only the inner stream window is guaranteed to have 4 m cells.
float floor_height(vec2 p){
	vec2 tile=floor(p*.25);
	vec2 f=fract(p*.25);
	float dir=1.;
	if(f.x+f.y>1.){
		tile+=1.;
		f=1.-f;
		dir=-1.;
	}
	vec2 step_uv=1./vec2(textureSize(elevation,0));
	vec2 uv=(tile+.5)*step_uv;
	float a=textureLod(elevation,uv,0.).r;
	float b=textureLod(elevation,uv+vec2(step_uv.x*dir,0.),0.).r;
	float c=textureLod(elevation,uv+vec2(0.,step_uv.y*dir),0.).r;
	return a+dot(vec2(b,c)-a,f);
}

void vertex() {
	// First 6 m at 8.33 cm. Snapping by 25 cm moves exactly three cells,
	// so the shoreline does not crawl when the grid follows the camera.
	vec2 i = round(abs(VERTEX.xz)*(192./5500.));
	vec2 outer = max(vec2(0.),i-136.);
	vec2 metre=min(i,vec2(72.))/12.+max(vec2(0.),i-72.)*.25;
	VERTEX.xz = sign(VERTEX.xz)*(metre+5464.*pow(outer/56.,vec2(4.)));
	bed = (MODEL_MATRIX*vec4(VERTEX,1.)).xz+origin;
	// A conservative frustum test before the per-vertex terrain, crest
	// and rock probes. The margin covers an adjacent triangle, the maximum
	// vertical excursion, and the displacement along the camera forward axis.
	vec4 clip=PROJECTION_MATRIX*(MODELVIEW_MATRIX*vec4(VERTEX,1.));
	float margin=2.2+max(abs(PROJECTION_MATRIX[0].x),abs(PROJECTION_MATRIX[1].y))*1.82;
	float grid_index=max(i.x,i.y);
	bool outside=grid_index<136. && max(abs(clip.x),abs(clip.y))>clip.w+margin;
	if(outside){
		support_y=-20.;
		inland=vec4(.0);
		obstacle=vec2(.0);
		ridge=.0;
		rapid_slope=vec2(.0);
	}else{
		// Within the fine grid, both 0.25 m snap and terrain edges divide
		// exactly into the grid pitch. The split diagonals also coincide.
		// Sample three soundings per vertex instead of per shaded pixel.
		support_y=max(i.x,i.y)<=136.?floor_height(bed):-20.;
		float distance_m = distance(bed,CAMERA_POSITION_WORLD.xz+origin);
		float wake;
		vec4 wave;
		vec2 growth;
		ridge=estuary_level(bed,distance_m,wave,growth,wake);
		inland=wave;
		obstacle=growth;
		vec2 shelf=chute_coord(bed);
		float rapid=chute_weight(shelf);
		rapid_slope=vec2(0.);
		if(rapid>.0){
			// Interpolate the centred differences. Screen derivatives of
			// steep rollers would expose a flat normal on every triangle.
			vec2 d=vec2(.073,.0);
			float x=chute_height(shelf+d,TIME,chute_sample(shelf+d))-chute_height(shelf-d,TIME,chute_sample(shelf-d));
			float z=chute_height(shelf+d.yx,TIME,chute_sample(shelf+d.yx))-chute_height(shelf-d.yx,TIME,chute_sample(shelf-d.yx));
			rapid_slope=(ACROSS*x+DOWNSTREAM*z)*(rapid/.146);
		}
		VERTEX.y += ridge+wake;
	}
}

void fragment() {
	if(FRONT_FACING){
	// Short cross-chop in the estuary, quieter sheltered pools inland.
	float salt = smoothstep(22900.,23900.,bed.y);
	float near_field = 1.-smoothstep(20.,156.,length(VERTEX));
	float t = TIME;
	// The river is straight in (distance from centreline, chainage).
	// Translate in this frame, so a floating tuft can follow the bends
	// indefinitely without stretching the surface or resetting its age.
	vec2 theta=vec2(.00094,.0031)*bed.y;
	float channel_x=river_x+dot(sin(theta),vec2(535.,98.));
	float current=1.-smoothstep(54.,148.,abs(bed.x-channel_x));
	float bend=dot(cos(theta),vec2(.5029,.3038));
	vec2 stream = vec2(bed.x-channel_x,bed.y-river_speed*t);
	// Long estuary swell and oblique reflections remain distinct from the
	// capillary ripples, which die away before they are subpixel.
	vec2 field = bed-jetty;
	// Use the much slower drift of the sheltered water, including
	// when following a ripple across an origin shift.
	vec2 p = field-tide*t*mix(.17,1.,smoothstep(22600.,23500.,bed.y));
	vec4 phase = swell_phase(field,t);
	// At survey height the interference of perfectly periodic waves becomes
	// a bright grid. Vary the wavefronts coherently over a few wavelengths.
	float horizon = smoothstep(38.,145.,-VERTEX.z)*salt;
	if (horizon>.001) {
		vec2 gust = vec2(fleck_noise(p*.072),fleck_noise((field+tide*t)*.045))-.5;
		phase += vec4(gust,gust.x-gust.y,gust.y+gust.x)*horizon*6.4;
	}
	vec4 sea = sin(phase);
	float swell = dot(sea,vec4(.32,.33,.21,.14));
	// The tidal swell persists through a lull. Wind changes short waves
	// and reflected detail without moving the collision waterline.
	float wind = clamp(fleck_noise(p*.064)*(.53+.82*planet_wind.w)+.26*planet_wind.w,0.,1.);
	float long_wave = long_chop(p*vec2(.49,1.41)+swell*.35);
	float cross_wave = long_chop((field+tide*t*.34).yx*vec2(1.5,.62)+long_wave*.43);
	float unresolved=.0;
	float ripple = 0.;
	vec2 chop = vec2(0.);
	float foam = 0.;
	// One pixel in horizontal metres. Interpolating absolute atlas
	// coordinates at 24 km quantises nearby slopes to 2 mm steps.
	vec2 dx=(mat3(INV_VIEW_MATRIX)*dFdx(VERTEX)).xz;
	vec2 dy=(mat3(INV_VIEW_MATRIX)*dFdy(VERTEX)).xz;
	float pixel=length(abs(dx)+abs(dy));
	// Convert the mesh displacement back to a world-space surface slope.
	// Using the local variable field avoids subtracting large map positions.

	float det=dx.x*dy.y-dx.y*dy.x;
	vec2 lift=(dFdx(obstacle.x)*vec2(dy.y,-dy.x)+dFdy(obstacle.x)*vec2(-dx.y,dx.x))
		*sign(det)/max(.00000004,abs(det));
	lift+=rapid_slope;
	float resolved=1.-smoothstep(.037,.19,pixel);
	float depth=12.;
	float local=1.-smoothstep(91.,131.,distance(bed,survey));
	vec2 shelf=chute_coord(bed);
	float rapid=chute_weight(shelf);
	local=max(local,rapid);
	vec4 hit=wake_sample(bed);
	float cloud=.0;
	if(packet_count>0 && pixel<.107) hit.yz+=impact_ripples(bed,pixel,cloud);
	// Read the signed sum only after the sources have interfered. A
	// crossing moving ridge is coherent over several centimetres, while
	// the wind-driven normal map would otherwise mask its reflection.
	float front=smoothstep(.006,.088,length(hit.yz)+1.24*abs(hit.x)+3.7*abs(hit.w));
	vec2 moving = p;
	float aeration=0.;
	float bubbles=0.;
	float wash=0.;
	vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 up=VIEW_MATRIX[1].xyz;
	float path=max(.0,opaque_z(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z)/max(.06,VIEW.z);
	float below=path*max(.025,eye.y);
	vec3 rim=vec3(.0);
	if(near_field>.4 && path<.135 && pixel<.072){
		rim=bank_normal(VERTEX,mat3(VIEW_MATRIX),PROJECTION_MATRIX,INV_PROJECTION_MATRIX,pixel);
		rim*=1.-smoothstep(.025,.082,pixel);
	}
	float contact=(1.-smoothstep(.004,.135,path))*(1.-smoothstep(.019,.072,pixel));
	if(near_field>.001){
		if(local>0.){
			float floor_y=dot(VERTEX,VERTEX)<441.?support_y:floor_height(bed);
			depth=mix(12.,max(0.,ridge-floor_y+hit.x),local);
		}
		// Intermittent swash breaks into flecks as the depth falls below
		// a wave height. The soil shader retains a wet lip above this line.
		if(depth<.64){
			float lace=long_chop(p*vec2(8.,11.));
			float edge=1.-smoothstep(.02,.43,depth+.15*(lace-.5));
			aeration=edge*mix(.17,.43,salt)*(.45+.5*lace+.34*swell);
			if(salt<.56){
				// An intermittent low lip on the rising face. The short
				// return flow drags the remaining fragments away from land.
				float climb=smoothstep(.043,.22,inland.w+inland.x*2.8);
				float bank=1.-smoothstep(.03,.24,depth);
				float swash=bank*climb;
				aeration=mix(aeration,edge*(.023+.13*lace)+swash*(.41+.38*lace),1.-smoothstep(.0,.56,salt));
				moving+=tide*bank*inland.w*1.6;
				chop+=inland.yz*swash*1.38;
			}
			if(salt>.32){
				float strike=impact_pressure(phase);
				float residual=spent_surf(phase,tide);
				float collapse=1.-smoothstep(.05,.63,depth+.18*(lace-.5));
				float spent=impact_pressure(phase-OMEGA*.48);
				float rim_depth=depth+.084*(lace-.5);
				float bore=1.-smoothstep(.014,.13,abs(rim_depth-.093));
				wash=collapse*(.06+.54*strike+.21*residual+.44*spent)
					+bore*(.61*strike+.25*spent);
				wash*=smoothstep(.32,.77,salt);
				// Translate foam shoreward with the bore. The backwash
				// stretches those same cells seaward as the head recedes.
				moving-=tide*collapse*(.24*spent+.19*swell);
				chop+=normalize(tide)*bore*(strike*.18-.115*spent);
				aeration=max(aeration,wash);
			}
		}
		// The same 8 m pitch as the iron piles, with a wider final gallery.
		vec2 q = field;
		if(abs(q.x)<19. && abs(q.y-64.)<69.){
			float post = clamp(round(q.y*.125),0.,16.);
			vec2 to = pile_offset(q);
			float r = length(to);
			if(r<3.85) {
				// Cylinder streamfunction in the tidal frame. The transverse
				// coordinate vanishes at the pile wall. Material approaching the
				// upstream face splits to either side before shedding in its lee.
				vec2 axis=normalize(tide);
				vec2 side_axis=vec2(axis.y,-axis.x);
				float aft=dot(to,axis);
				float side=dot(to,side_axis);
				float influence=1.-smoothstep(2.4,3.85,r);
				float wall=.425*.425/max(.181,r*r);
				float swirl=sin(4.45*(aft-length(tide)*t*.79)+post);
				float trail=smoothstep(.23,.85,aft)*(1.-smoothstep(1.2,3.76,aft));
				float shear=side*(1.-wall)-.27*swirl*trail;
				moving+=influence*(axis*(wall*aft)+side_axis*(shear-side));
				trail*=1.-smoothstep(.09,.64,abs(abs(shear)-.30));
				float residual=spent_surf(phase,tide);
				float contact_air=.0;
				if(r<2.08){
					vec2 dir=to/max(.1,r);
					float gap=max(.0,r-.425+.125*(long_wave-.5)+.087*(cross_wave-.5));
					vec2 pulse=pile_impulse(q-to,dir,gap,t);
					float fade=1.-smoothstep(.42,1.48,gap);
					float back=fade*pulse.y;
					contact_air=(1.-smoothstep(.03,.34,gap))*(.082+1.04*pulse.x)
						+back*(.84+.28*cross_wave)+.29*pulse.x*fade;
					moving-=dir*(.22*back)+side_axis*(.34*side*back);
					chop+=dir*(.14*pulse.x*fade-.094*back);
				}
				wash=max(wash,contact_air+trail*influence*(.26+.38*residual));
				aeration=max(aeration,wash);
				chop+=side_axis*(.08*swirl*trail*influence);
			}
		}
		// Short waves run over the swell, with independent dispersion.
		// Filter each band in metres per pixel before it becomes glitter.
		if(resolved>.001){
			vec4 kx=vec4(1.77,-1.92,4.22,2.17);
			vec4 kz=vec4(2.34,3.85,4.13,9.50);
			vec4 weight=1.-smoothstep(vec4(.24,.17,.118,.074),vec4(.52,.35,.23,.15),vec4(pixel));
			vec4 short_phase=field.x*kx+field.y*kz+t*vec4(5.37,6.49,7.61,9.78)
				+vec4(swell,cross_wave,long_wave,long_wave+cross_wave)*vec4(1.4,3.1,3.65,4.22);
			vec4 tilt=cos(short_phase)*vec4(.023,.014,.008,.0045)*weight;
			chop+=vec2(dot(kx,tilt),dot(kz,tilt))*mix(.22,1.,salt)*(.41+.83*wind)*resolved;
			// Derivatives of the advected field carry the small wavelets
			// along with the foam and the current around each pier.
			vec2 deriv;
			// Transport capillaries on the same local current as the foam.
			// Phase is continuous on a rebase. Filter into specular spread
			// when individual ripples no longer cover a whole pixel.
			// Blend slopes, not coordinates: interpolating charts across
			// the shear layer would stretch a metre of ripples for miles.
			vec2 drift=vec2(.067*long_wave,.084*cross_wave);
			float run=max(rapid,current);
			vec4 fine_wave=vec4(0.);
			if(run<1.) fine_wave=ripple_band(moving+drift,.60*pixel,t);
			if(run>.0){
				vec2 label=rapid>.0 ? shelf-vec2(.0,t*1.29) : vec2(stream.x,travel_coordinate(bed.y)-river_speed*t);
				vec4 swept=ripple_band(label+drift,.60*pixel,t);
				swept.xy=rapid>.0 ? ACROSS*swept.x+DOWNSTREAM*swept.y : vec2(swept.x,swept.y-swept.x*bend);
				fine_wave=mix(fine_wave,swept,run);
			}
			float wind_lane=smoothstep(.27,.78,.71*wind+.29*cross_wave);
			float energy=mix(.49+.34*wind_lane,1.07,salt)*(.46+.84*wind)+.52*rapid+.22*current;
			chop+=fine_wave.xy*energy;
			unresolved=fine_wave.z*energy;
			ripple=fine_wave.w*.32*resolved;
			if(current>.001){
				// Cross-stream drift and travelling eddies break up long,
				// unnaturally straight lines of bubbles on the open reach.
				stream.y=travel_coordinate(bed.y)-river_speed*t;
				vec2 turn=sin(vec2(dot(stream,vec2(1.05,.93)),dot(stream,vec2(-.81,1.48))));
				stream+=vec2(.31*(turn.x+.45*turn.y),.22*turn.y);
				// Shear along the banks with bounded deformation. Alternate
				// the faster core and slower edge labels before they stretch.
				float slow=(1.-current)*.78+.22*(1.-smoothstep(.05,1.1,depth));
				float cycle=fract(t*.25);
				vec2 a=stream+vec2(0.,river_speed*4.*slow*(cycle-.5));
				vec2 b=stream+vec2(0.,river_speed*4.*slow*(fract(cycle+.5)-.5));
				float blend=smoothstep(.0,.5,abs(cycle-.5));
				vec2 g2;
				float rolling=psrdnoise(a*vec2(4.5,1.41)+cross_wave*.32,vec2(0.),t*.46,deriv);
				if(slow>.001){
					float second=psrdnoise(b*vec2(4.5,1.41)+cross_wave*.32,vec2(0.),t*.46,g2);
					rolling=mix(rolling,second,blend);
					deriv=mix(deriv,g2,blend);
				}
				vec2 grad=deriv*vec2(.026,.013);
				chop+=vec2(grad.x,grad.y-grad.x*bend)*current*resolved;
				ripple=mix(ripple,rolling*resolved,current);
				float strand=mix(fleck_noise(a*vec2(5.36,.79)+.27*rolling),
					fleck_noise(b*vec2(5.36,.79)+.27*rolling),blend);
				float patches=fleck_noise(stream*vec2(.56,.31)+rolling*.18);
				float crest=smoothstep(.33,.84,rolling+.25*(strand-.5));
				float air=current*(.11+.89*smoothstep(.42,.78,patches));
				float broken_tip=smoothstep(.026,.098,inland.x+.26*inland.w);
				aeration=max(aeration,air*(.48*smoothstep(.56,.88,strand)+.34*crest+.31*broken_tip));
			}
		}
		// Two scales of air: moving white streaks and the submerged,
		// broken train which outlives them (Crest OceanFoam).
		// Compression must coincide with a local crest. A long swell
		// alone should not turn the entire windward face into foam.
		float compression=dot(sea,vec4(.03,.12,.29,.56));
		float breaker=smoothstep(.39,.88,.53*swell+.47*compression+(.5-cross_wave)*.43)*salt;
		if(breaker>.03){
			float comb=fleck_noise(p*vec2(2.5,4.83)+long_wave*2.64);
			breaker*=smoothstep(.16,.78,comb+.22*ripple);
			wash=max(wash,breaker);
		}
		if(obstacle.y>.001){
			float run=breaker_state(phase,salt).y+smoothstep(.041,.23,inland.w+2.3*inland.x);
			wash=max(wash,obstacle.y*(.12+.88*run));
			aeration=max(aeration,wash);
		}
		aeration=max(aeration,breaker*.92);
		if(aeration>.015){
			float cell=fleck_noise(moving*vec2(6.7,4.8)+ripple);
			float grain=fleck_noise(moving*36.3+cell);
			if(current>.001){
				float channel_cell=fleck_noise(stream*vec2(6.7,4.8)+ripple);
				cell=mix(cell,channel_cell,current);
				grain=mix(grain,fleck_noise(stream*36.3+channel_cell),current);
			}
			float small=mix(.5,grain,1.-smoothstep(.009,.034,pixel));
			float fleck=.45*cell+.55*small;
			float air=clamp(aeration,0.,1.);
			float cluster=fleck_noise(moving*vec2(2.87,4.92)+.43*ripple+cell*.31);
			if(current>.001) cluster=mix(cluster,fleck_noise(stream*vec2(3.6,.89)+.47*cell),current);
			float broken_air=air*(.38+.62*smoothstep(.14,.87,cluster+.19*ripple));
			foam=smoothstep(.65-.26*broken_air,.84-.31*broken_air,fleck)*broken_air;
			bubbles=broken_air*smoothstep(.21,.71,cell)*(.39+.47*small);
			if(wash>.015 && pixel<.044){
				// In the surf the foam contains suspended air, small pores
				// in the top skin, and bright rims following the shear.
				float close=(1.-smoothstep(.008,.044,pixel))*smoothstep(.015,.33,wash);
				vec2 froth=moving*24.+vec2(.67*cell,.31*grain)+.34*ripple;
				vec2 grad;
				float pores=psrdnoise(froth,vec2(0.),t*.74,grad);
				float skin=.42*cell+.27*small+.31*(.46+.5*pores);
				float white=smoothstep(.65-.32*broken_air,.78-.34*broken_air,skin)*broken_air;
				// At close range, trapped air leaves translucent centres
				// and clusters of bright films along adjoining bubbles.
				float fine=1.-smoothstep(.0027,.012,pixel);
				if(fine>.001){
					vec3 cells=bubble_distances(froth*1.47+grad*.028,pixel*19.);
					float wall=1.-smoothstep(.042,.29+pixel*14.,cells.y);
					float hollow=1.-smoothstep(.06,.21+cells.z*.32,cells.x);
					float film=.69+.49*wall-.52*hollow;
					white=mix(white,white*film+.18*wall*broken_air*smoothstep(.29,.63,skin),fine);
				}
				foam=mix(foam,white,close);
				bubbles=max(bubbles,close*broken_air*(.19+.29*cell));
				chop+=grad*(.018*close*broken_air);
			}
		}
	}
	if(rapid>.0){
		vec4 flow=chute_sample(shelf);
		vec4 air=rapid_air(shelf,flow,t,pixel,length(lift));
		foam=max(foam,rapid*air.x);
		bubbles=max(bubbles,rapid*air.y);
		chop+=rapid*resolved*(ACROSS*air.z+DOWNSTREAM*air.w);
		current=max(current,rapid);
	}
	vec2 gradient = vec2(cross_wave-.5,long_wave-.5);
	gradient *= mix(.11,.26,salt)*(.47+.53*near_field);
	gradient += vec2(.019*swell,.023*(cross_wave-.5))*salt + near_field*ripple*vec2(.049,.081);
	vec4 tangent=cos(phase)*(1.+.58*sea)*AMPLITUDE;
	vec2 slope=vec2(dot(tangent,KX),dot(tangent,KZ));
	gradient*=1.-.54*front;
	gradient -= slope*(.86+.28*wind)*mix(.083,1.,salt)+inland.yz+hit.yz
		+chop*near_field*(1.-.61*front)+clamp(lift,vec2(-.54),vec2(.54));
	// Thin concave meniscus. The gradient points toward the actual
	// obstruction. Calm edges bend reflections without a white outline.
	// Wind ripples of 11 to 48 cm bridge the spectrum and the
	// gravity waves. Integrate out steep slopes with the directional
	// footprint rather than the larger of the two pixel axes.
	float breeze=(1.-salt)*(1.-current)*(.26+.74*wind);
	if(breeze>.002 && pixel<.39){
		vec3 kx=vec3(11.2,18.7,-37.8);
		vec3 kz=vec3(-7.1,-24.3,32.1);
		vec3 u=kx*dx.x+kz*dx.y;
		vec3 v=kx*dy.x+kz*dy.y;
		vec3 coverage=1.-smoothstep(vec3(.39),vec3(2.7),abs(u)+abs(v));
		vec3 phase_w=bed.x*kx+bed.y*kz-vec3(11.40,17.34,-22.10)*t
				+vec3(3.7*wind+1.6*swell,4.7*long_wave,5.1*cross_wave);
		vec3 ripple_slope=cos(phase_w)*coverage*vec3(.0037,.00172,.00071);
		gradient-=vec2(dot(ripple_slope,kx),dot(ripple_slope,kz))*breeze*(1.-.47*front);
	}
	vec2 rain_return=vec2(0.);
	if(planet_weather.x>.001 && pixel<.036 && local>.001 && rapid<.98) {
		// Keep the origin of the wave under the drop. Advect its packet
		// downstream after impact and fade out in the whitewater.
		vec2 drift = mix(tide*.084,vec2(bend,1.)*.135,current);
		vec4 strike=struck_surface(bed,t,pixel,1.,drift,eye.xz)*local*(1.-rapid)*(1.-foam);
		gradient+=strike.xy*.92;
		rain_return=strike.zw;
	}
	float seam=contact*rim.z;
	float lip=seam*(1.-smoothstep(.008,.055,path));
	gradient*=1.-.43*seam;
	gradient-=rim.xy*(.19*contact+.37*lip);
	// Only the steeper parts of a disturbance entrain air. Let low
	// returning waves travel and interfere through the reflected image.
	float broken=smoothstep(.24,.63,length(hit.yz))*(.19+.81*smoothstep(.002,.016,hit.w));
	foam=clamp(foam*near_field+.51*broken,0.,1.);
	if(cloud>.001){
		// View-dependent parallax separates suspended air from the
		// crests. Keep the deepest layer soft and tint the optical path.
		vec2 lower=moving-eye.xz*(.047+.056*long_wave);
		float plumes=fleck_noise(lower*8.3+t*.37);
		float flecks=fleck_noise(moving*26.+plumes*1.3);
		float load=min(1.,cloud)*smoothstep(.01,.11,path)*(1.-smoothstep(.014,.052,pixel));
		bubbles=max(bubbles,load*(.66+1.38*plumes));
		foam=max(foam,.62*load*smoothstep(.41,.77,flecks+.27*plumes-.11));
	}
	if(path<.27){
		float energy=clamp(.38*current+.56*wash+.75*broken+max(.0,inland.w)*1.41,.0,1.);
		float pockets=fleck_noise(moving*17.+vec2(ripple,.47*swell));
		float lips=smoothstep(.006,.028,path)*(1.-smoothstep(.058,.24,path));
		foam=max(foam,energy*lips*smoothstep(.46,.84,pockets+.13*ripple)*resolved*.56);
		foam*=smoothstep(.001,.037,path);
	}
	// Subpixel waves can face away from the eye although the resolved
	// surface is front-facing. Limit only the receding component. This
	// avoids sampling the black underside as a reflection of the sky.
	float eye_xz=max(.001,dot(eye.xz,eye.xz));
	float correction=.525*eye.y*(1.+dot(gradient,gradient))+.008-eye.y-dot(gradient,eye.xz);
	gradient+=eye.xz*clamp(correction/eye_xz,.0,.64);
	NORMAL = normalize((VIEW_MATRIX*vec4(gradient.x,1.,gradient.y,0.)).xyz);
	float facing = clamp(dot(NORMAL,VIEW),0.,1.);
	// Relative tilt toward the eye. The bright and dark halves of a wave
	// exchange sides as the view crosses the crest. At a node the signed
	// gradient cancels, leaving the undisturbed water colour.
	float tilt=clamp(dot(hit.yz,eye.xz)*2.92,-.54,.54);
	float fresnel = .0204+.9796*pow(1.-facing,5.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	// A single sharp sun reflected from subpixel slopes produces a
	// stippled sheet. Widen the specular lobe locally by its footprint.
	vec3 nx=dFdx(NORMAL), ny=dFdy(NORMAL);
	float variance=min(.095,.58*(dot(nx,nx)+dot(ny,ny)))*(1.-salt);
	// Blue-green light scattered back out of the wave. Following Crest's
	// OceanEmission, use the large-scale crest and the Vespers key light,
	// not individual capillary normals, to gauge the transmitted lobe.
	const vec3 sun_dir=vec3(-.55,.53,-.645);
	float back=pow(max(0.,dot(-eye,sun_dir)),4.);
	float crest=smoothstep(-.19,.91,swell+.48*dot(slope,sun_dir.xz));
	float raised=smoothstep(.012,.107,inland.x+hit.x+.12*dot(inland.yz+hit.yz,sun_dir.xz));
	float thin=mix(.067+.45*raised+.065*front, .13+.87*crest,salt);
	// An opaque pile shortens the eye ray without making the bed
	// shallow. Use terrain soundings under the pier for body colour.
	float scatter=smoothstep(.12,2.9,mix(below,depth,salt));
	vec3 channel=mix(mix(vec3(.033,.089,.061),vec3(.006,.041,.048),scatter),
			mix(vec3(.014,.087,.081),vec3(.004,.031,.045),scatter),salt);
	vec3 water=channel*(.46+.69*long_wave+.44*wind);
	water+=vec3(.009,.104,.107)*thin*(.58+1.45*back)*(1.-.78*fresnel);
	water+=vec3(.065,.125,.129)*bubbles*near_field;
	vec4 bottom=lake_transmission(VERTEX,VIEW,NORMAL,up,SCREEN_UV,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,mat3(INV_VIEW_MATRIX),
		path,below,contact,salt,pixel,bed,t);
	vec3 sigma=mix(vec3(1.27,.71,.83),vec3(1.42,.73,.77),salt);
	// Clear shallows retain the mineral hues of the actual receiver.
	// Fade by the refracted path, including when looking along the bank.
	float clear=(1.-salt)*(1.-.82*current)*(1.-smoothstep(.36,2.37,bottom.w));
	sigma*=1.-clear*vec3(.51,.33,.23);
	vec3 transmit=exp(-sigma*bottom.w*(1.+.44*current+.24*bubbles));
	float nearby=1.-smoothstep(31.,92.,-VERTEX.z);
	vec3 reflection=vec3(0.);
	if(nearby>.001 && facing<.89 && ray.y>.006){
		reflection=lake_reflection(VERTEX,reflect(-VIEW,NORMAL),up,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,49.);
		reflection.z*=nearby*(1.-smoothstep(.78,.89,facing))*smoothstep(.006,.024,ray.y);
	}
	vec3 reflected=vec3(.0);
	if(reflection.z>.001){
		// A grazing ripple can compress a whole branch into a single
		// pixel. Filter only reflected light across that footprint. The
		// submerged gravel still uses the original, sharp transmission.
		float blur=(1.-salt)*smoothstep(.029,.23,length(reflection.xy-SCREEN_UV))
				*(.23+.77*smoothstep(.00008,.006,variance));
		vec2 duv=(.34+2.3*blur)/vec2(textureSize(scenery,0));
		vec2 across=duv*vec2(1.,-1.);
		reflected=.25*(textureLod(scenery,reflection.xy+duv,0.).rgb
				+textureLod(scenery,reflection.xy-duv,0.).rgb
				+textureLod(scenery,reflection.xy+across,0.).rgb
				+textureLod(scenery,reflection.xy-across,0.).rgb);
		reflected=min(reflected,vec3(6.));
		reflection.z*=1.-.51*blur;
	}
	// The view can see open sky behind the camera, outside the SSR buffer.
	// Project its reflected ray onto both deck spans and the lantern line
	// from beacon.gd. Block that light where it strikes the underside.
	float streak=pow(max(0.,dot(ray,sun_dir)),32.);
	vec3 sky=vec3(.115,.161,.177)*(.21+.79*smoothstep(-.04,.21,ray.y))
			+vec3(.59,.535,.427)*streak;
	// Cloudy sky is brightest at its low rim. Break that belt into
	// moving silver flecks on lake slopes. No constant overall uplift.
	float silver=exp(-abs(ray.y-.102)*11.4);
	float deck=smoothstep(.50,.98,planet_weather.z);
	float day=(.23+.77*dive_day())*(1.-.31*deck-.24*planet_weather.x);
	sky*=1.-.19*deck-.19*planet_weather.x;
	sky+=vec3(.21,.254,.30)*planet_weather.w*smoothstep(-.05,.28,ray.y);
	sky+=day*vec3(.27,.315,.348)*silver*(.34+.66*(1.-salt));
	// Near the wooded bank retain the broad solar halo from the sky
	// between the direct glints. Occlusion and foam attenuate it below.
	float halo=pow(max(.0,dot(ray,sun_dir)),148.);
	vec3 bounce=vec3(.72,.66,.56)*day*halo*(.21+.79*fresnel)*(1.-salt)*near_field;
	if(abs(field.x)<110. && abs(field.y-65.)<156.){
		vec2 travel=ray.xz/max(.019,ray.y);
		vec2 wood=abs(field+travel*(3.71-ridge)-vec2(0.,43.))-vec2(5.5,51.);
		vec2 stone=abs(field+travel*(3.26-ridge)-vec2(0.,112.))-vec2(16.,18.);
		float block=1.-smoothstep(-.14,.47,min(max(wood.x,wood.y),max(stone.x,stone.y)));
		float shade=1.-smoothstep(4.6,8.4,max(abs(field.x),abs(field.y-43.)-45.));
		shade=max(shade,1.-smoothstep(-1.,3.,max(abs(field.x)-16.,abs(field.y-112.)-18.)));
		float zone=1.-smoothstep(61.,105.,max(abs(field.x),abs(field.y-65.)*.7));
		vec2 target=field+travel*(8.027-ridge);
		vec2 lamp=vec2(abs(target.x)-4.102,target.y-1.-20.*clamp(round((target.y-1.)*.05),0.,4.));
		vec2 end=vec2(abs(target.x)-14.022,abs(target.y-112.)-16.);
		float d=min(dot(lamp,lamp),dot(end,end));
		// The brightest filament remains compact. Integrate its much
		// wider halo over the capillary slope left inside the pixel.
		float blur=1.+unresolved*13.;
		float light=exp(-d*.42/blur)*.39+exp(-d*4.2/blur)*2.36/blur;
		bounce=vec3(1.,.54,.21)*light*(1.-block)*smoothstep(.005,.13,ray.y)*zone;
		sky*=1.-zone*(.77*block+.07*shade);
		water*=1.-zone*(.26*shade+.32*fresnel*block);
		bounce+=vec3(.048,.077,.081)*zone*shade*day*(.31+.69*silver)*(1.-.85*block);
	}
	// The scene buffer already contains direct light and shadows. Do not
	// light the submerged surface twice. Keep the engine's HDR environment
	// for directions outside the visible reflection buffer.
	float occlusion=(1.-.32*seam-.13*contact)*(1.-.38*obstacle.y);
	occlusion*=1.-.46*rain_return.x;
	vec3 through=bottom.rgb*transmit*(1.-fresnel)*occlusion;
	through*=1.-.39*tilt;
	water*=1.-.44*tilt;
	bounce+=sky*(max(.0,tilt)*(.13+.39*abs(tilt))+max(.0,hit.x)*.63)*front;
	// A thin part of the curved contact catches the sky, even in a
	// steep overhead view. Keep the rest in the shadow of its neighbour.
	float rim_light=lip*clamp(length(rim.xy),.0,1.)*smoothstep(.0,.018,path)
		*smoothstep(.09,.7,ray.y)*(.47+.53*long_wave);
	through+=sky*rim_light*(.12+.40*(1.-facing));
	through+=min(vec3(.5),sky*.49)*rain_return.y*occlusion;
	through+=vec3(.008,.024,.025)*transmit*(1.-fresnel)*smoothstep(.045,.59,bottom.w)*occlusion*(1.-.83*clear)
		*smoothstep(.22,.76,eye.y)*(1.-.86*salt);
	// The last few millimetres at the bank are a film, taper the skylight
	// there but leave the narrow contact highlight on upright surfaces.
	float film=1.-clear*(1.-smoothstep(.0,.059,below))*(1.-.81*seam);
	ALBEDO = mix(water*(1.-transmit)*(1.-.76*fresnel)*occlusion,vec3(.55,.64,.63),foam*.88);
	EMISSION=(through+(bounce+sky*fresnel*.47)*(1.-reflection.z)*occlusion*film)*(1.-foam);
	float lens=dive_rim(VERTEX,INV_PROJECTION_MATRIX);
	ALBEDO*=lens;
	EMISSION*=lens;
	vec4 reflected_scene=vec4(reflected*occlusion,reflection.z*(1.-foam*.83));
	BACKLIGHT=vec3(.022,.072,.068)*thin*(1.-foam);
	float calm=lake_fade(salt,length(VERTEX))*(1.-current*.68);
	ROUGHNESS = max(.052,.061+.058*cross_wave+.052*wind+.36*foam+horizon*.147-.039*calm+.66*unresolved-.019*front);
	float drops=rain_blur(pixel);
	ROUGHNESS=sqrt(ROUGHNESS*ROUGHNESS+variance+.0036*planet_weather.x+drops*drops);
	SPECULAR = (.42-.18*foam)*occlusion*film;
#ifdef WATER_OWN_ENV
	vec2 cover = vec2(0.);
	if(abs(field.x)<18. && abs(field.y-64.)<67.) {
		cover = cylinder_cover(pile_offset(field),.425,3.69-ridge,ray,pixel);
	}
	EMISSION+=water_environment(ray,mat3(INV_VIEW_MATRIX)*NORMAL,facing,ROUGHNESS,SPECULAR,ALBEDO,reflected_scene,cover);
#else
	RADIANCE=reflected_scene;
#endif
	}else{
		LIGHT_VERTEX=normalize(VERTEX)*.06;
		EMISSION=dive_exit(VERTEX,VIEW_MATRIX,INV_VIEW_MATRIX,PROJECTION_MATRIX,
			INV_PROJECTION_MATRIX,SCREEN_UV,MODEL_MATRIX[3].y,dive_profile);
		ALBEDO=vec3(0.);
		SPECULAR=0.;
		ROUGHNESS=1.;
	}
}
