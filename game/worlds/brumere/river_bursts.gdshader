shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "gorge.gdshaderinc"
uniform sampler2D rock_heights : filter_linear,repeat_disable;
varying vec3 shape;
varying vec3 film;

float rock_top(vec2 p){
	return textureLod(rock_heights,p/vec2(12.8,36.)+.5,0.).r;
}
float height_at(vec2 q,float t){
	return chute_height(q,t,chute_sample(q));
}

// The ballistic arc ends on a moving, sloping face. Reproject the
// intersection twice and reject a second obstacle on the flight path.
float return_time(vec2 root,vec2 drift,float level,float lift,float issued){
	float hit=max(.076,lift*(2./9.81));
	for(int i=0;i<2;i++){
		vec2 q=root+drift*hit;
		float target=max(rock_top(q),height_at(q,issued+hit));
		float d=lift*lift+19.62*(level-target);
		hit=(lift+sqrt(max(.0,d)))/9.81;
	}
	return hit;
}

void vertex(){
	vec2 p=INSTANCE_CUSTOM.xy;
	float range_m=distance(CAMERA_POSITION_WORLD.xz,MODEL_MATRIX[3].xz+ACROSS*p.x+DOWNSTREAM*p.y);
	// Keep the reach as a single draw, but fully collapse dormant jets
	// before doing the collision and flight work on their vertices.
	if(range_m>=14.){
		VERTEX=vec3(0.);
		shape=vec3(0.);
		film=vec3(0.);
	}else{
		vec2 outwards=vec2(cos(INSTANCE_CUSTOM.w),sin(INSTANCE_CUSTOM.w));
		vec2 tangent=vec2(-outwards.y,outwards.x);
		vec2 feed=p+outwards*.22-vec2(.0,.16);
		vec4 incoming=chute_sample(feed);
		float key=hash12(p*11.8);
		float energy=INSTANCE_CUSTOM.z*(1.-smoothstep(7.,14.,range_m));
		bool sheet=UV.y<.5;
		bool crown=UV.y>1.5 && UV.y<2.5;
		bool rebound=UV.y>2.5;
		float beat=TIME*.895+hash12(vec2(UV.x,key*55.));
		float age=sheet?.242*VERTEX.y:fract(beat)/.895;
		float issued=TIME-age;
		vec3 rnd=hash33(vec3(UV.x,key*23.,sheet?1.:floor(beat)));
		float branch=sheet?(UV.x-1.5)*2.:(rnd.x>.5?1.:-1.);
		float span=sheet?VERTEX.x:fract(rnd.x*2.);
		float width=span-.5;
		float lateral=(sheet?.219:.268)*width+.067*branch;
		vec2 root=p+tangent*lateral;
		// Fit the fan to the local face rather than projecting a single
		// planar quad through the rock. Pull back with the water level.
		float base=height_at(p,issued);
		for(int i=0;i<4;i++){
			float hold=smoothstep(-.044,.024,rock_top(root)-base);
			root+=outwards*(.038*hold);
			if(hold<=.001) break;
		}
		float level=height_at(root,issued);
		float speed=length(incoming.xy);
		float along=dot(incoming.xy,tangent);
		float incidence=max(.0,-dot(incoming.xy,outwards));
		// Use an incoming crest, the rate of rise at impact and the change
		// in normal momentum to pump the sheet. No free-running burst clock.
		float slope=height_at(feed,issued)-incoming.z;
		float rise=base-height_at(p,issued-.074);
		float head=base-chute_sample(p).z;
		float pulse=smoothstep(-.083,.104,.57*head+.72*slope+.83*rise);
		float force=sqrt(energy)*(.42+.58*pulse)*clamp(.77+.15*incidence+.083*speed,.39,1.15);
		float fingers=sin(13.2*span+key*17.+issued*5.1+branch*1.31);
		float lift=(sheet?2.39+.34*fingers:2.27+1.38*rnd.y)*sqrt(force);
		float sweep=.58*along+branch*(.48+.27*incidence)+width*.91;
		vec2 drift=tangent*sweep+outwards*(.26+.18*incidence+.32*rnd.z);
		float y=level+age*(lift-4.905*age);
		vec2 q=root+age*drift;
		vec3 carrier=VERTEX;
		vec3 extra=vec3(0.);
		shape=carrier;
		float alpha=smoothstep(.126,.54,force);
		alpha*=smoothstep(-.013,.025,level-rock_top(root));
		if(sheet){
			y-=.044*(1.-carrier.y);
			shape.z=key*27.+branch*2.7;
			float spread=.12*age*sin(issued*18.+key*12.+span*7.2);
			q+=outwards*spread;
			alpha*=smoothstep(-.016,.033,y-rock_top(q));
			alpha*=smoothstep(-.027,.039,y-height_at(q,TIME));
		}else{
			float radius=.0021+.0058*rnd.z*rnd.z;
			if(mod(UV.x-1.,3.)==.0) radius+=.0028;
			vec2 halfway=mix(root,q,.5);
			float clearance=level+.5*age*(lift-2.4525*age)-rock_top(halfway);
			if(crown || rebound){
				float hit=return_time(root,drift,level,lift,issued);
				vec2 at=root+hit*drift;
				vec4 current=chute_sample(at);
				float elapsed=age-hit;
				float dt=clamp(elapsed,.0,.35);
				float impact=chute_height(at,issued+hit,current);
				vec2 mid=root+.5*hit*drift;
				clearance=level+.5*hit*(lift-2.4525*hit)-rock_top(mid);
				alpha*=smoothstep(.0,.015,elapsed)*smoothstep(.0,.041,impact-rock_top(at));
				if(crown){
					vec2 axis=normalize(current.xy+vec2(.0,.001));
					vec2 crossflow=vec2(-axis.y,axis.x);
					float size=.013+.38*dt;
					vec2 flow=chute_sample(at+current.xy*(.33*dt)).xy;
					q=at+flow*(.72*dt)+size*(axis*carrier.z*(1.+1.4*dt)+crossflow*carrier.x);
					y=height_at(q,TIME)+.009;
					shape=vec3(carrier.xz,rnd.z*28.);
					alpha*=1.-smoothstep(.078,.329,elapsed);
				}else{
					float kick=.53+.57*rnd.z;
					vec2 velocity=current.xy*.51+tangent*((UV.y-3.5)*1.71);
					q=at+velocity*dt;
					y=impact+dt*(kick-4.905*dt);
					extra=carrier*radius*.56;
					alpha*=1.-smoothstep(.087,.245,elapsed);
				}
			}else{
				// Small parcels stretch in the direction of flight. Larger
				// parcels carry the return crown and two lateral satellites.
				vec2 vel=ACROSS*drift.x+DOWNSTREAM*drift.y;
				vec3 v=vec3(vel.x,lift-9.81*age,vel.y);
				radius*=smoothstep(.0,.022,age)*(1.-smoothstep(.67,.84,age));
				extra=radius*(carrier+.54*normalize(v)*dot(v,carrier));
				alpha*=smoothstep(-.017,.018,y-height_at(q,TIME));
			}
			alpha*=smoothstep(-.006,.017,min(clearance,y-rock_top(q)));
		}
		vec2 pos=ACROSS*q.x+DOWNSTREAM*q.y;
		VERTEX=vec3(pos.x,y,pos.y)+extra;
		film=vec3(alpha,force,UV.y);
	}
}

void fragment(){
	if(film.x<.012) discard;
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	float white=.77;
	float a=film.x;
	if(film.z<.5){
		// Advect the holes with the material. The rim loses coherence
		// first and separates into threads, leaving the wave visible.
		vec2 s=shape.xy*vec2(6.7,5.1)+vec2(shape.z,-TIME*(5.1/.242));
		float noise=vnoise2(s);
		float breakup=vnoise2(2.86*s+noise*1.4);
		float skin=.51*noise+.49*breakup;
		float threshold=.25+.417*shape.y-.052*film.y;
		float edge=smoothstep(.0,.24,min(shape.x,1.-shape.x));
		float pores=vnoise2(4.9*s+noise+breakup);
		float holes=smoothstep(.078+.18*shape.y,.43+.14*shape.y,pores);
		a*=edge*(1.-smoothstep(.46,.88,shape.y))*smoothstep(threshold,threshold+.16,skin);
		a*=(.52+.21*skin)*holes;
		white=.19+.53*skin+.12*shape.y;
	}else if(film.z<1.5 || film.z>2.5){
		vec3 ray=mat3(VIEW_MATRIX)*shape;
		vec3 radial=(ray-VIEW*dot(ray,VIEW))*1.56;
		float r2=dot(radial,radial);
		n=normalize(radial+VIEW*sqrt(max(.001,1.-r2)));
		// Keep a clearer centre, a thin bright rim and a small glint
		// whose side follows the world-space sky, even as the lens turns.
		vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
		float sky=smoothstep(.07,.81,reflected.y);
		white=.21+.43*min(1.,r2)+.26*sky;
		a*=(.54+.31*sky+.22*min(r2,1.))*(1.-smoothstep(.48,.98,r2));
		// Translucent spray is drawn after camera DOF. Soften it inside
		// the near-focus distance before its low-poly silhouette resolves.
		a*=smoothstep(.19,.67,-VERTEX.z);
	}else{
		float pores=vnoise2(shape.xy*7.+shape.z);
		float rim=abs(length(shape.xy)+.19*(pores-.5)-.57);
		a*=.59*(1.-smoothstep(.032,.29,rim))*smoothstep(.24,.68,pores);
		white=.53+.33*pores;
	}
	if(a<.012) discard;
	NORMAL=dot(n,VIEW)<.0?-n:n;
	ALBEDO=mix(vec3(.048,.132,.111),vec3(.76,.84,.81),white);
	ROUGHNESS=.103+.22*white;
	SPECULAR=.32;
	ALPHA=a;
}
