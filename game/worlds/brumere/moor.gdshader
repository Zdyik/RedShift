shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "setts.gdshaderinc"
#include "res://shaders/rain_shelter.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "ground_layers.gdshaderinc"
#include "contact_field.gdshaderinc"
uniform vec2 origin;
uniform float ground_zoom=1.;
uniform bool water_visible = false;
uniform bool has_shingle=false;
uniform sampler2DArray footprints : repeat_disable, filter_nearest;

float pebble_cover(vec2 p){
	vec2 tile=floor(p/96.);
	ivec2 slot=ivec2(tile)&ivec2(7);
	int layer=slot.x+8*slot.y;
	vec2 q=p-96.*tile;
	ivec2 cell=ivec2(q*.5);
	int id=cell.x+48*cell.y;
	int address=int(texelFetch(footprints,ivec3((id/4)%64,id/256,layer),0)[id%4]);
	if(address==0) return 0.;
	vec3 owner=texelFetch(footprints,ivec3(63,63,layer),0).xyz;
	if(owner.z<.5 || any(notEqual(owner.xy,tile*96.))) return 0.;
	float shade=0.;
	for(int i=0;i<address%32;i++){
		int at=address/32+i;
		vec4 item=texelFetch(footprints,ivec3(at%64,at/64,layer),0);
		vec2 d=q-item.xy;
		if(dot(d,d)>2.89*item.z*item.z) continue;
		float yaw=floor(item.w)*(TAU/512.);
		vec2 axis=vec2(cos(yaw),sin(yaw));
		vec2 r=vec2(dot(axis,d),dot(vec2(-axis.y,axis.x),d))/max(vec2(.004),vec2(item.z,fract(item.w)));
		float footprint=dot(r,r);
		shade=max(shade,1.-smoothstep(.69,2.35,footprint));
	}
	return shade;
}
uniform sampler2D crown_mask : repeat_enable, filter_linear;
uniform vec2 street_origin;
uniform int street_slabs = 0;

// Signed plan distance to the masonry returns, including the two shorter
// paving slabs flanking each railway. A curb projects 6 mm beyond the slab.
float curb_gap(vec2 p, float rail) {
	vec2 block = round((p-street_origin)/80.);
	if(any(greaterThan(abs(block),vec2(2.)))) return 16.;
	int bit = int(block.x+2.)+5*int(block.y+2.);
	if((street_slabs & (1<<bit))==0) return 16.;
	vec2 q = abs(p-street_origin-block*80.);
	bool split = rail<40.;
	if(split) q.y=abs(q.y-26.);
	vec2 d = q-vec2(34.006,split ? 8.006 : 34.006);
	return length(max(d,vec2(0.)))+min(max(d.x,d.y),0.);
}
// Town materials never enter the wild ground pass.
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
varying vec3 face;
varying vec3 chart;

void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	pos.xz += origin;
	face = NORMAL;
	// 1380 metres is an integer number of all six scan periods.
	// Reduce the origin at the vertex so the fragment UVs keep sub-mm
	// precision in faraway districts and interpolate across the wrap.
	chart = VERTEX;
	chart.xz += mod(MODEL_MATRIX[3].xz+origin,vec2(1380.));
}

void fragment(){
	vec2 p = pos.xz;
	// Keep the same physical bed through refraction and after immersion.
	// The two charts meet in the wet intertidal band.
	float flooded=water_visible && UV.y==.0 && UV.x>9. ?
		smoothstep(.025,.32,-pos.y) : .0;
	float patchiness = .5;
	float stain = .5;
	if(flooded<1.){
		patchiness = fbm2(p*.086,3);
		stain = fbm2(p*.72,3);
	}
	vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 dx = dFdx(chart);
	vec3 dy = dFdy(chart);
	float distance_m = length(VERTEX);
	// Convert the projected pixel footprint to the original survey lens.
	// At grazing angles the area derivative guards against sampling
	// unresolvable pores. Physical tide, wake and parallax keep real metres.
	float cell_m=sqrt(length(cross(dx,dy)));
	float sample_m=min(distance_m,max(distance_m/ground_zoom,cell_m*520.));
	vec3 up = normalize(face);
	float exposure = rain_exposure(pos,distance_m);
	float flow_px = max(length(dx.xz),length(dy.xz));
	vec3 natural = vec3(0.);
	vec3 ground_n = NORMAL;
	float ground_ao = 1.;
	float ground_r = .86;
	if(UV.y<1. && flooded<1.){
		vec4 contact = local_contacts(pos,dx,dy,distance_m);
		vec3 joint = contact.rgb;
		// Reuse the scanned footprint for both disturbed soil and light
		// transport. No second texture or material per 96 m tile.
		float bed = clamp(max(joint.b,.67*joint.r+.48*joint.g),0.,1.);
		GroundSample soil = countryside(pos,chart,dx,dy,up,eye,UV2,UV.x,distance_m,sample_m,patchiness,stain,bed);
		natural = soil.colour;
		if(fine_contacts && distance_m>92.){
			// Soft contact survives the end of the directional cascade.
			float cover = textureLod(crown_mask,p/3072.+vec2(.5/1024.),0.).a;
			float shade = smoothstep(92.,222.,distance_m)*(1.-smoothstep(762.,1180.,distance_m));
			natural *= mix(vec3(1.),vec3(.31,.41,.48),cover*shade);
		}
		ground_ao = soil.ao;
		ground_r = soil.rough;
		// Separate occluded indirect light from a thin band of darkened
		// wet material. Leave highlights and direct light independent.
		float absorbed = clamp(.76*joint.r+.32*joint.g,0.,.84);
		ground_ao *= 1.-absorbed*(1.-.47*min(1.,soil.colour.g*3.));
		// Root fans share the ground with scanned roots. Keep just the
		// stronger ambient blocker and leave wetness and sun independent.
		ground_ao = min(ground_ao,1.-contact.a);
		float wet_joint = joint.b*(.49+.49*stain);
		natural *= mix(vec3(1.),vec3(.77,.734,.69),wet_joint);
		// Saturated turf darkens broadly, with more specular water on
		// flatter patches. Leave submerged sediment to its own material.
		float soak = pore_wetness(patchiness+.21*stain)*max(0.,up.y)*(.43+.47*patchiness+.17*stain)*mix(.32,1.,exposure);
		natural *= 1.-soak*.212;
		ground_r = max(.15,ground_r-(.115+.056*patchiness)*wet_joint-.194*soak);
		AO_LIGHT_AFFECT = .11*joint.g;
		vec3 slope = soil.slope-up*dot(up,soil.slope);
		// Turf absorbs most of the rainfall. Only compacted, flat pockets
		// retain a reflective layer, away from the tidal bed and root fans.
		float lowland = smoothstep(.975,.999,up.y)*smoothstep(.04,.56,pos.y)
			*(1.-smoothstep(28.,73.,sample_m))*(1.-contact.a)*exposure;
		float pond = lowland*paving_water(.72*patchiness+.38*stain-.179+.12*bed,flow_px);
		natural *= 1.-.31*pond;
		ground_r = mix(ground_r,.119+rain_blur(flow_px),pond);
		slope *= 1.-.977*pond;
		if(pond>.001 && flow_px<.089){
			vec2 fall = up.xz/max(length(up.xz),.019);
			vec2 wave = runoff_slope(vec2(-pos.y*12.,p.y+.48*p.x),fall,patchiness,bed,flow_px,pond);
			wave += shower_slope(p,TIME,cell_m,pond,runoff_velocity(fall,bed,pond))*.158*pond;
			slope += vec3(wave.x,0.,wave.y);
		}
		ground_n = normalize(mat3(VIEW_MATRIX)*(up+slope));
	}
	if(flooded>.0){
		GroundSample receiver=sediment(pos,chart.xz,dx.xz,dy.xz,eye,up,distance_m,sample_m);
		vec3 n=normalize(mat3(VIEW_MATRIX)*(up+receiver.slope-up*dot(up,receiver.slope)));
		natural=mix(natural,receiver.colour,flooded);
		ground_n=normalize(mix(ground_n,n,flooded));
		ground_ao=mix(ground_ao,receiver.ao,flooded);
		ground_r=mix(ground_r,receiver.rough,flooded);
	}
	if(sample_m<60. && UV.y<1.){
		ground_r = filtered_roughness(ground_r,ground_n);
	}
	vec3 urban = vec3(0.);
	vec3 street_sky = vec3(0.);
	vec3 pavement_n = NORMAL;
	float pavement_ao = 1.;
	float gloss = .84;
	if(UV.y>.0){
		// Look down the road and the long axis of a pixel can cover
		// several courses while its width still resolves a wheel groove.
		// Fade the stone survey separately from the longer street marks.
		float far = smoothstep(30.,126.,sample_m);
		float gravel = texture(grit,p*.28).r;
		// Sink individual setts under the two wheel paths in each carriage lane.
		// Both sets of tracks continue through intersections.
		vec2 centre = mod(p,80.)-40.;
		vec2 axis = abs(centre);
		float lane = min(axis.x,axis.y);
		vec2 across_px = abs(dx.xz)+abs(dy.xz);
		vec2 drift = .108*sin(p.yx*.197)+.189*(patchiness-.5);
		vec2 rims = abs(abs(axis-2.54+drift)-.765);
		// Average each pair over its transverse footprint, including the
		// intersecting paths at a crossroads. Break up the compressed grit
		// where cart wheels swing away from the worn track.
		vec2 spread = across_px*.48;
		vec2 marks = smoothstep(vec2(.18),vec2(.73),vec2(vnoise2(p*vec2(1.15,.22)),vnoise2(p*vec2(.22,1.15)))+.43*(stain-.5));
		// At junctions the horses fan out. Do not print a regular grid
		// of straight ruts through the turning area.
		vec2 traffic = (.14+.86*marks)*(.15+.85*smoothstep(vec2(2.8),vec2(10.5),axis.yx));
		vec2 bands = traffic*(1.-smoothstep(vec2(.021),.139+spread,rims+.103*(stain-.5)))
			*(.178/(.178+spread));
		float rut = max(bands.x,bands.y);
		vec2 skirts = traffic*(1.-smoothstep(vec2(.04),.34+spread,rims+.11*(stain-.5)))
			*(.38/(.38+spread));
		float fringe = max(0.,max(skirts.x,skirts.y)-rut);
		float edge_dirt = smoothstep(4.48,5.97,lane+.45*(stain-.5));
		// Track the wheel depressions across LODs. Runoff lingers in two
		// broken ribbons along the kerb, with a drier crown between lanes.
		float hollow = vnoise2(p*.134+8.14);
		bool along_z = axis.x<axis.y;
		float along = along_z ? centre.y : centre.x;
		float side = along_z ? centre.x : centre.y;
		float transverse = along_z ? across_px.x : across_px.y;
		// The gutter follows the kerb down the block, then drains away
		// across the junction. Broken stone lips collect loose cinders.
		float verge = smoothstep(5.75,7.36,max(axis.x,axis.y));
		float scour = vnoise2(p*vec2(2.94,2.61));
		float run = lane-5.63+.28*(stain-.5)+.118*(scour-.5);
		float sluice = (1.-smoothstep(.076,.409,abs(run)))*verge;
		float silt = smoothstep(5.493,5.96,lane+.26*(stain-.5)+.23*(scour-.5))*(1.-smoothstep(6.,6.34,lane))*verge;
		float basin = patchiness*.54+hollow*.46+.123*rut+.231*sluice+.23*(stain-.53)-.064;
		basin += silt*(.083+.246*scour);
		float wet = paving_water(basin+.086*(stain-.5)+.061*rut,flow_px)*exposure;
		float film = max(wet,stone_film(basin)*mix(.24,1.,exposure));
		// Keep the actual bed in the distance. A second, mathematically
		// regular grid here would show through the scan as a moiré.
		vec2 road = sett_chart(p+drift*.54+vec2(-.074,.085)*(stain-.5));
		const float bed_width = 3.72;
		vec3 stone = vec3(.088);
		if (far>.0) {
			stone = textureGrad(setts,sett_bed(road/bed_width),dx.xz/bed_width,dy.xz/bed_width).rgb;
			stone = mix(stone,vec3(dot(stone,vec3(.28,.57,.15))),.46)*vec3(.94,1.,1.13);
		}
		stone *= (.61+gravel*2.94)*(.54+.84*stain);
		float gutter = (1.-smoothstep(.007,.056+transverse*.49,abs(abs(run)-.177)))
			*(.062/(.062+transverse*.49))*verge*(.43+.57*scour);
		stone *= 1.-edge_dirt*(.19+.44*gravel+.11*stain)-.13*rut;
		vec2 grain = texture(detail,p*.47).rg*2.-1.;
		pavement_n = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(grain.x,0.,grain.y)*.055*(1.-.69*wet));
		gloss = mix(.675-.061*rut-.41*film,.161+.084*gravel+.06*planet_weather.x,wet);
		urban = stone*(1.-film*.36-wet*.24);
		if (far<1.) {
			float close = 1.-smoothstep(4.,13.,-VERTEX.z);
			float mask = 1.-far;
			Paving scan = cobbles(road,eye,bed_width,close,basin,stain,exposure);
			// Wheel spray throws fine cinders across the joints. They
			// accumulate on the banks and interrupt the smooth finish.
			float deposit = smoothstep(.095,.173,gravel+.097*(stain-.5)+.019*rut);
			deposit *= (.39+.44*edge_dirt)*(1.-.85*scan.water);
			scan.colour *= mix(vec3(1.),vec3(.52,.45,.38),deposit);
			scan.rough += .16*deposit;
			scan.slope += grain*(.24+.52*deposit)*(1.-.93*scan.water);
			drift_leaves(scan,p,edge_dirt+.39*silt+.21*sluice,1.-smoothstep(9.,24.,-VERTEX.z));
			vec3 tint = scan.colour*(.86-.26*edge_dirt-.13*rut+.15*patchiness);
			tint *= 1.-.48*gutter;
			urban = mix(urban,tint,mask);
			gloss = mix(gloss,scan.rough,mask);
			pavement_ao = mix(1.,scan.ao,mask);
			film = mix(film,scan.film,mask);
			wet = mix(wet,scan.water,mask);
			vec2 slope = scan.slope;
			// Crossfall from the road crown into both gutters. The 80 m
			// blocks have two axes, so turn the flow at the junction.
			float to_kerb = -sign(side)*sign(run);
			vec2 fall = mix(vec2(to_kerb,0.),vec2(0.,sign(along)),sluice);
			if (!along_z) fall = fall.yx;
			// Tip the crown toward the gutter. A standing pool levels
			// out, even where the stone face below slopes the other way.
			slope += fall*(.017+.028*sluice)*verge*(1.-scan.water);
			vec2 course = vec2(-abs(run),along);
			vec2 wash = runoff_slope(course,fall,basin,.41*rut,flow_px,scan.water*(1.-sluice));
			wash += runoff_slope(vec2(abs(along),side),fall,basin,sluice,flow_px,scan.water*sluice);
			slope += wash;
			if(close>.0 && planet_weather.x>.001 && exposure>.001){
				vec2 current = runoff_velocity(fall,sluice,scan.water);
				vec4 strike=struck_surface(p,TIME,cell_m,scan.water,current,eye.xz);
				strike*=max(scan.water,.64*scan.film)*close*exposure;
				slope+=strike.xy;
				urban*=1.-.59*strike.z;
				urban+=strike.w*(vec3(.084,.099,.119)+.39*urban);
				gloss=mix(gloss,.092,.74*strike.w);
			}
			slope -= wake_slope(p)*scan.water*close;
			pavement_n = normalize(mix(pavement_n,normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,slope.y)),mask));
			float gap = max(0.,curb_gap(p,UV.x));
			if(gap<.48){
				float lip = 1.-gap*inversesqrt(gap*gap+.135*.135);
				float mottling = vnoise2(p*11.7);
				float joint = 1.-smoothstep(.003,.034+.028*mottling,gap);
				float rain = (1.-smoothstep(.008,.106+.11*stain,gap))*(.27+.54*patchiness+.18*mottling);
				float near_edge = 1.-smoothstep(25.,91.,distance_m);
				pavement_ao *= 1.-(.42*lip+.24*joint)*near_edge;
				urban *= mix(vec3(1.),vec3(.77,.73,.67),rain*near_edge);
				gloss = mix(gloss,min(gloss,.24),rain*near_edge);
				AO_LIGHT_AFFECT = .09*joint*near_edge;
			}
		}
		// Loose ballast in wheel grooves and behind the curb settles below
		// the stone shoulders. Sample the same pits for colour and normal.
		float banks = clamp((.62+.51*scour)*silt+.42*rut+.21*fringe,.0,1.);
		float gravel_weight = banks*(1.-smoothstep(.023,.161,cell_m));
		if(gravel_weight>.001){
			vec2 st=chart.xz/1.15;
			vec2 sx=dx.xz/1.15, sy=dy.xz/1.15;
			vec3 grit_rgb=textureGrad(aggregate,st,sx,sy).rgb;
			vec2 chip=textureGrad(aggregate_n,st,sx,sy).rg*2.-1.;
			float peak=textureGrad(aggregate_h,st,sx,sy).r;
			float bank_fill=gravel_weight*smoothstep(.24,.73,peak+.25*stain)*(1.-.63*wet);
			urban=mix(urban,grit_rgb*vec3(.71,.58,.46)*(1.-.56*film),bank_fill);
			pavement_n=normalize(pavement_n+mat3(VIEW_MATRIX)*vec3(chip.x,0.,chip.y)*(.54*bank_fill*(1.-.87*wet)));
			gloss=mix(gloss,.77-.41*film,bank_fill*(1.-wet));
		}
		urban*=1.-.17*rut-.076*fringe-.18*silt;
		pavement_ao*=1.-.11*rut-.16*silt;
		gloss = filtered_roughness(gloss,pavement_n);
		// At grazing angles much of the reflected sky lies outside the
		// frame. Estimate the opening down either avenue, broadening it
		// at intersections. Dry joints stay dark between polished crowns.
		vec3 local_n=mat3(INV_VIEW_MATRIX)*pavement_n;
		vec3 cap=normalize(mix(local_n,vec3(.0,1.,.0),.17+.71*wet));
		vec3 reflected=reflect(-eye,cap);
		float crossing=1.-smoothstep(5.,12.,max(axis.x,axis.y));
		float across=mix(along_z ? abs(reflected.x) : abs(reflected.z),
			min(abs(reflected.x),abs(reflected.z)),crossing);
		float sky_gap=1.-smoothstep(.04,.41,across-.41*reflected.y);
		float opening=smoothstep(-.015,.173,reflected.y+.059*sky_gap);
		float fresnel=.022+.978*pow(1.-clamp(dot(eye,cap),.0,1.),5.);
		float crown=smoothstep(.58,.945,pavement_ao)*(1.-.82*smoothstep(.19,.57,gloss));
		// At a low viewing angle each pixel integrates multiple facets.
		// Preserve the reflected light without dark outlines between them.
		float footprint=smoothstep(.018,.151,flow_px);
		crown=mix(crown,.35+.28*film,.62*footprint);
		float polish=mix(.11+.50*film,.83,wet)*(.173+.827*max(crown,wet));
		float return_light=(.19+.81*sky_gap)*(.28+.72*opening)*fresnel;
		street_sky=vec3(.192,.219,.272)*return_light*polish*(1.-.42*banks)
			*(.82+.41*patchiness+.64*planet_weather.w);
		// The approaches are open cinder lots. Distances to the five
		// station axes are independent of the floating origin and tile LOD.
		vec2 town=abs(p-vec2(24640.,21600.)*round(p/vec2(24640.,21600.)));
		float apron=1.-smoothstep(192.,204.,town.x);
		float shoulder=mix(17.87,34.45,apron);
		float rim=town.y+.85*(stain-.5)+1.7*(patchiness-.5);
		float street=1.-smoothstep(2.77,4.09,axis.x+.43*(stain-.5));
		float ash=(1.-smoothstep(shoulder-1.9,shoulder,rim))*smoothstep(33.,41.,town.x+stain)*(1.-street);
		if(ash>.0){
			vec2 st=chart.xz/1.15;
			vec2 sx=dx.xz/1.15, sy=dy.xz/1.15;
			vec3 grit_rgb=textureGrad(aggregate,st,sx,sy).rgb;
			float ridge=textureGrad(aggregate_h,st,sx,sy).r;
			vec2 chip=textureGrad(aggregate_n,st,sx,sy).rg*2.-1.;
			vec2 moor_uv=chart.xz/3.75;
			vec3 turf=textureGrad(meadow,moor_uv,dx.xz/3.75,dy.xz/3.75).rgb;
			vec2 turf_n=textureGrad(sward,moor_uv,dx.xz/3.75,dy.xz/3.75).rg*2.-1.;
			float low=vnoise2(p*vec2(.225,.36)+19.7);
			float damp=.53*patchiness+.32*low+.15*stain;
			float peat=smoothstep(.53,.73,1.-damp+.33*(stain-.5))*smoothstep(4.4,7.7,town.y);
			// Drain feeds the paired culvert mouths. The beaten path widens
			// at the crossings and retains water in two shallow wheel marks.
			float ditch=town.y-6.68+.33*(stain-.5)+.26*(patchiness-.5);
			float bank_side=1.-smoothstep(.28,.78,abs(ditch));
			float path=town.y-9.31+.41*sin(p.x*.19)+.34*(patchiness-.5);
			float trod=1.-smoothstep(.91,1.64,abs(path)+.34*(stain-.5));
			float wheel=1.-smoothstep(.049,.177,abs(abs(path)-.62));
			float green=apron*smoothstep(14.9,19.,town.y+3.2*(stain-.5))*(1.-smoothstep(29.,33.8,town.y));
			float pool=paving_water(damp-.247*(ridge-.5)+wheel*.125+.103*(stain-.5)-.046,flow_px)*(1.-green)*exposure;
			float stream=1.-smoothstep(.08,.247+.19*planet_runoff.x,abs(ditch)+.39*(ridge-.5));
			float water=max(stream,pool*smoothstep(4.13,5.5,town.y));
			peat=max(max(peat,green),(1.-smoothstep(.83,1.77,abs(ditch)))*.84)*(1.-trod);
			vec3 soil=textureGrad(bank,chart.xz/2.3,dx.xz/2.3,dy.xz/2.3).rgb;
			vec3 cinder=mix(grit_rgb*vec3(.92,.83,.75),turf*vec3(.89,.71,.53),peat);
			cinder=mix(cinder,soil*vec3(1.56,1.19,.94),.78*trod);
			cinder*=mix(vec3(1.),vec3(1.07,1.32,.97)*(1.07+.38*low),green);
			cinder*=1.-.48*bank_side-.31*wheel;
			cinder*=.93+.23*smoothstep(.68,1.09,abs(path))*trod;
			cinder*= (.72+.59*stain)*(1.-.38*damp);
			vec2 slope=mix(chip*.56,turf_n*.69,peat)*(1.-.71*far);
			slope.y-=sign(p.y-21600.*round(p.y/21600.))*ditch*bank_side*1.18;
			slope=mix(slope,grain*.019,water);
			if(water>.0 && distance_m<20.){
				float side=sign(p.y-21600.*round(p.y/21600.));
				float toward=sign(p.x-24640.*round(p.x/24640.));
				vec2 fall=mix(vec2(0.,-sign(ditch)*side),vec2(-toward,0.),stream);
				slope+=runoff_slope(vec2(-town.x,ditch),fall,damp,stream,flow_px,stream*water);
				slope+=runoff_slope(vec2(-abs(ditch),p.x),fall,damp,wheel,flow_px,(1.-stream)*water);
				vec2 current=runoff_velocity(fall,stream,water);
				vec2 rings=shower_slope(p,TIME,cell_m,water,current)*.187*exposure;
				slope+=(rings-wake_slope(p))*water*(1.-smoothstep(8.,20.,distance_m));
			}
			pavement_n=normalize(mix(pavement_n,normalize(mat3(VIEW_MATRIX)*(up+vec3(slope.x,0.,slope.y))),ash));
			gloss=mix(gloss,mix(.74-.32*damp+.15*peat,.091+.077*stain+rain_blur(cell_m),water),ash);
			pavement_ao=mix(pavement_ao,mix(.6+.4*ridge,1.,water),ash);
			urban=mix(urban,mix(cinder,vec3(.023,.022,.018)+cinder*.18,water),ash);
			street_sky*=1.-ash;
		}
	}
	float cobble_m=distance_m/min(ground_zoom,3.5);
	if(has_shingle && pos.y<.42 && pos.y> -2.6 && cobble_m<13. && UV.y<1.){
		float cover=pebble_cover(p)*(1.-smoothstep(5.,13.,cobble_m));
		natural*=1.-.49*cover;
		ground_ao*=1.-.53*cover;
	}
	ALBEDO = mix(natural,urban,UV.y);
	EMISSION = street_sky*UV.y;
	NORMAL = normalize(mix(ground_n,pavement_n,UV.y));
	ROUGHNESS = mix(ground_r,gloss,UV.y);
	AO = mix(ground_ao,pavement_ao,UV.y);
}
