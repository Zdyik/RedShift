// The same lease controls interior light, mullion return and corner view.
// Low floors, overnight offices and residential units follow distinct
// occupancy distributions. Everything is in building space, without time.
float room_use(float level,float wing,float address,bool flats){
	float floor_use=hash12(vec2(level,address));
	float tenant=hash12(vec2(wing+address,level*.73));
	float stack=floor((level+mod(address,4.))/(2.+mod(address,3.)));
	float lease=hash12(vec2(address+57.,stack));
	float building=hash12(vec2(address,35.));
	if(flats) {
		float use=.64*tenant+.17*floor_use+.19*building;
		return smoothstep(.401,.701,use);
	}
	float occupancy=.31*tenant+.29*floor_use+.24*lease+.16*building;
	// Closed floors still have a few late desks. A mostly open plan has
	// dark meeting rooms instead of an uninterrupted luminous stripe.
	float occupied=smoothstep(.395,.59,occupancy);
	float late=smoothstep(.81,.99,tenant);
	float meeting=1.-smoothstep(.055,.22,tenant);
	return mix(.32*late,1.-.89*meeting,occupied);
}

// A fixed white balance per building with variations between adjoining
// storeys. No RGB accent colours. Keep a common lamp at each corner.
vec3 room_white(float address,float level,bool home){
	float system=hash12(vec2(address,140.));
	float local=hash12(vec2(level,address+31.));
	float white=smoothstep(.19,.83,.58*system+.42*local);
	vec3 warm=home?vec3(1.54,.837,.412):vec3(1.39,.954,.611);
	vec3 cool=home?vec3(1.08,1.,.863):vec3(.788,1.045,1.23);
	return mix(warm,cool,white);
}

// Keep a broad wall wash at middle distances when individual fittings
// converge. The partition and the shades are at different depths behind
// the glass, so their silhouettes move relative to each other on a dolly.
vec3 room_return(vec3 room,vec2 pos,vec2 drift,vec2 tenant,float lit,float footprint,vec3 white,bool home){
	float y=dot(room,vec3(.213,.715,.072));
	// In a closed office suppress the bright fittings baked into the
	// photograph. The independent exterior reflection stays visible.
	room*=mix(.24,1.,smoothstep(.07,.33,lit));
	float receiver=smoothstep(.004,.102,y);
	vec2 wall=clamp(pos+drift*1.48,vec2(.0),vec2(1.));
	float ceiling=1.-smoothstep(.08,.84,wall.y);
	float x=wall.x-(.14+.72*tenant.x);
	float lateral=exp2(-22.*x*x);
	float fine=1.-smoothstep(.057,.28,footprint);
	float wall_pool=(.13+.87*ceiling)*(.21+.79*lateral);
	float pool=mix(.31,wall_pool,fine);
	// The photographed material already includes its practical lights
	// and is exposed for occupancy by the caller. Preserve its black point.
	// Only diffuse receivers take the small extra bounce from above.
	float level=lit*(.73+.48*tenant.y);
	float matte=receiver*(1.-smoothstep(.19,.68,y));
	vec3 bounced=white*(.008+.119*pool)*matte*level;
	vec3 interior=room*(.83+level*(.60+.72*pool))+bounced;
	// Preserve the energy of unresolved ceiling spots and task lights
	// when the furniture and walls fall into the same texture mip.
	float integrated=smoothstep(.02,.096,footprint)*(1.-smoothstep(.215,.48,footprint));
	interior+=room*integrated*level*(.54+.78*receiver);
	// An unlit dividing wall or bookcase interrupts a run of bright bays.
	// Its edge and the roller blinds are filtered in suite coordinates.
	float cut=abs(pos.x+drift.x*.94-(.18+.64*tenant.y));
	float width=.014+.058*tenant.x;
	float spread=.005+.19*footprint;
	float partition=1.-smoothstep(width-spread,width+spread,cut);
	interior*=1.-.81*partition*fine*smoothstep(.32,.59,tenant.x);
	vec2 screen=pos+drift*.16;
	float bank=floor(screen.x*(home?2.:4.));
	float drop=hash12(vec2(bank,17.)+tenant*11.);
	float hem=.09+.78*drop;
	float cloth=smoothstep(.57,.83,.71*drop+.29*tenant.y)*
			(1.-smoothstep(hem-.01-footprint,hem+.01+footprint,screen.y));
	// Roller screen, bottom rail and the seam between neighbouring drops.
	// Lose the weave before the slat pitch falls below two pixels.
	float fold=(1.-smoothstep(.002,.009,footprint))*cos(screen.y*276.+drop*7.);
	float join=abs(fract(screen.x*(home?2.:4.))-.5);
	float panel=1.-smoothstep(.484-footprint,.492+footprint,join);
	float rail=1.-smoothstep(.0,.013+footprint,abs(hem-screen.y));
	vec3 fabric=white*(.014+.09*pool)*level*(1.+.31*fold);
	interior=mix(interior,.31*interior+fabric,.78*cloth*fine*panel);
	interior*=1.-.76*rail*cloth*panel*(1.-smoothstep(.006,.058,footprint));
	// A soft highlight shoulder preserves wood, partitions and window
	// shades while still allowing direct interior fixtures to reach HDR.
	float peak=max(max(interior.r,interior.g),interior.b);
	return interior/(1.+.52*max(0.,peak-.67));
}

// Only a ray which reaches the ceiling can see a panel. Use a filtered
// rectangle in the ceiling plane. No painted-on lamp when looking down.
float office_panel(vec3 hit,vec2 size,float depth,vec2 tenant,float pixel_m){
	if(hit.y>.0001 || hit.z>=1.)return 0.;
	float count=max(2.,round(size.x/3.25));
	vec2 spacing=vec2(size.x/count,depth*.5);
	vec2 p=vec2(hit.x*size.x,hit.z*depth);
	vec2 d=abs(fract(p/spacing)-.5)*spacing;
	vec2 half_size=vec2(.43+.26*tenant.y,.156+.11*tenant.x);
	float spread=max(.025,pixel_m*1.12);
	vec2 cover=clamp((min(d+.5*spread,half_size)-max(d-.5*spread,-half_size))/spread,0.,1.);
	float diffuser=cover.x*cover.y*(1.-smoothstep(.39,1.25,pixel_m));
	float indirect=.071*exp2(-dot(d,d)*1.92);
	return (diffuser*1.59+indirect)*smoothstep(.02,.13,hit.z);
}
