// All charts are in metres from the lower left of a bay. The room, sash
// and the reflected street have different origins and opposite travel.
vec3 brume_street(vec2 pt,vec3 ray,float px,float dirt){
	float incidence=clamp(ray.z,.0,1.);
	vec2 across=pt-ray.xy*(14./max(.25,incidence));
	float awning=smoothstep(-3.,4.,across.y);
	float haze=smoothstep(.08,.4,px);
	float blur=clamp(.013+.014*dirt+px*.39,.012,.18);
	vec2 uv=across/vec2(14.4,-16.)+fract(seed);
	vec3 block=textureGrad(town_fronts,vec3(uv,0.),vec2(blur,0.),vec2(0.,blur)).rgb;
	float sky=smoothstep(15.,25.,across.y+2.4*sin(across.x*.36));
	vec3 street=mix(vec3(.028,.039,.045),vec3(.04,.062,.076)+block*1.45,awning);
	street=mix(street,vec3(.33,.42,.48),sky);
	float fresnel=.069+.51*pow(1.-incidence,4.);
	return mix(street,vec3(.087,.12,.14),haze)*fresnel*(1.-.37*dirt);
}

vec3 brume_parlour(vec2 pt,vec2 bay,vec3 ray,vec2 lottery,float room_id,
		float on,vec3 lamp,float px){
	vec2 slope=ray.xy/max(.024,ray.z);
	float depth=1.67+.86*lottery.y;
	vec3 hit=room_exit(pt/bay,slope*depth/bay);
	vec3 spot=hit*vec3(bay,depth);
	vec2 reach=min(spot.xy,bay-spot.xy);
	// Only the central portion of the furnished plate lives on the back
	// plane. Baked wall returns cannot fold onto a real side wall.
	vec3 c;
	if(hit.z>.9999){
		vec2 extent=vec2(min(.84,.71*bay.x/bay.y),.71);
		vec2 uv=.5+(hit.xy-.5)*extent*vec2(1.,-1.);
		vec2 blur=px*extent/bay*2.13;
		c=textureGrad(town_rooms,vec3(uv,room_id),vec2(blur.x,0.),vec2(0.,blur.y)).rgb;
		c*=(1.42+.43*on)/(.86+.76*dot(c,vec3(.3,.58,.12)));
		c*=.57+.43*smoothstep(.01,.27,min(reach.x,reach.y));
	}else if(reach.x<reach.y){
		// Wainscot, picture rail and plaster on the visible return.
		float seam=abs(fract(spot.z*2.53)-.5);
		vec3 oak=vec3(.092,.043,.019)*(.5+.5*smoothstep(.027,.081,seam));
		c=mix(oak,vec3(.218,.181,.134),smoothstep(.93,1.01,spot.y));
		c*=1.-.64*cover(min(abs(spot.y-1.),abs(spot.y-3.38))-.034,px);
		c*=.33+.51*hit.z;
	}else{
		c=spot.y>bay.y*.5 ? vec3(.17,.143,.114) : vec3(.067,.031,.017);
		c*=.45+.34*hit.z;
	}
	vec3 sky=vec3(.062,.103,.125);
	// Light the jamb and the plaster nearest the suspended lamp. Grazing
	// street views mostly see the side walls and the return of the drape.
	float suspension=.97+.34*lottery.y;
	vec2 center=vec2((.36+.28*lottery.y)*bay.x,2.68+.22*lottery.x);
	vec3 from_lamp=spot-vec3(center,suspension);
	float falloff=1./(.72+dot(from_lamp,from_lamp));
	c=c*(sky+mix(vec3(.57),lamp,.72)*on*(.87+2.8*falloff))+vec3(.002,.004,.006);
	// The source has a fixed depth and is clipped by the first surface.
	if(spot.z>suspension && on>.01){
		vec2 d=pt+slope*suspension-center;
		float radius=max(.04,.248-d.y*.754);
		float u=clamp(d.x/radius,-1.,1.);
		float lip=d.y+.036+.024*sqrt(max(0.,1.-u*u));
		float hood=max(max(-lip,d.y-.177),abs(d.x)-radius);
		float wire=max(.186-d.y,abs(d.x)-.009);
		c+=lamp*on*.068/(.48+dot(d,d)*7.);
		float socket=max(abs(d.x)-.052,abs(d.y-.204)-.031);
		c=mix(c,vec3(.042,.022,.009),cover(min(wire,socket),px));
		float stitch=pow(abs(cos(u*6.283)),12.)*(1.-smoothstep(.009,.027,px));
		float shade=(.19+.96*exp(-62.*dot(d,d)))*(1.-.31*stitch-.41*u*u);
		float binding=cover(min(abs(lip),abs(d.y-.171))-.008,px);
		c=mix(c,lamp*on*shade*(1.-binding*.72),cover(hood,px));
		float bulb=length(d+vec2(.0,.044));
		c+=lamp*on*1.31*cover(bulb-.039,px);
	}
	// A curtain hanging just inside the sash occludes both the light
	// and the far wall. It cannot continue across the sill or ceiling.
	vec2 cloth=pt+slope*.167;
	float hem=.49+.25*lottery.x;
	float pleat=abs(cloth.x-bay.x*(.452+.096*lottery.y))-bay.x*(.035+.227*lottery.x);
	pleat+=.063*sin(2.3*cloth.y+lottery.y*5.);
	float fabric=cover(-pleat,px)*cover(hem-cloth.y,px)*step(.167,spot.z);
	float fold=sin(cloth.x*42.+cloth.y*.47+sin(cloth.x*15.))*(1.-smoothstep(.024,.086,px));
	vec3 linen=vec3(.263,.221,.171)*(.78+.28*fold+.17*fold*fold);
	vec2 to_cloth=cloth-center;
	float pool=.44+1.69/(.88+dot(to_cloth,to_cloth));
	c=mix(c,linen*(sky+lamp*on*pool*(.82+.45*lottery.y)),fabric);
	return c*(1.-.53*pow(1.-clamp(ray.z,0.,1.),3.));
}
