// A room behind a pane. The view ray is traced into one box, so depth is real parallax with no extra mesh.
// at: entry point in metres from the room's lower left corner. size: width, height, depth.
// ray: x along the wall, y up, z into the room. Returns light leaving the room toward the eye.
float room_pick(vec2 p, vec2 lo, vec2 hi){ vec2 a=step(lo,p)*step(p,hi); return a.x*a.y; }

vec3 lamp_white(float h){
	// Real lamps: mostly warm, some neutral, a few cool.
	return h<.5 ? vec3(1.,.74,.48) : (h<.86 ? vec3(1.,.88,.72) : vec3(.86,.93,1.));
}

vec3 room_view(vec2 at, vec3 size, vec3 ray, float seed, vec3 lamp, vec3 wall){
	vec3 inv=1./max(abs(ray),vec3(1e-4));
	float tx=(ray.x>0.?size.x-at.x:at.x)*inv.x;
	float ty=(ray.y>0.?size.y-at.y:at.y)*inv.y;
	float tz=size.z*inv.z;
	float t=min(tz,min(tx,ty));
	vec3 hit=vec3(at,0.)+ray*t;
	float deep=clamp(hit.z/size.z,0.,1.);
	vec3 c;
	if(t==ty && ray.y>0.){
		// Ceiling with recessed panels.
		vec2 g=abs(fract(hit.xz/vec2(size.x/ceil(size.x/3.),size.z/ceil(size.z/2.6)))-.5);
		float panel=step(g.x,.3)*step(g.y,.14);
		c=mix(wall*.34,vec3(2.6),panel);
	} else if(t==ty){
		c=mix(vec3(.2,.17,.14),vec3(.24,.25,.27),step(.5,hash11(seed*7.1)))*(.55+.35*(1.-deep));
	} else if(t==tz){
		float up=hit.y/size.y;
		c=wall*(.52+.42*up);
		float n=hit.x/1.15;
		float id=floor(n);
		float h=hash12(vec2(id,seed));
		// Cabinets, a door, shelving, pictures.
		float cab=step(h,.45)*step(hit.y,.9+.5*hash12(vec2(id,seed+3.)));
		c=mix(c,vec3(.17,.14,.12)*(.6+.8*hash12(vec2(id,seed+5.))),cab);
		float door=step(.86,h)*room_pick(vec2(fract(n),hit.y),vec2(.14,0.),vec2(.86,2.15));
		c=mix(c,wall*.26,door);
		float art=step(.55,h)*step(h,.8)*room_pick(vec2(fract(n),hit.y),vec2(.2,1.25),vec2(.8,1.95));
		c=mix(c,mix(vec3(.32,.4,.44),vec3(.55,.35,.22),hash12(vec2(id,seed+9.))),art);
	} else {
		c=wall*(.36+.34*hit.y/size.y)*(1.-.25*deep);
	}
	// One layer of furniture and people standing free of the back wall.
	float d=size.z*(.3+.3*hash11(seed+2.7));
	vec2 m=at+ray.xy*(d*inv.z);
	if(d*inv.z<t){
		float n=m.x/1.5;
		float id=floor(n);
		float x=(fract(n)-.5)*1.5;
		float h=hash12(vec2(id,seed+17.));
		float desk=step(h,.42)*(step(abs(m.y-.72),.03)*step(abs(x),.62)+step(abs(abs(x)-.58),.025)*step(m.y,.72));
		float person=step(.42,h)*step(h,.6);
		float body=step(abs(x),.2-.05*smoothstep(1.1,1.45,m.y))*step(m.y,1.45)+step(length(vec2(x,(m.y-1.62)*.85)),.115);
		float plant=step(.9,h)*step(length(vec2(x*1.2,m.y-1.)),.42);
		c=mix(c,vec3(.075,.07,.07),clamp(desk,0.,1.));
		c=mix(c,mix(vec3(.1,.11,.14),vec3(.2,.12,.09),hash12(vec2(id,seed+21.))),clamp(person*body,0.,1.));
		c=mix(c,vec3(.05,.1,.045),plant);
	}
	return c*lamp;
}

// A shop floor: stocked shelving, a colour on the end wall, tables and customers in front.
vec3 shop_view(vec2 at, vec3 size, vec3 ray, float seed, vec3 brand){
	vec3 inv=1./max(abs(ray),vec3(1e-4));
	float tx=(ray.x>0.?size.x-at.x:at.x)*inv.x;
	float ty=(ray.y>0.?size.y-at.y:at.y)*inv.y;
	float tz=size.z*inv.z;
	float t=min(tz,min(tx,ty));
	vec3 hit=vec3(at,0.)+ray*t;
	vec3 lamp=mix(vec3(1.,.86,.7),vec3(.95,.97,1.),step(.6,hash11(seed+1.)));
	vec3 wall=mix(vec3(.6,.57,.52),vec3(.3,.29,.28),step(.62,hash11(seed+4.)));
	vec3 c;
	if(t==ty && ray.y>0.){
		vec2 g=fract(hit.xz/vec2(1.73,1.6))-.5;
		c=wall*.22+vec3(3.4)*(1.-smoothstep(.07,.11,length(g)));
	} else if(t==ty){
		float tile=step(.03,fract(hit.x/1.2))*step(.03,fract(hit.z/1.2));
		c=mix(vec3(.2,.19,.18),vec3(.34,.27,.2),step(.5,hash11(seed+6.)))*(.6+.4*tile);
	} else {
		float x=t==tz?hit.x:hit.z;
		float dim=t==tz?1.:.72;
		c=wall*(.6+.3*smoothstep(0.,3.,hit.y));
		float row=hit.y/.58;
		float bay=x/2.3;
		float shelf=step(.35,hit.y)*step(hit.y,2.65)*step(.05,fract(bay))*step(fract(bay),.95);
		float n=x/(.2+.16*hash12(vec2(floor(bay),seed)));
		vec2 id=vec2(floor(n),floor(row)+floor(bay)*7.);
		float h=hash12(id+seed);
		float tall=.38+.42*hash12(id+seed+2.);
		vec3 goods=mix(mix(vec3(.55,.5,.42),brand*.7,step(.55,h)),vec3(.24,.27,.3),step(.8,h));
		float box=step(fract(row),tall)*step(.08,fract(n))*step(h,.93);
		c=mix(c,mix(vec3(.13,.115,.1),goods,box),shelf);
		c*=dim;
	}
	float d=size.z*.42;
	vec2 m=at+ray.xy*(d*inv.z);
	if(d*inv.z<t){
		float n=m.x/1.9;
		float id=floor(n);
		float x=(fract(n)-.5)*1.9;
		float h=hash12(vec2(id,seed+31.));
		float table=step(h,.46)*(step(abs(m.y-.86),.05)*step(abs(x),.75)+step(abs(abs(x)-.68),.03)*step(m.y,.86));
		float goods=step(h,.46)*step(.91,m.y)*step(m.y,.95+.3*hash12(vec2(floor(m.x/.3),seed)))*step(abs(x),.66);
		float who=step(.46,h)*step(h,.74);
		float body=step(abs(x),.21-.06*smoothstep(1.05,1.45,m.y))*step(m.y,1.46)*step(.0,abs(x)-.03*step(m.y,.8))+step(length(vec2(x,(m.y-1.63)*.85)),.115);
		c=mix(c,vec3(.22,.16,.11),clamp(table,0.,1.));
		c=mix(c,brand*.45,goods);
		c=mix(c,mix(vec3(.09,.1,.13),vec3(.26,.14,.1),hash12(vec2(id,seed+37.))),clamp(who*body,0.,1.));
	}
	return c*lamp;
}

// Fix lighting clusters to the building. Growing the pixel footprint
// continuously suppresses detail; no LOD boundary assigns new tenants.
float far_lights(vec2 g, vec2 px, float seed){
	float width=max(px.x,px.y);
	float room=hash12(floor(g)+seed);
	room*=room;
	float group=vnoise2(g*vec2(.32,.49)+seed);
	// Preserve the original 1/7 mean of the sixth-power distribution.
	float density=(.32+1.36*group)/7.;
	return mix(mix(room*room*room,density,smoothstep(.125,.56,width)),
		1./7.,smoothstep(.62,2.6,width));
}
