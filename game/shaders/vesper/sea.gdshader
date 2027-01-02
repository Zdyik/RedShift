shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;
#include "res://shaders/planet_water.gdshaderinc"
#include "res://shaders/vesper/overcast.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
uniform int rain_detail;
#include "res://shaders/vesper/sea_grid.gdshaderinc"
#include "res://shaders/dive_surface.gdshaderinc"
#include "res://shaders/ripple_spectrum.gdshaderinc"
uniform sampler2D foam_lattice : repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_cells : repeat_enable, filter_linear_mipmap;
uniform sampler2D harbour_panorama : repeat_enable, filter_linear_mipmap;
uniform vec3 moon_direction;
uniform vec3 moon_colour;
varying vec3 world;
varying vec2 gradient;
varying float chop_weight;
varying vec4 breaker;
varying vec2 wash_motion;
varying float compression;
varying float foam_trail;

// Carry the whitewater with the same current as landed parcels. Sampling
// the wind-sea envelope avoids a history buffer when the city rebases.
float foam_source(vec2 sd,float delay){
	vec2 at=sd-FOAM_DRIFT*delay;
	float squeeze=wind_sea(at.x,at.y,TIME-delay).w;
	return smoothstep(.224,.632,squeeze);
}

// Evaluate the wave train and both exact slopes together. This replaces
// five evaluations of quay_level. The derivatives include the propagation
// of the wall impact and the dependence of its energy on contact time.
vec3 bore(float s,float d,float t,out vec4 whitewater){
	float x=s*QUAY_K;
	float phase=quay_phase(s,t);
	float age=quay_age(phase);
	float contact=t-age;
	float ds=QUAY_K*(7.+7.95*cos(15.*x)+5.74*cos(41.*x));
	float da=ds/BREAKER_RATE;
	vec3 pulse=vec3(13.,39.,87.)*x+vec3(3.23,-1.81,.79)*contact;
	float beat=.59*cos(pulse.x)+.37*sin(pulse.y)+.23*sin(pulse.z);
	float gain=clamp((beat+.75)/1.54,.0,1.);
	float energy=.36+.64*gain*gain*(3.-2.*gain);
	float front=phase+.742*d;
	float back=phase-.742*d-.27;
	vec3 oblique=vec3(13.,34.,57.)*x+vec3(.973,-1.63,2.94)*d+vec3(3.23,4.36,-5.84)*t;
	float lip=cos(front);
	float wash=cos(back);
	float a=.307*lip+.063*(2.*lip*lip-1.)+.179*wash;
	a+=dot(vec3(.108,.051,.042),cos(oblique));
	float df=-(.307+.252*lip)*sin(front);
	float dr=-.179*sin(back);
	vec3 slope=-vec3(.108,.051,.042)*sin(oblique);
	float along=(df+dr)*ds+dot(slope,vec3(13.,34.,57.))*QUAY_K;
	float across=(df-dr)*.742+dot(slope,vec3(.973,-1.63,2.94));
	if(d<5.){
		vec3 rate=vec3(13.,39.,87.)*QUAY_K-vec3(3.23,-1.81,.79)*da;
		float grad_beat=dot(vec3(-.59*sin(pulse.x),.37*cos(pulse.y),.23*cos(pulse.z)),rate);
		float grad_gain=(.64*6./1.54)*gain*(1.-gain)*grad_beat;
		vec3 charge=quay_charge(d,age,energy,da,grad_gain);
		along+=charge.x;
		across+=charge.y;
		a+=charge.z;
	}
	// The bore and the draining plume vary over metres. Interpolate only
	// their envelope on the 11 cm grid. Bubble detail is per fragment.
	vec2 hit=quay_hit(energy,quay_fan(s,contact));
	float post=age-hit.x;
	float travel=d-hit.y-1.54*post;
	float spray=exp(-1.93*abs(d-.065-1.11*age))*energy
		*smoothstep(-.08,.18,age)*(1.-smoothstep(.53,1.88,age));
	float collapse=exp(-4.3*travel*travel)*energy
		*smoothstep(-.135,.052,post)*(1.-smoothstep(.23,.93,post));
	// The impact launches the pressure front. Its deposited bubbles
	// move at the slower return-current speed and broaden into the wake.
	float wake=d-hit.y-.68*post;
	float wake_foam=exp(-wake*wake*max(2.3,9.-7.*post))*energy
		*smoothstep(-.046,.084,post)*(1.-smoothstep(.27,1.,post));
	float line=exp(-d*1.46);
	float turbulence=.28*line+.17*exp(-d*.45)+.33*spray+.26*collapse+.25*wake_foam
		+.15*smoothstep(.61,1.,wash)*exp(-d*.19)+.126*smoothstep(.7,1.,lip)
		+.29*line*smoothstep(-.18,.17,age)*(1.-smoothstep(.27,.8,age))*energy;
	whitewater=vec4(wash,lip,collapse,turbulence);
	return vec3(along,across,a);
}

// Move the existing 238 x 238 grid's density towards the observer.
// The central 16 m resolve the incoming lip at 11 cm spacing. Quintic
// spacing outside this band retains the kilometre-scale horizon.
void vertex(){
	vec2 p=ocean_anchor(CAMERA_POSITION_WORLD.xz)+ocean_spacing(round(VERTEX.xz*(14./192.)));
	vec3 shape=swell(p,TIME);
	vec4 coast=ocean_coast(p,CAMERA_POSITION_WORLD.xz);
	vec2 outwards=coast.xy;
	vec2 tangent=vec2(-outwards.y,outwards.x);
	float s=dot(tangent,p);
	float d=coast.z;
	float dist=distance(p,CAMERA_POSITION_WORLD.xz);
	chop_weight=1.-smoothstep(9.,19.,dist);
	breaker=vec4(0.);
	wash_motion=vec2(0.);
	compression=0.;
	foam_trail=0.;
	if(coast.w>0.){
		vec3 local=bore(s,d,TIME,breaker);
		vec4 wind=wind_sea(s,d,TIME);
		local+=wind.xyz;
		compression=wind.w*coast.w;
		if(d>.42 && d<19. && dist<24.){
			vec2 sd=vec2(s,d);
			float fresh=foam_source(sd,.16);
			float recent=foam_source(sd,.39);
			float old=foam_source(sd,.68);
			float remnant=foam_source(sd,1.01);
			float tail=smoothstep(.42,1.21,d)*(1.-smoothstep(13.,19.,d))*(1.-smoothstep(16.,24.,dist));
			foam_trail=tail*coast.w*(.33*fresh+.39*recent+.29*old+.18*remnant);
		}
		shape.xy+=(tangent*local.x+outwards*local.y)*coast.w;
		shape.z+=local.z*coast.w;
		float theta=quay_phase(s,TIME)-.58;
		wash_motion=vec2(.41*cos(theta),-.22*sin(theta))*exp(-d*.65);
	}
	VERTEX.xz=p-MODEL_MATRIX[3].xz;
	VERTEX.y+=shape.z;
	world=vec3(p.x,shape.z,p.y);
	gradient=shape.xy;
}

// Periodic value noise in coast coordinates. Wrap only the integer
// lattice, keeping precise sub-centimetre offsets at the city boundary.
float foam_noise(vec2 p,vec2 scale,float pixel){
	vec2 q=p*scale;
	vec2 f=fract(q);
	f=f*f*(3.-2.*f);
	float lod=log2(max(1.,pixel*scale.y));
	return textureLod(foam_lattice,(floor(q)+f+.5)/192.,lod).r;
}

// The front of the quay is a known vertical plane. Project its reflected
// hit once, reject occluders using scene depth and feather at screen edges.
// No extra camera, mirrored pass or general screen-space ray march.
vec4 quay_reflection(vec3 at,vec3 ray,float metres,mat4 proj,mat4 inv_proj){
	vec4 clip=proj*vec4(at+ray*metres,1.);
	if(clip.w<.04)return vec4(0.);
	vec2 uv=clip.xy*(.5/clip.w)+.5;
	float weight=dive_edge(uv);
	if(weight<=.0)return vec4(0.);
	float z=textureLod(dive_z,uv,0.).r;
	float depth=-inv_proj[3].z/max(.00001,inv_proj[2].w*z+inv_proj[3].w);
	weight*=1.-smoothstep(.21,.66+.024*clip.w,abs(depth-clip.w));
	return vec4(min(vec3(7.),textureLod(dive_scene,uv,0.).rgb),weight);
}

void fragment(){
	if(FRONT_FACING){
		vec2 p=world.xz;
		vec2 wall=sign(p+origin_m);
		vec2 shore=wall*(p-(wall*boundary_m-origin_m));
		float reach=max(shore.x,shore.y);
		vec2 outwards=wall*(shore.x>shore.y?vec2(1.,0.):vec2(0.,1.));
		vec2 tangent=vec2(-outwards.y,outwards.x);
		float s=dot(p,tangent);
		float d=max(reach,0.);
		float footprint=length(fwidth(p))*.6;
		float pixel=footprint*.75;
		float near=1.-smoothstep(.025,.21,pixel);
		float a=foam_noise(vec2(d-.38*TIME,s+.17*TIME),vec2(.94,1.),pixel);
		float b=foam_noise(vec2(d+.53*TIME,s-.28*TIME),vec2(1.7,2.),pixel);
		vec2 slope=-gradient+vec2(.14*(a-.5),.16*(b-.5));
		vec2 rain_return=vec2(0.);
		vec2 patch_m=vec2(d,s+dot(origin,tangent));
		vec4 small=ripple_band(patch_m+vec2(-.24,.077)*TIME,footprint,TIME);
		float foam=0.;
		float lace=0.;
		float aeration=0.;
		float pockets_light=1.;
		if(near>0.){
			float cross_sea=small.w*.35;
			float chop=sin(dot(p,vec2(179.,83.)*QUAY_K)-TIME*7.96+5.6*b+2.1*cross_sea);
			float wave=cos(dot(p,vec2(-71.,290.)*QUAY_K)-TIME*9.78+5.2*a+1.3*cross_sea);
			slope+=near*vec2(.064*chop-.035*wave+.082*cross_sea,.036*chop+.058*wave-.088*cross_sea);
			if(reach>=0. && d<13.){
				// A travelling return current carries bubbles from the last
				// strike. Fine strands shear around the sides of the plume.
				float backwash=breaker.x;
				float lip=breaker.y;
				float collapse=breaker.z;
				vec2 parcel=vec2(d-.68*TIME+.085*backwash,s+.21*TIME+.12*lip)+wash_motion;
				// Opposite shear on each side of a landing turns the old
				// foam over, instead of sliding an intact strip offshore.
				float curl=2.*QUAY_K*34.*s+.86*TIME;
				parcel+=collapse*vec2(.22*sin(curl)-.21,.29*cos(curl+1.45*d));
				float eddy=foam_noise(parcel,vec2(2.3,3.),pixel)-.5;
				parcel+=vec2(.17*eddy+.09*(a-.5),.13*eddy+.05*(b-.5));
				float patch=foam_noise(parcel,vec2(7.,9.),pixel);
				float bubbles=foam_noise(parcel,vec2(28.,34.),pixel);
				float film=1.-smoothstep(.007,.038,pixel);
				// Coverage, not a tint. Broad white breakers tear into webs
				// of thinning foam with dark water visible through the gaps.
				float density=breaker.w+.57*eddy+.56*(patch-.5)+.46*film*(bubbles-.5);
				density+=collapse*(.27*cross_sea+.094*sin(curl))+.056*small.w;
				foam=near*(1.-smoothstep(7.,13.,d))*smoothstep(.32,.78,density);
				foam*=1.-.43*film*(1.-bubbles);
				// Entrained bubbles in the return current stay visible a little
				// longer than the white surface film. The film breaks into cells.
				// Large air voids trap several smaller bubbles. Where the
				// impact churns harder, packed clusters obscure the broad
				// regular cell boundaries of the older surface film.
				vec2 field=parcel*vec2(1.17,1.25)+small.xy*.037;
				float gap=textureLod(foam_cells,field,log2(max(1.,footprint*312.))).r;
				float fine=textureLod(foam_cells,field.yx*3.45+.079*patch,log2(max(1.,footprint*1080.))).r;
				float breakup=smoothstep(.28,.93,density+.34*collapse);
				float micro=breakup*(1.-smoothstep(.0025,.014,pixel));
				float shell=1.-smoothstep(.035,.23,gap);
				float web=1.-smoothstep(.032,.21,fine);
				shell=mix(shell,web,micro*.73);
				pockets_light+=micro*(.28*(web-.52)+.49*(bubbles-.5)+.31*eddy);
				aeration=smoothstep(.19,.53,density)*(.27+.73*bubbles)*(1.-foam)*near*(1.-smoothstep(8.,13.,d));
				lace=film*foam*(shell+.42*(1.-smoothstep(.0,.108,abs(density-.51))));
				foam*=1.-.62*film*smoothstep(.2,.45,mix(gap,fine,.72*micro));
				slope+=near*(outwards*(.092*backwash+.051*eddy)+tangent*.12*(patch-.5));
				slope+=(foam+.42*collapse)*vec2(.35*(bubbles-.5),.21*(patch-.5))*film;
			}
			// Crests steepen and shed a broken cap of bubbles. Its small
			// cellular pockets drift more slowly than the travelling wave.
			if(compression>.12 || foam_trail>.04){
				vec2 plume=vec2(d,s)-FOAM_DRIFT.yx*TIME+.16*vec2(a,b);
				float veins=foam_noise(plume,vec2(6.,4.),pixel);
				float holes=foam_noise(plume,vec2(31.,25.),pixel);
				// Shear the older froth apart into interleaving ridges and
				// openings. The large voids survive the loss of bubble detail.
				float drift=foam_noise(plume+vec2(.14*(b-.5),.083*(a-.5)),vec2(2.4,3.),pixel);
				// Delay whitening until the rising shoulder has broken.
				// Advected foam survives the crest, leaving clear holes
				// on the clean face of the incoming wave.
				float mature=smoothstep(.016,.42,foam_trail);
				float froth=max(compression*(.63+.37*mature),.72*foam_trail)+.096*foam_trail;
				float cap=near*smoothstep(.14,.37,froth)
					*smoothstep(.34,.66,froth+.48*(veins-.5)+.49*(holes-.5)+.11*small.w+.46*(drift-.5));
				cap*=smoothstep(.17,.57,drift+.45*(veins-.5)+.24*(holes-.5));
				float film=1.-smoothstep(.008,.041,pixel);
				float cells=textureLod(foam_cells,plume*vec2(1.27,1.5)+.057*small.xy,
					log2(max(1.,footprint*376.))).r;
				foam=max(foam,cap*(.29+.61*holes)*(1.-.71*film*smoothstep(.11,.42,cells)));
				lace+=cap*veins*film*(1.-smoothstep(.03,.24,cells));
				aeration+=(cap+.23*near*mature*drift)*(1.-foam)*(.36+.64*veins);
			}
			if(rain_detail>0 && pixel<.026 && planet_weather.x>.001) {
				vec4 strike=struck_surface(p,TIME,pixel,1.,vec2(.0),(mat3(INV_VIEW_MATRIX)*VIEW).xz)*(1.-foam);
				slope+=.77*strike.xy;
				rain_return=strike.zw;
			}
		}
		slope-=(outwards*small.x+tangent*small.y)*(1.-.53*foam)*(.74+.78*planet_wind.w);
		vec3 normal=water_normal(slope);
		vec3 n=mat3(VIEW_MATRIX)*normal;
		float horizon=water_fresnel(n,VIEW,5.);
		float high=smoothstep(-.48,.75,world.y);
		float rough=.059+.076*b+.34*foam+1.07*small.z+.057*smoothstep(.04,.3,pixel)+.047*planet_wind.w;
		rough+=.63*rain_blur(pixel)*(1.-foam);
		vec3 reflected=reflect(-VIEW,n);
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflected;
		float toward=-dot(ray.xz,outwards);
		float metres=d/max(.018,toward);
		float hit_y=world.y+ray.y*metres;
		vec4 reflection=vec4(0.);
		if(toward>.06 && hit_y>-.69 && hit_y<7.3 && metres<78.){
			reflection=quay_reflection(VERTEX,reflected,metres,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
			reflection.a*=smoothstep(-.69,.41,hit_y)*(1.-smoothstep(6.96,7.3,hit_y));
		}
		// Only the sky and the moon illuminate the seaward face. Evaluate
		// those directly, without processing the city's interior light list.
		vec2 sky_uv=vec2(atan(ray.x,-ray.z)/TAU+.137,acos(clamp(ray.y,-1.,1.))/PI);
		vec3 city=textureLod(harbour_panorama,sky_uv,1.+rough*10.).rgb;
		city*=vec3(.109,.137,.191)/(1.+.027*max(max(city.r,city.g),city.b));
		// Use the same photographic layers and clock as the camera.
		// Rougher facets integrate the cloud field over a wider footprint.
		float city_side=smoothstep(-.13,.45,toward);
		vec3 sky=overcast(ray,air_seconds(0.),planet_weather,air_weather.w,min(3.9,rough*15.));
		vec3 environment=mix(sky,city,city_side*.84*(1.-smoothstep(.25,.83,abs(ray.y))));
		environment=mix(environment,reflection.rgb,reflection.a);
		float sunlit=max(.0,dot(normal,moon_direction));
		float fresnel=.02037+.97963*horizon;
		float exposed=.42+.58*high;
		float sky_visibility=mix(.47,1.,smoothstep(.0,3.5,d));
		float reflection_weight=(.047+.97*fresnel)*(1.-.45*rough)*exposed;
		vec3 reflected_light=environment*reflection_weight;

		// Integrate the 18 cm lamp band on the quay over the reflected
		// cone. Oblique views spread the reflection and lower the peak.
		float cone=.13+min(metres,60.)*(.014+.36*small.z+.044*rough);
		float delta=(hit_y-6.7)/cone;
		float belt=exp(-.74*delta*delta)*smoothstep(.04,.32,toward)*(.27/cone);
		vec3 lamp=vec3(2.68,.58,.146)*belt*(.235+1.41*fresnel)*(1.-.35*reflection.a);
		float moon=max(.0,dot(ray,moon_direction));
		float spec=pow(moon,2./(rough*rough));
		float glint=spec*spec*spec*spec;
		reflected_light+=lamp+moon_colour*exposed*(.69*spec+1.14*glint);

		// Backlighting is confined to steep, thin wave faces. The
		// trapped air below them remains visible in the darker trough.
		float thin=chop_weight*high*smoothstep(.15,.65,length(gradient));
		thin=max(thin,smoothstep(.14,.64,compression)*high);
		float pockets=.6+.4*clamp(.54+.73*(a-b)+.24*small.w,.0,1.);
		vec3 body=mix(vec3(.003,.015,.026),vec3(.011,.047,.072),high)*sky_visibility;
		body*=.65+.34*sunlit+.23*pockets;
		body+=vec3(.007,.077,.093)*thin*(.48+.52*sunlit)*pockets;
		body+=vec3(.009,.035,.038)*aeration;
		vec3 water=body*(1.-fresnel)+reflected_light;
		water*=1.-.51*rain_return.x;
		water+=min(vec3(.52),.09*moon_colour+environment*.42)*rain_return.y*sky_visibility;
		// The narrow reflected sky strip breaks at tiny slope changes,
		// giving the shaded face a distinct moving edge above the trough.
		float strip=exp(-abs(ray.y-.19)*12.);
		water+=vec3(.077,.118,.157)*strip*(.19+.77*fresnel)*exposed*(1.-reflection.a);
		float wet_edge=clamp(lace,.0,.91);
		vec3 froth=vec3(.21,.283,.341)*(.62+.38*sky_visibility)*(.51+.49*high);
		froth+=moon_colour*(.12+.37*sunlit);
		froth*=(.67+.46*b+.44*wet_edge)*pockets_light;
		vec3 surface=mix(water,froth,clamp(foam+.26*wet_edge,.0,.96));
		ALBEDO=surface*dive_rim(VERTEX,INV_PROJECTION_MATRIX);
	}else{
		// The underwater path already accounts for attenuation. Sample
		// atmospheric fog at the lens without moving the depth surface.
		LIGHT_VERTEX=normalize(VERTEX)*.06;
		if(CAMERA_POSITION_WORLD.y>MODEL_MATRIX[3].y+2.09)discard;
		ALBEDO=dive_exit(VERTEX,VIEW_MATRIX,INV_VIEW_MATRIX,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,SCREEN_UV,MODEL_MATRIX[3].y,2.0);
	}
}
