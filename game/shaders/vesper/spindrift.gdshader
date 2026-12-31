shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/breakwater.gdshaderinc"

uniform vec2 wall_axis;
uniform vec2 wall_limits;
uniform int layer;
uniform int count;
uniform int columns;
uniform sampler2D foam_lattice : repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_cells : repeat_enable, filter_linear_mipmap;
varying vec4 froth; // coverage, aeration, exposure, seed
varying vec3 parcel;
varying vec3 clot_normal;
varying float rupture;

vec2 to_world(vec2 sd,vec2 tangent){
	return tangent*sd.x+wall_axis*sd.y;
}

float level(vec2 sd,float t,vec2 anchor,vec2 tangent){
	return swell(anchor+to_world(sd,tangent),t).z+quay_level(sd.x,sd.y,t);
}

void vertex(){
	vec2 tangent=vec2(-wall_axis.y,wall_axis.x);
	vec2 origin=MODEL_MATRIX[3].xz;
	vec2 anchor=wall_axis*dot(origin,wall_axis);
	vec2 eye=vec2(dot(CAMERA_POSITION_WORLD.xz,tangent),dot(CAMERA_POSITION_WORLD.xz-anchor,wall_axis));
	int patch_id=INSTANCE_ID/count;
	int column=layer==2?patch_id:patch_id/6;
	float key=round(dot(origin,tangent)/1.5)+float(column-columns/2);
	float centre=key*1.5;
	float phase=SEA_RIDGE.x*centre+SEA_RATE*TIME+SEA_OFFSET;
	float ridge=floor(phase/TAU)+float(patch_id%6)+1.;
	float repeat_key=ridge+38.*floor(centre/192.);
	// Keep the existing instance budget. Group the coarse drops in
	// threes, each with a shared launch point and a small velocity spread.
	// They form irregular lobes before separating in flight.
	int index=INSTANCE_ID%count;
	int lobe=layer==3?0:index%3;
	vec3 seed=hash33(vec3(mod(key,128.),float(index-lobe)+float(layer)*17.,layer==2?8.:repeat_key));
	float s=centre+1.5*(seed.x-.5);
	float d=layer==2?.06:(TAU*ridge-SEA_RIDGE.x*s-SEA_RATE*TIME-SEA_OFFSET)/SEA_RIDGE.y;
	vec2 sd=vec2(s,d);
	vec3 point=vec3(0.);
	parcel=vec3(0.);
	clot_normal=vec3(0.);
	rupture=.0;
	froth=vec4(0.);
	float radius=length(vec3(sd-eye,CAMERA_POSITION_WORLD.y+3.));
	float fade=1.-smoothstep(.44*float(columns),.67*float(columns),radius);
	fade*=smoothstep(wall_limits.x,wall_limits.x+1.1,s)*(1.-smoothstep(wall_limits.y-1.1,wall_limits.y,s));
	fade*=smoothstep(.23,.73,radius);
	if(fade>0. && d>=0. && d<16.){
		vec2 travel=-normalize(SEA_RIDGE);
		vec2 along=vec2(-travel.y,travel.x);
		// Reconstruct each launch at its actual birth time. Varying
		// speeds separate spray from the mass rolling underneath it.
		bool wall=layer==2;
		bool mist=layer==3;
		float life=.76+.36*seed.y;
		float age=mod(TIME+seed.z*life,life);
		vec3 random=hash33(vec3(seed.xy*61.,floor(TIME/life+seed.z)));
		vec2 source=sd+vec2(0.,SEA_RATE/SEA_RIDGE.y)*age;
		float lift=.81+1.31*random.y+(mist?.66:.0);
		vec2 velocity=travel*(1.48+1.46*random.x)+along*((random.z-.5)*1.63);
		float weight=1.;
		if(wall){
			float time=quay_age(quay_phase(s,TIME));
			float force=quay_energy(s,TIME-time);
			vec2 fan=quay_fan(s,TIME-time);
			vec2 hit=quay_hit(force,fan);
			bool bounce=seed.y<.36;
			float delay=bounce?hit.x+.13*(seed.z-.41):.074+.13*seed.z-.017*fan.x;
			age=time-delay;
			life=bounce?.72:1.27;
			random=hash33(vec3(seed.xy*61.,floor((quay_phase(s,TIME)+.72)/TAU)-7.*floor(s/192.)));
			source=vec2(s,bounce?hit.y+.32*(random.x-.5):.086+.31*delay);
			lift=bounce?.83+1.12*random.y*force:(1.83+2.43*force)*(.62+.38*random.y+.085*fan.x);
			velocity=vec2((random.z-.59)*1.34+.23*fan.y,.19+1.42*random.x);
			weight=force;
		}
		if(age>.0 && age<life){
			if(!wall)source=breaking_site(source,TIME-age);
			float h=level(source,TIME-age,anchor,tangent);
			if(!wall){
				weight=crest_strength(source,h,TIME-age);
				// Stronger converging crests tear off a wider fan of
				// lighter and faster airborne droplets.
				lift+=weight*(.34+.55*seed.x);
				velocity+=along*(seed.y-.5)*1.54;
			}
			if(weight>.05){
				vec3 scatter=hash33(seed*81.+float(lobe)*15.3);
				if(lobe>0){
					velocity+=(scatter.xz-.5)*.42;
					lift+=(scatter.y-.53)*.52;
				}
				vec2 site=source+velocity*age;
				float arrival=life;
				// Estimate the intercept on the travelling surface, not
				// the launch plane. Hold that estimate for the whole flight.
				if(!mist){
					float guess=2.*lift/9.81;
					float delta=h-level(source+velocity*guess,TIME-age+guess,anchor,tangent);
					arrival=(lift+sqrt(max(.0,lift*lift+19.62*delta)))/9.81;
					float spent=max(.0,age-arrival);
					vec2 drift=wall?vec2(-.21,.68):FOAM_DRIFT;
					site-=(velocity-drift)*spent*smoothstep(.0,.17,spent);
				}
				float bed=level(site,TIME,anchor,tangent);
				float air=h+age*(lift-4.905*age)-bed;
				float fall=lift-9.81*age;
				float landed=(1.-smoothstep(-.04,.07,air))*(1.-smoothstep(-.7,.0,fall));
				landed=max(landed,smoothstep(-.04,.098,age-arrival));
				float scale=weight*smoothstep(.0,.053,age)*(1.-smoothstep(.59*life,life,age));
				float y=bed+mix(max(air,-.023),-.004,landed);
				float radius_m=(.023+.046*random.z*random.z)*(.35+.65*scale);
				radius_m*=1.-.52*smoothstep(.07,.47,age)*(1.-landed);
				if(lobe>0)radius_m*=.43+.38*scatter.z;
				vec2 local=to_world(site,tangent)+anchor-origin;
				point=vec3(local.x,y,local.y);
				vec2 horizontal=to_world(velocity,tangent);
				vec3 speed=vec3(horizontal.x,fall,horizontal.y);
				if(mist){
					// Only the finest, sub-pixel atomisation uses sprites.
					float distance_m=length(point+MODEL_MATRIX[3].xyz-CAMERA_POSITION_WORLD);
					float span=min(.085*distance_m,.049+.37*age);
					vec2 projected=(mat3(VIEW_MATRIX)*speed).xy;
					vec2 axis=projected/max(length(projected),.0001);
					vec2 offset=VERTEX.x*vec2(axis.y,-axis.x)*span
						+VERTEX.y*axis*(span+.023*length(projected));
					point+=mat3(INV_VIEW_MATRIX)*vec3(offset,0.);
					froth=vec4(min(1.,1.16*scale)*fade*smoothstep(.0,.12,air)*smoothstep(1.16,2.92,distance_m),age,random.x,seed.y);
				}else{
					// Tumble, stretch into ligaments, then flatten into
					// drifting foam as the moving water swallows the clot.
					vec3 n=NORMAL;
					vec3 axis=normalize(speed);
					clot_normal=mat3(VIEW_MATRIX)*(n-.49*axis*dot(n,axis));
					rupture=smoothstep(.09,.49,age)*(1.-landed);
					float wobble=sin(8.*n.x+3.1*n.z+13.*age+27.*scatter.y);
					vec3 body=n*(.86+.31*wobble);
					body+=axis*dot(n,axis)*(.38+.29*length(speed))*(1.-landed);
					body.xz*=1.+landed*(1.36+.96*smoothstep(.0,.25,age-arrival));
					body.y*=1.-.72*landed;
					point+=body*radius_m;
					if(lobe>0)point+=(scatter-.5)*radius_m*1.58;
					point.xz+=wall_axis*max(.008-dot(point.xz+origin-anchor,wall_axis),.0);
					parcel=body*radius_m+scatter*19.+vec3(0.,.14*age,0.);
					froth=vec4(scale*fade,seed.z,.5+.46*n.y,landed);
				}
			}
		}
	}
	VERTEX=point;
}

void fragment(){
	if(froth.x<.006) discard;
	if(layer==3){
		vec2 cell=UV*vec2(5.,6.)+vec2(.34*UV.y,froth.y*(froth.z-.5)+.32*UV.x);
		vec2 seed=hash22(floor(cell)+froth.w*143.);
		vec2 offset=(fract(cell)-.17-.66*seed)*vec2(8.7,5.1);
		float size=.11+.79*fract((seed.y+seed.x)*4.6);
		float core=1.-smoothstep(.03,1.13,dot(offset,offset)/size);
		ALBEDO=vec3(.36,.55,.64)*(.65+.73*seed.y);
		ALPHA=froth.x*core*(1.-smoothstep(.18,.5,length(UV-.5)));
	}else{
		vec2 q=parcel.xy+vec2(.43,.72)*parcel.z;
		vec2 r=parcel.zy+vec2(-.71,.36)*parcel.x;
		float a=texture(foam_lattice,q*.137).r;
		float b=texture(foam_lattice,r*.41+.015*a).r;
		float c=texture(foam_lattice,q*.95+.021*b).r;
		float bubble=texture(foam_cells,r*3.42+.061*a).r;
		float lace=1.-smoothstep(.014,.31,bubble);
		float grain=.24*a+.34*b+.26*c+.16*lace;
		float limb=1.-smoothstep(.12,.68,abs(dot(clot_normal,VIEW)));
		float holes=smoothstep(.29,.66,grain+.14*(froth.y-.52)-.127*limb-.082*rupture);
		vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		float tear=texture(foam_lattice,r*1.86-.019*c).r;
		holes*=smoothstep(.15,.64,tear+.35*(b-.61));
		float skylight=.5+.48*(mat3(INV_VIEW_MATRIX)*n).y;
		float foam=.35*grain+.24*lace+.21*c+.26*froth.y;
		float light=.21+.38*skylight+.67*froth.z;
		ALBEDO=mix(vec3(.008,.06,.091),vec3(.32,.56,.66),foam)*light;
		ALPHA=froth.x*holes*(.84-.23*froth.w);
	}
}
