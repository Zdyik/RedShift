shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/drop_impact.gdshaderinc"
#include "res://shaders/water_field.gdshaderinc"
#include "res://worlds/brumere/swell.gdshaderinc"
#include "res://worlds/brumere/inland.gdshaderinc"
#include "res://worlds/brumere/froth.gdshaderinc"
uniform vec4 body_contact;
uniform vec4 walls[21];
uniform vec3 beds[21];
uniform sampler2D drop_scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D drop_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 origin;
uniform float substep=0.;
uniform bool estuary = false;
varying flat float part;
varying vec4 state; // opacity, height fraction, air content, age
varying vec2 liquid_uv;
varying vec3 detail_pos;
varying float thickness;
varying flat float attached;

// Closest static face found at launch. Keep the finite support around
// the probe so a piling cannot bounce a whole annulus of spray.
vec3 redirect(vec2 site,vec4 wall){
	vec2 q=site-wall.zw;
	float weight=1.-smoothstep(.36,.79,abs(dot(q,vec2(wall.y,-wall.x))));
	float depth=max(.0,-dot(q,wall.xy))*weight;
	return vec3(site+wall.xy*(1.24*depth),depth);
}

// One path shared by the last row of the inner shell and the detached
// water. The base lags the free edge and never leaves the receiver.
vec3 ejecta(float travel,float f,float span,vec2 radial,float n,float l,float vy,float vr,
		float carry,float seed,float angle){
	float flight=travel*(.36+.64*f);
	float h=flight*(vy-4.905*flight);
	float fold=f*(.73*f-.52)*max(.0,h);
	float radius=span*(1.+.21*n)+vr*flight+fold;
	vec2 xz=vec2(carry*travel*(.71+.29*f),.0)+radial*radius;
	xz+=vec2(-radial.y,radial.x)*(n*.074*f+.022*sin(13.*angle+seed*TAU));
	float y=mix(-.049,h,f)*(.89+.15*l)+.043*n*sin(f*PI);
	// Keep this displacement in the shared launch path. A detached lobe
	// must start at the distorted rim, including its tangential offset.
	float tip=fleck_noise(radial*16.+seed*47.)-.5;
	float crease=fleck_noise(radial*10.5+f*5.3+seed*33.)-.5;
	y+=h*f*f*(.31*tip+.18*(vnoise2(radial*12.5+seed*21.)-.5)+.18*crease);
	xz+=radial*(.095*tip*f*f+.027*n*f)*smoothstep(.0,.09,travel);
	xz+=vec2(-radial.y,radial.x)*(.053*crease*f*smoothstep(.0,.06,travel));
	return vec3(xz.x,y,xz.y);
}

float level(vec2 p,float t){
	float h=wake_height(p);
	if(estuary){
		float salt=smoothstep(22900.,23900.,p.y);
		return h+swell_height(p-jetty,t,0.,salt)+pile_runup(p-jetty,t)+inland_waves(p,t,lake_fade(salt,0.)).x;
	}
	vec3 phase=p.x*vec3(.87,-.39,2.37)+p.y*vec3(.45,1.37,-1.84)-t*vec3(3.1,3.74,5.42);
	return h+dot(sin(phase),vec3(.026,.016,.008));
}

// The same three trajectories are resolved as signed return impulses
// in WaterEntry.advance. The splash skirt starts at the corresponding hit.
vec2 heavy_axis(float index,float seed){
	float a=(1.14+.17*index)*(index==1.?1.:-1.)+seed*.67-.33;
	return vec2(cos(a),sin(a));
}

void vertex(){
	float age=max(.0,INSTANCE_CUSTOM.x+substep);
	float lift=INSTANCE_CUSTOM.y;
	float carry=INSTANCE_CUSTOM.z;
	bool bow=INSTANCE_CUSTOM.w<.0;
	attached=bow?1.:.0;
	float span=abs(INSTANCE_CUSTOM.w);
	vec4 wall=walls[INSTANCE_ID];
	vec3 bed=beds[INSTANCE_ID];
	float seed=COLOR.b;
	vec2 current=COLOR.rg;
	vec2 advection=current+vec2(carry,0.);
	vec2 centre=MODEL_MATRIX[3].xz+origin;
	mat2 frame=mat2(MODEL_MATRIX[0].xz,MODEL_MATRIX[2].xz);
	float j=VERTEX.x;
	float f=VERTEX.y;
	part=VERTEX.z;
	thickness=.0;
	bool fine=part==4.;
	bool drop=fine || part==2.;
	bool return_lip=part>4.5;
	bool thread=part== -3.;
	bool dormant=(bow && part!=.0) || (!bow && (
			((part==.0 || part==3.) && age>.59)
			|| (thread && age>.33)
			|| (return_lip && age<.159*lift)
			|| (drop && age>.18+.47*lift)));
	if(dormant){
		VERTEX=vec3(.0,-.5,.0);
		state=vec4(.0);
		liquid_uv=vec2(.0);
		detail_pos=vec3(.0);
	}else{
		vec3 rnd=hash33(vec3(j,seed,3.77));
		vec3 bundle=fine?hash33(vec3(floor(j/7.),seed,9.6)):rnd;
		if(part<.0)bundle=hash33(vec3(floor(j/3.),seed,part== -2.?9.19:8.19));
		float angle=(drop || part<.0)?TAU*bundle.y+(fine?.112*(rnd.x-.5):.0):j;
		vec2 radial=vec2(cos(angle),sin(angle));
		vec2 tangent=vec2(-radial.y,radial.x);
		float l=vnoise2(radial*3.1+seed*71.);
		float finger=vnoise2(radial*12.5+seed*21.);
		float n=1.46*(l-.5)+.86*(finger-.5);
		float side=clamp(carry/(lift+.01),0.,1.);
		float foot=2.*COLOR.a-1.;
		float open=mix(1.,smoothstep(-.25,.47,radial.y*foot+.31*radial.x+.19*n),abs(foot));
		// A partial footprint has more liquid on the lake side than uphill.
		float feed=smoothstep(-.012,.089,bed.z+dot(bed.xy,radial)*(span+.074));
		open*=feed;
		float lobe=mix(1.,.51+.57*abs(radial.y)+.27*radial.x,side);
		float vy=lift*lobe*(.92+.21*n)*(.55+.45*feed);
		float vr=lift*(.52+.18*n);
		vec3 local=vec3(0.);
		float opacity=0.;
		float air=.0;
		float height=f;
		liquid_uv=vec2(.0);
		float load=smoothstep(.78,3.27,lift);
		if(bow){
			// A standing pressure ridge, divided into two shoulders. The
			// lateral flow accelerates, then drains into the wake on each side.
			float head=smoothstep(-.51,.38,radial.x);
			float forcing=smoothstep(.58,5.7,carry)*smoothstep(.0,.033,lift)*(.26+.74*sqrt(lift));
			float rush=TIME*min(6.,carry)*2.87;
			// Both shoulders drain backwards along their own streamline.
			// A phase driven by signed azimuth would make one run upstream.
			float arc=acos(clamp(radial.x,-1.,1.))+.12*radial.y;
			float pulse=.49+.32*sin(9.*arc-rush)+.19*sin(16.*arc-1.73*rush+1.3*radial.y);
			float side_run=.5+.5*abs(radial.y);
			float width=(.014+.022*forcing)*(.59+.66*pulse)*(1.-.62*f);
			float r=span+.021+(.037+.112*forcing)*(1.-f)+width*NORMAL.x;
			local.xz=radial*r;
			local.x-=max(.0,.34-radial.x)*(.05+.21*forcing);
			local.z+=radial.y*(1.-radial.x)*forcing*(.091+.043*pulse)*f;
			local.xz+=radial*(.033*n+.046*(pulse-.5))*(.28+.72*f);
			float up=(.019+.147*forcing)*(.51+.95*pulse+.43*n)*head;
			float above=mix(-.052,up,f)+width*NORMAL.y;
			local.y=level(centre+frame*local.xz,TIME)+above;
			opacity=head*smoothstep(.58,1.52,carry)*(.25+.46*forcing)*smoothstep(-.02,.034,above+up*.12);
			air=.23+.41*side_run*forcing+.16*pulse;
			liquid_uv=vec2(arc*4.7-rush*.52,3.1*f+.41*radial.y);
			thickness=2.*width;
		}else if(part==0. || part==3.){
			// A finite pulse throws a high inner lip, then a lower, faster
			// outside fan. Older water is found towards the torn free edge.
			bool fan=part==3.;
			float release=fan?.037+.021*l:.0;
			float travel=max(.0,age-release);
			vy*=fan?.58:.98;
			vr*=fan?1.46:1.;
			float flight=travel*(.36+.64*f);
			float h=flight*(vy-4.905*flight);
			local=ejecta(travel,f,span,radial,n,l,vy,vr,carry,seed,angle);
			local.xz+=current*age;
			// The expanding wall draws down its reservoir at the foot. The
			// rolled edge retains more water in the thicker fingers.
			float stretch=sqrt(span/max(span,span+vr*travel));
			float edge=smoothstep(.73,1.,f);
			float base=mix(.022,.079,load)*(fan?.54:1.);
			float half_width=base*stretch*(.76+.52*l+.24*finger)
					*(.17+.96*(1.-f)*(1.-f)+edge*(.092+.39*finger));
			half_width*=smoothstep(.0,.042,travel)*(1.-.74*smoothstep(.14,.38,travel));
			float tilt=.31+.58*f;
			vec2 section=mat2(vec2(tilt,-1.),vec2(1.,tilt))*NORMAL.xy*inversesqrt(1.+tilt*tilt);
			local.xz+=radial*half_width*section.x;
			local.y+=half_width*section.y;
			thickness=2.*half_width;
			float life=mix(.227,.51,load)*(fan?.73:1.)*(.84+.31*l);
			opacity=open*smoothstep(.0,.05,h)*(1.-smoothstep(.47*life,life,travel));
			air=.25+.34*f+.13*n+.092*side+(fan?.119:.0);
			liquid_uv=radial*vec2(4.1,5.3)+vec2(seed*36.+flight*.7,f*2.6-travel*2.12);
			vec2 at=centre+frame*local.xz;
			float surface=level(at,TIME);
			float launch=level(centre,TIME-age)-wake_height(centre);
			local.y+=mix(surface,launch,.76*f*f);
			opacity*=smoothstep(-.031,.026,local.y-surface);
		}else if(part<.0){
			// A ligament stretches along its trajectory. Three unequal lobes
			// separate at the neck. On re-entry they flatten and drain into
			// the flow, rather than disappearing simultaneously at the apex.
			float k=mod(j,3.)-1.;
			bool raft=part== -2.;
			float born=raft?.024+.10*bundle.x:.043+.092*bundle.x;
			float t=max(.0,age-born);
			float size=(.010+.022*load)*(.54+.77*bundle.z)*(1.-.5*abs(k));
			float lifetime=(raft?.57:.64)+.33*bundle.x;
			local=vec3(.0,-.5,.0);
			if(t>.0 && t<lifetime && open>.001 && (!thread || t<.193)){
				float release=1.-smoothstep(.36*lifetime,lifetime,t);
				vec3 axis=vec3(radial.x,.0,radial.y);
				float squish=1.;
				float stretch=1.;
				if(!raft){
					vec3 start=ejecta(born,1.,span,radial,n,l,vy*.98,vr,carry,seed,angle);
					float split=smoothstep(.014,.14,t);
					vec2 velocity=radial*vr*(1.13+.41*l)+vec2(carry,.0);
					velocity+=tangent*(.29*n+split*k*(.18+.26*rnd.x));
					float speed=vy*(.88+.39*bundle.z)-9.81*born;
					vec3 v=vec3(velocity.x,speed-9.81*t,velocity.y);
					axis=normalize(v+vec3(.001));
					float end=(speed+sqrt(max(.0,speed*speed+19.62*max(.0,start.y))))/9.81;
					float elapsed=min(t,end);
					float spent=max(.0,t-end);
					local=start;
					local.xz+=current*age+velocity*(elapsed+.092*(1.-exp(-5.*spent)));
					local+=axis*(k*size*(1.19+2.83*split));
					float water=level(centre+frame*local.xz,TIME);
					float launch=level(centre,TIME-age)-wake_height(centre);
					float y=local.y+elapsed*(speed-4.905*elapsed)+mix(launch,water,smoothstep(.06,.88,elapsed/max(.02,end)));
					squish=smoothstep(-.037,.034,t-end);
					local.y=mix(y,water+size*.043,squish);
					axis=normalize(mix(axis,vec3(radial.x,.0,radial.y),squish)+vec3(.001));
					stretch=mix(1.94-.97*split+.22*length(v),1.31,squish);
					size*=.93-.46*split+.37*squish;
					air=.24+.31*bundle.x+.36*squish;
					if(thread){
						// Taper a curved ligament between the moving rim and the
						// actual leading bead. A narrowing neck pinches off first,
						// then the two stumps retract towards their own ends.
						vec3 root=ejecta(age,1.,span,radial,n,l,vy*.98,vr,carry,seed,angle);
						root.xz+=current*age;
						root.y+=mix(level(centre+frame*root.xz,TIME),launch,.76);
						vec3 line=local-root;
						float pinch=smoothstep(.038+.033*l,.109+.044*l,t);
						float neck=.33+.27*bundle.y;
						float gap=smoothstep(.0,.22,abs(f-neck));
						float a=mix(f,step(neck,f),pinch*.59);
						vec3 curve=vec3(tangent.x*n,-.51,tangent.y*n)*length(line)*.42;
						vec3 along=normalize(line+curve*(1.-2.*a)+vec3(.00001));
						vec3 across=normalize(cross(along,vec3(tangent.x,.032,tangent.y))+vec3(.00001));
						vec3 norm=across*NORMAL.x+cross(along,across)*NORMAL.y;
						float radius=size*(.48+.66*gap+.54*(1.-a))*(1.-pinch*(1.-gap));
						local=mix(root,local,a)+curve*a*(1.-a)+norm*radius;
						opacity=open*smoothstep(.005,.025,t)*(1.-smoothstep(.09,.185,t))*(1.-squish);
						opacity*=smoothstep(.0,.023,length(line))*smoothstep(.0,.14,gap+.71-pinch);
						thickness=2.*radius;
						height=a;
						liquid_uv=vec2(a*1.06,NORMAL.y*.46)+bundle.xy*19.;
						NORMAL=norm;
					}
				}else{
					float reach=1.-exp(-age*5.1);
					float width=(span+.27*lift*reach+.077*age)*(.95+.27*n);
					local.xz=current*age+radial*width*(.21+.58*bundle.z);
					local.x+=carry*reach*(.14+.08*radial.x);
					local.xz+=tangent*(k*size*(1.18+.52*age)+.057*n*sin(3.71*t+angle));
					local.y=level(centre+frame*local.xz,TIME)-size*.03;
					stretch=1.09+.33*bundle.z;
					air=.76+.20*rnd.z;
				}
				if(!thread){
					float flattening=1.-squish*(.37+.29*(1.-release));
					size*=sqrt(release)*smoothstep(.0,.035,t);
					vec3 bulb=NORMAL+axis*dot(axis,NORMAL)*(stretch-1.);
					bulb.y*=flattening;
					local+=size*bulb;
					vec3 sn=NORMAL-axis*dot(axis,NORMAL)*(1.-1./stretch);
					sn.y/=flattening;
					NORMAL=normalize(sn);
					thickness=2.*size*flattening;
					height=.5+.5*bulb.y;
					liquid_uv=bulb.xz*.47+bundle.xy*23.+k*.48;
					opacity=open*release*smoothstep(.0,.027,t)*(.24+.76*load)*(raft?.72:1.);
				}
			}
		}else if(part==1.){
			// Stretch trapped air in the lee. The front compresses, while
			// water behind the foot loses its forward momentum progressively.
			float reach=1.-exp(-age*5.1);
			float width=(span+.27*lift*reach+.077*age)*(.95+.27*n);
			local.xz=current*age+vec2(carry*.14*reach,0.)+radial*width*f;
			local.x+=carry*reach*(.11*radial.x-.078)*f;
			float relief=.039*load*(.52+.79*n)*sin(PI*f)*(1.-smoothstep(.18,.75,age));
			local.y=.008+relief+level(centre+frame*local.xz,TIME);
			opacity=smoothstep(.018,.14,age)*(1.-smoothstep(.37,1.07,age))*(.24+.76*feed);
			opacity*=smoothstep(.0,.33,f+.12)*(1.-smoothstep(.60,1.,f))*min(1.,lift*.49);
			// Rotate the patches around local eddies without making the
			// fine pores stretch over the entire expanding wake.
			vec2 drift=local.xz-current*age-vec2(carry*.14*reach,.0);
			vec2 stable=drift/(.43+.76*reach);
			vec2 swirl=vec2(sin(8.*stable.y-3.8*age),cos(stable.x*7.+age*3.3));
			liquid_uv=stable*6.8+vec2(seed*29.,age*.34)+swirl*.26;
			air=.97;
			thickness=.008+.037*load*(1.-f)*opacity;
			NORMAL=vec3(.0,1.,.0);
		}else if(return_lip){
			float id=floor((part-5.)/12.);
			float layer=part-5.-12.*id;
			float tau=2.*lift*(.78+.13*id)/9.81;
			float strength=smoothstep(.72,2.89,lift);
			float scale=1.45+2.58*strength;
			float dt=age-tau;
			float t=dt/sqrt(scale);
			local=vec3(.0,-.5,.0);
			if(t>=.0 && t<.19){
				vec3 norm;
				float mask;
				vec3 body=scale*drop_shape(vec3(j,f,layer),t,fract(seed+id*.317),1.,norm,mask);
				if(mask>.0){
					vec2 dir=heavy_axis(id,seed);
					vec2 hit=redirect(dir*(span+(.52+.06*id)*lift*tau)+advection*tau,wall).xy;
					// The root follows the live water, while the free edge
					// retains a fraction of the tangential impact velocity.
					vec2 tangent_v=dir*(.52+.06*id)*lift+vec2(carry,0.);
					vec2 base=hit+current*dt;
					local.xz=base+body.xz+tangent_v*body.y*.097;
					local.y=level(centre+frame*base,TIME)+body.y;
					if(layer<.5)local.y=mix(level(centre+frame*local.xz,TIME),local.y,smoothstep(.0,.47,f));
					NORMAL=norm;
					opacity=mask*(.37+.63*strength);
					opacity*=smoothstep(.0,.041,bed.z+dot(bed.xy,hit));
					if(layer<1.5)opacity*=smoothstep(.0,layer<.5?.29:.37,f);
					air=layer<.5 ? .19+.42*smoothstep(.61,1.,f) : .13;
				}
			}
		}else{
			// Correlated droplet bundles detach over the duration of the
			// strike. Small satellite drops spread further than the core.
			float delay=.014+(fine?.104:.159)*bundle.x*bundle.x;
			float t=max(.0,age-delay);
			vy*=.62+.56*bundle.z+.22*(rnd.y-.5)+(fine?.153:.0);
			vr*=.72+.85*bundle.x+.25*(rnd.z-.5);
			vec2 start=radial*(span+.64*delay*vr)+tangent*(.046*n);
			float launch_height=.67*delay*vy;
			if(!fine && j<3.){
				radial=heavy_axis(j,seed);
				start=radial*span;
				t=age;
				vy=lift*(.78+.13*j);
				vr=lift*(.52+.06*j);
				launch_height=.0;
			}
			vec2 motion=radial*vr+advection;
			vec3 v=vec3(motion.x,vy-9.81*t,motion.y);
			local.xz=start+advection*age+radial*vr*t;
			local.y=launch_height+t*(vy-4.905*t);
			float strength=clamp(.42+.22*lift,.46,1.18);
			opacity=smoothstep(.0,.026,t)*mix(.13,1.,open);
			if(!fine && j<3.) opacity=smoothstep(.0,.02,t);
			if(opacity>.001 && local.y>-.34){
				float launch=level(centre,TIME-age)-wake_height(centre);
				float receiver=level(centre+frame*local.xz,TIME);
				// Land on the moving receiver exactly when the solver gets
				// the impulse, even if the trough has moved since takeoff.
				if(!fine && j<3.)launch=mix(launch,receiver,smoothstep(.65,1.,t*4.905/vy));
				local.y+=launch;
				opacity*=smoothstep(-.018,.024,local.y-receiver);
				if(fine){
					vec2 corner=NORMAL.xy*1.41421;
					vec2 speed=(MODELVIEW_MATRIX*vec4(v,0.)).xy;
					vec2 dir=speed/max(.001,length(speed));
					vec2 xy=corner.x*vec2(dir.y,-dir.x)+corner.y*dir*(1.+.26*length(speed));
					float r=(.0015+.0034*rnd.z*rnd.z)*strength;
					local+=r*transpose(mat3(MODELVIEW_MATRIX))*vec3(xy,.0);
					liquid_uv=corner;
					air=.54+.34*rnd.y;
				}else{
					float r=(j<3.?.0095:.0021+.0047*pow(rnd.z,3.))*strength;
					vec3 axis=normalize(v+vec3(.001));
					float stretch=1.+min(1.94,.27*length(v));
					vec3 tip=axis*dot(NORMAL,axis);
					local+=(NORMAL+tip*(stretch-1.))*r;
					NORMAL=normalize(NORMAL-tip*(1.-1./stretch));
					air=.34+.44*rnd.x;
				}
			}else opacity=.0;
		}
		if(!bow && !return_lip && opacity>.0){
			vec3 collision=redirect(local.xz,wall);
			if(collision.z>.0){
				local.xz=collision.xy;
				// Turn part of the inward impulse upwards. It drains away
				// before a returning heavy drop hands back its momentum.
				float rise=1.-smoothstep(.12,.36,age);
				if(part==2. && j<3.)rise=1.-smoothstep(.41,.98,age*4.905/(lift*(.78+.13*j)));
				local.y+=rise*min(.28,collision.z*.94)*(part==1.?.16:1.);
				air=mix(air,.92,smoothstep(.0,.067,collision.z));
			}
			if(body_contact.z>.0 && (part<.0 || part==.0 || part==3.)){
				vec2 body=transpose(frame)*(body_contact.xy-MODEL_MATRIX[3].xz);
				vec2 v=local.xz-body;
				float depth=max(.0,body_contact.z-length(v));
				local.xz+=v*(depth/max(.004,length(v)));
				local.y+=depth*(.29+.43*side);
				air+=.18*smoothstep(.0,.084,depth);
			}
		}
		if(!bow){
			// Anchor the submerged foot on the wet portion of the bed.
			// Free drops may clear the shore but cannot erupt from dry soil.
			float column=bed.z+dot(bed.xy,local.xz);
			if(part==1. || part== -2.)opacity*=smoothstep(.0,.052,column);
			else opacity*=smoothstep(-.029,.023,column+max(.0,local.y));
		}
		detail_pos=(local-vec3(advection.x*age,age*.64,advection.y*age))*19.+seed*17.;
		if(!bow && (part==.0 || part==3.)){
			// Use material coordinates on both skins. During expansion pores
			// travel with a finger and tear through both sides at the same site.
			vec3 parcel=local-vec3(advection.x*age,0.,advection.y*age);
			detail_pos=vec3(radial*(3.4+f*3.1),f*(6.+load*4.7)-age*1.24)+seed*17.
					+parcel.xzy*(9.3/(1.+age*2.3));
		}
		if(bow)detail_pos=vec3(liquid_uv,radial.y)*2.92;
		if(drop && opacity<.001) local=vec3(.0,-.5,.0);
		VERTEX=local;
		state=vec4(opacity,height,air,age);
	}
}

void fragment(){
	float alpha=state.x;
	float air=clamp(state.z,.0,1.);
	vec3 n=normalize(NORMAL);
	bool shell=part==0. || part==3.;
	float bubbles=.0;
	float depth=.0;
	float face=.0;
	if(part==4.){
		float d=dot(liquid_uv,liquid_uv);
		n=normalize(vec3(liquid_uv,sqrt(max(.001,1.-d))));
		alpha*=.81*(1.-smoothstep(.23,1.,d));
	}else if(part!=2. && part<4.5){
		vec2 cell_uv=liquid_uv*8.6;
		float pixel=length(fwidth(cell_uv));
		float hole=fleck_noise(liquid_uv*2.7);
		float grain=fleck_noise(liquid_uv*7.8+hole*1.5);
		float fine=fleck_noise(liquid_uv*16.+grain);
		float density=.44*hole+.34*grain+.22*fine;
		air=clamp(air*(.26+1.19*density),0.,1.);
		// Filter cellular walls and hollows before they become subpixel.
		vec3 cells=bubble_distances(cell_uv+.43*grain,pixel);
		float edge=1.-smoothstep(.028,.16+.44*pixel,cells.y);
		float pore=1.-smoothstep(.05,.19+.31*cells.z,cells.x);
		float resolved=1.-smoothstep(.19,.93,pixel);
		bubbles=resolved*(.26*edge-.29*pore);
		if(shell){
			vec3 geo=cross(dFdx(VERTEX),dFdy(VERTEX));
			n=normalize(geo+VIEW*1.e-14);
			// Both faces address the same material coordinates. Holes in
			// the thinning wall propagate between the surviving fingers.
			float strand=fleck_noise(liquid_uv*vec2(6.6,1.7)+.38*hole);
			float splash=vnoise3(detail_pos*1.37+.28*grain);
			float fine_mist=vnoise3(detail_pos*4.2+fine);
			float film=.24*density+.18*strand+.35*splash+.23*fine_mist;
			float thin=1.-smoothstep(.009,.075,thickness);
			float rupture=smoothstep(.059,.365,state.w);
			float edge_loss=smoothstep(.65,1.,state.y)*(1.-attached);
			float tear=.21+.16*state.y+.296*rupture+.105*thin+.068*attached+.12*(.49-strand);
			tear+=edge_loss*(.104+.13*(1.-grain))*(1.-rupture);
			tear+=.084*smoothstep(.38,.85,state.y)*rupture;
			float breaks=smoothstep(tear-.053,tear+.047,film);
			alpha*=breaks*(1.-.32*edge_loss);
			air=mix(air,.87,.54*rupture+.29*(1.-breaks))+.56*(fine_mist-.5)+.29*(splash-.5);
			n=normalize(n+vec3(strand-grain,fine_mist-hole,splash-fine)*(.61+.47*thin));
		}else if(part==1.){
			float patch=fleck_noise(liquid_uv*.89+.39*fine);
			float froth=density+.54*bubbles+.51*(patch-.48);
			alpha*=smoothstep(.33,.61,froth)*(.58+.59*grain);
			air=mix(air,.98,.36*grain+.19*patch);
			air*=.82+.24*grain;
			n=normalize(n+vec3(.37*(hole-grain),0.,.41*(grain-fine)));
		}else{
			float skin=vnoise3(detail_pos*3.2);
			air*=.71+.46*skin;
			float lit=smoothstep(.34,.54,density*.47+.53*skin+.35*bubbles);
			alpha*=part== -3.?.64+.36*lit:lit;
			n=normalize(n+vec3(grain-fine,skin-hole,hole-grain)*.49);
		}
		air=clamp(air+.63*bubbles,.0,1.);
		face=abs(dot(n,VIEW));
		// Oblique views pass through more aerated liquid. The denser
		// root occludes what is behind it while the rolled rim transmits.
		depth=1.-exp(-thickness*(5.8+22.*air)/max(.31,face));
		alpha*=smoothstep(.045,.27,length(VERTEX));
	}
	if(part>=4.5 || part==2. || part==4.) alpha*=smoothstep(.08,.37,length(VERTEX));
	if(alpha<.006) discard;
	if(part>4.5){
		// The film thickens around the foot. Very small corrugations
		// split a long highlight while keeping the main silhouette.
		float layer=mod(part-5.,12.);
		if(layer<1.5){
			float s=vnoise3(detail_pos*3.3);
			float b=vnoise3(detail_pos*6.2);
			n=normalize(n+(vec3(s,b,1.-s)-.5)*(.11+.24*air));
			air*=.74+.33*b;
		}
	}
	if(dot(n,VIEW)<0.) n=-n;
	NORMAL=n;
	float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	float glint=smoothstep(.1,.85,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n)).y);
	vec3 glass=vec3(.013,.052,.064)+vec3(.097,.132,.14)*glint;
	ALBEDO=mix(glass,vec3(.53,.65,.66),air*air);
	SPECULAR=.43;
	ROUGHNESS=.09+.34*air*air;
	EMISSION=vec3(.25,.32,.36)*(.076+rim*.59+glint*.184);
	ALPHA=clamp(alpha*(.39+.43*air+.35*rim),0.,.98);
	if(shell || part<.0 || part==1.){
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
		float up=(mat3(INV_VIEW_MATRIX)*n).y;
		float sky=.5+.5*up;
		float lace=clamp(bubbles+.34*air,.0,1.);
		float scatter=clamp(air*(.24+.63*depth)+.19*lace,.0,1.);
		float cavity=.62+.38*smoothstep(.0,.47,state.y);
		float sun=estuary?pow(max(.0,dot(ray,vec3(-.55,.53,-.645))),92.):.0;
		vec3 dense=mix(vec3(.013,.067,.079),vec3(.049,.158,.165),sky);
		vec3 white=mix(vec3(.19,.31,.34),vec3(.76,.82,.79),.16+.84*sky);
		float band=exp(-abs(ray.y-.14)*13.);
		float fresnel=.0204+.9796*pow(1.-clamp(face,.0,1.),5.);
		vec3 env=vec3(.39,.52,.61)*(.11+.76*glint+.59*band);
		ALBEDO=mix(dense,white,scatter*scatter)*cavity;
		ROUGHNESS=.083+.38*scatter+.095*lace;
		BACKLIGHT=mix(vec3(.033,.092,.107),vec3(.26,.31,.32),scatter)*(.87-.55*depth);
		EMISSION=env*(.028+.79*fresnel+.22*band)*(1.-.54*scatter)
				+white*(.087*scatter+.12*lace)*cavity+vec3(1.,.91,.78)*sun*(1.-.83*scatter)*1.84;
		ALPHA=clamp(alpha*(.23+.42*depth+.27*air+.35*rim),.0,.95);
		if(shell && alpha>.02){
			// Follow a ray through the measured chord, clamping to opaque
			// background and rejecting a boot or rock in front of the hit.
			vec3 inner=refract(-VIEW,n,.75019);
			vec3 exit_point=VERTEX+inner*min(.21,thickness/max(.44,face));
			vec4 projected=PROJECTION_MATRIX*vec4(exit_point,1.);
			vec2 uv=.5+.5*projected.xy/max(.01,projected.w);
			float buffer=textureLod(drop_depth,uv,0.).r;
			float z=-INV_PROJECTION_MATRIX[3].z/(INV_PROJECTION_MATRIX[2].w*buffer+INV_PROJECTION_MATRIX[3].w);
			vec2 margin=min(uv,1.-uv);
			float hit=smoothstep(.0,.028,min(margin.x,margin.y))*smoothstep(.0,.041,z+VERTEX.z);
			vec3 image_rgb=min(textureLod(drop_scene,uv,0.).rgb,vec3(1.12));
			vec3 transmitted=mix(dense,image_rgb,hit*(1.-smoothstep(.93,3.6,z+VERTEX.z)));
			EMISSION+=transmitted*(1.-depth)*(.42-.29*fresnel);
		}
	}
	if(part>4.5 || part==2.){
		// Two interfaces for a sphere. Exit normal comes from the chord
		// through a unit sphere. A thin sheet has just one resolved face.
		float layer=part==2. ? 2. : mod(part-5.,12.);
		float sphere=step(1.5,layer);
		float radius=mix(.0075,layer<2.5?.010:.0038,sphere);
		if(part==2.)radius=.0046;
		vec3 inner=refract(-VIEW,n,.75019);
		vec3 exit_normal=n-2.*inner*dot(inner,n);
		vec3 bent=mix(inner,refract(inner,-exit_normal,1.333),sphere);
		vec2 offset=(bent+VIEW).xy*vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1])*radius/max(.12,-VERTEX.z);
		vec2 uv=SCREEN_UV+offset*inversesqrt(1.+dot(offset,offset)*136.);
		vec2 span=min(uv,1.-uv);
		// The screen copy contains opaque scenery only. Reject foreground
		// objects and replace off-screen rays with water or the overcast sky.
		float sampled_z=textureLod(drop_depth,uv,0.).r;
		float z=-INV_PROJECTION_MATRIX[3].z/(INV_PROJECTION_MATRIX[2].w*sampled_z+INV_PROJECTION_MATRIX[3].w);
		float ok=smoothstep(.0,.023,min(span.x,span.y))*smoothstep(.0,.061,z+VERTEX.z);
		vec3 bed=textureLod(drop_scene,uv,0.).rgb;
		float above=(mat3(INV_VIEW_MATRIX)*bent).y;
		vec3 trans=mix(vec3(.026,.075,.079),min(bed,vec3(.84))*vec3(.78,.92,.96),ok*(1.-smoothstep(.85,3.6,z+VERTEX.z)));
		trans=mix(trans,vec3(.29,.36,.42),smoothstep(-.11,.41,above));
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
		vec3 into=mat3(INV_VIEW_MATRIX)*refract(-VIEW,n,.7502);
		float band=exp(-abs(ray.y-.127)*24.);
		float horizon=1.-smoothstep(.01,.38,abs(ray.y-.08));
		float edge=pow(1.-clamp(dot(n,VIEW),0.,1.),5.);
		float bright=estuary ? pow(max(.0,dot(ray,vec3(-.55,.53,-.645))),80.) : .0;
		float focus=estuary ? pow(max(.0,dot(-reflect(into,mat3(INV_VIEW_MATRIX)*n),vec3(-.55,.53,-.645))),32.) : .0;
		vec3 reflection=vec3(.37,.47,.55)*(.06+1.28*glint+.21*horizon+1.54*band);
		float fresnel=.0204+.9796*edge;
		float caustic=exp(-abs(above+.06)*32.);
		float wall=smoothstep(.84,.996,state.y)*float(layer<.5);
		vec3 sheen=mix(trans,reflection,clamp(fresnel+.17*air+.17*wall,.0,1.));
		ALBEDO=glass*.11+vec3(.31,.39,.42)*air*air;
		EMISSION=sheen+vec3(1.,.92,.84)*(bright*4.2+focus*.32+.33*caustic)
				+vec3(.61,.79,.86)*wall*(.10+.68*band)+reflection*.27*band;
		ROUGHNESS=.051+.16*air*air;
		ALPHA=clamp(alpha*(.48+.16*air+.41*rim+.11*wall+.19*sphere),.0,.96);
	}
}
