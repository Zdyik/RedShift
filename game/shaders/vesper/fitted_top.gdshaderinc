// Local layouts for the two market counters and the feeder plinth.
// Blockage by a lip and its curved foot share one distance field.
float flange_gap(vec2 p,vec2 half_width,float radius){
	vec2 q=abs(p)-half_width+radius;
	return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-radius;
}

float fitting_light_loss(float gap,float reach,float px){
	float d=max(0.,gap);
	float broad=1.-d*inversesqrt(d*d+reach*reach);
	return .43*broad+.37*(1.-smoothstep(0.,.012+min(.021,px),d));
}

// Project the caster from the eave fitting 1.264 m above the steel.
// The source has a finite width, so the shoulder grows towards the tip.
float fitting_penumbra(vec2 p,vec2 centre,float radius,float height,float px){
	vec2 v=(centre-vec2(.18,.663))*height/(1.264-height);
	float t=clamp(dot(p-centre,v)/max(.0001,dot(v,v)),0.,1.);
	float d=length(p-centre-t*v)-radius*(1.+.22*t);
	float feather=.016+t*.39*height+min(.027,px);
	return 1.-smoothstep(-feather*.8,feather,d);
}

vec2 cup_offset(vec2 p,bool coffee){
	if(coffee){
		vec2 q=p-vec2(.789,.363);
		q.x-=.185*clamp(round(q.x/.185),0.,3.);
		return p.y<.21?p-vec2(1.27,.057):q;
	}
	vec2 front=p-vec2(.788,.214);
	front.x-=.194*clamp(round(front.x/.194),0.,2.);
	vec2 back=p-vec2(.885,.005);
	back.x-=.194*clamp(round(back.x/.194),0.,1.);
	return dot(front,front)<dot(back,back)?front:back;
}

float booth_top(vec2 p,vec3 eye,bool coffee,float px,float close,
		inout vec3 base,inout vec3 light,inout float rough){
	vec2 socket=abs(p)-vec2(1.46,.575);
	float shadow=fitting_light_loss(length(socket)-.113,.133,px);
	vec2 cup=cup_offset(p,coffee);
	// Find the nearest cup in the sheared coordinates of the drop shadow.
	vec2 q=mix(p,vec2(.18,.663),.076);
	if(p.x>.58 && p.x<1.65 && abs(p.y)<.57){
		vec2 centre=q-cup_offset(q,coffee);
		shadow=max(shadow,.68*fitting_penumbra(p,centre,.068,.149,px));
		// Matte glaze replaces the cold specular streak in reflected cups.
		vec2 hit=p-eye.xz*.063/max(.22,eye.y);
		float china=1.-smoothstep(.028,.104,length(cup_offset(hit,coffee)));
		light+=vec3(.109,.069,.031)*china*close;
	}
	float appliance;
	if(coffee){
		appliance=flange_gap(p+vec2(.41,0.),vec2(.4905,.255),.014);
		appliance=min(appliance,flange_gap(p+vec2(1.214,-.002),vec2(.163,.197),.011));
		appliance=min(appliance,flange_gap(p-vec2(.419,.153),vec2(.23),.01));
		appliance=min(appliance,length(p-vec2(.971,.055))-.084);
	}else{
		vec2 stove=p+vec2(.24,.056);
		stove.x-=.592*clamp(round(stove.x/.592),-1.,1.);
		appliance=length(stove)-.217;
		float centre_x=.592*clamp(round((mix(p.x,.18,.17)+.24)/.592),-1.,1.)-.24;
		shadow=max(shadow,.61*fitting_penumbra(p,vec2(centre_x,-.056),.205,.32,px));
		// Reflect the nearest heating ring about the table plane. Soften
		// the image according to the roughness of the brushed surface.
		vec2 ray=stove-eye.xz*.059/max(.19,eye.y);
		float reflected=abs(length(ray)-.151);
		float strength=1.-smoothstep(.01,.044+.18*rough,reflected);
		light+=vec3(.31,.048,.009)*strength*close;
	}
	shadow=max(shadow,fitting_light_loss(appliance,.139,px));
	shadow=max(shadow,fitting_light_loss(length(cup)-.053,.087,px));
	float wipe=texture(brush,p*vec2(.23,5.7)).r;
	float scores=texture(scrapes,p*vec2(.79,1.4)).r;
	float stain=smoothstep(.25,.75,wipe)*(1.-smoothstep(.013,.16,appliance));
	base*=mix(vec3(1.),vec3(.81,.62,.46),stain*close);
	rough=clamp(.27+.24*wipe+.23*scores-.11*stain,.24,.7);
	return shadow;
}

float cabinet_top(vec2 p,int sizes,float px){
	int bay=clamp(int(round(p.x/1.066))+1,0,2);
	p.x-=float(bay-1)*1.066;
	bool large=(sizes & (1<<bay))!=0;
	float w=large?.475:.275;
	float gap=flange_gap(p-vec2(0.,large?.036:-.065),vec2(w,.245),.006);
	float half_depth=large?.049:.0995;
	float strap=flange_gap(vec2(abs(p.x)-w+.063,p.y-.378+half_depth),vec2(.051,half_depth),.002);
	return max(fitting_light_loss(gap,.154,px),fitting_light_loss(strap,.024,px));
}
