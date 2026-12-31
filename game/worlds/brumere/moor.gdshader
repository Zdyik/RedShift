shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "setts.gdshaderinc"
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
		ground_r = max(.15,ground_r-(.115+.056*patchiness)*wet_joint);
		AO_LIGHT_AFFECT = .11*joint.g;
		vec3 slope = soil.slope-up*dot(up,soil.slope);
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
	vec3 pavement_n = NORMAL;
	float pavement_ao = 1.;
	float gloss = .84;
	if(UV.y>.0){
		float far = smoothstep(18.,84.,-VERTEX.z*(sample_m/max(distance_m,.001)));
		float gravel = texture(grit,p*.28).r;
		// Sink individual setts under the two wheel paths in each carriage lane.
		// Both sets of tracks continue through intersections.
		vec2 axis = abs(mod(p,80.)-40.);
		float lane = min(axis.x,axis.y);
		vec2 drift = .155*sin(p.yx*.23)+.19*(patchiness-.5);
		vec2 rims = abs(abs(axis-2.54+drift)-.765);
		float rut = 1.-smoothstep(.068,.265,min(rims.x,rims.y)+.09*(stain-.5));
		float edge_dirt = smoothstep(4.48,5.97,lane+.45*(stain-.5));
		vec2 courses = vec2(3.17,5.92);
		vec2 cells_px = (abs(dx.xz)+abs(dy.xz))*courses;
		float resolved = 1.-smoothstep(.2,.86,max(cells_px.x,cells_px.y));
		vec2 block = p*courses+(stain-.5)*.124+(patchiness-.5)*.211;
		float row = floor(block.y);
		block.x += row*.5+.34*hash12(vec2(row,13.));
		vec2 id = floor(block);
		vec2 hand = mix(vec2(.5),hash22(id),resolved);
		vec2 core = fract(block)-.5;
		core += vec2(core.y,-core.x)*(hand.x-.5)*.083;
		vec2 inset = abs(core)-vec2(.433,.386);
		float d = .096-length(max(inset*vec2(1.,.55),vec2(0.)));
		d -= .041*hand.y+.078*max(.0,.32-gravel);
		float bevel = mix(.88,smoothstep(-.012,.048,d),resolved);
		float sink = .17*(hand.y-.5)+.24*(stain-.5)+.17*rut;
		float wet = smoothstep(.47,.672,patchiness+sink+.094*edge_dirt);
		vec3 stone = mix(vec3(.057,.061,.067),vec3(.172,.144,.114),hand.x);
		stone *= mix(.26,1.,bevel)*mix(.95,1.16,hand.y);
		// Keep the cobble bed at the same scale after the relief and wet
		// normals fade. The scan's mean green reflectance is .088 linear.
		vec2 road = p+drift*.21;
		float bedding = 1.;
		if (far>.0) {
			float granite = textureGrad(setts,road/3.2,dx.xz/3.2,dy.xz/3.2).g;
			bedding = clamp(1.+(granite-.088)*7.,.68,1.44);
		}
		stone = mix(stone,vec3(.117,.106,.097)*bedding,far)*(.42+gravel*2.94)*(.38+stain*1.14);
		float gutter = 1.-smoothstep(.014,.055,abs(abs(lane-5.58)-.17));
		stone = mix(stone,vec3(.22,.145,.077)*(.35+stain),gutter*(1.-far));
		stone *= 1.-edge_dirt*(.19+.44*gravel+.11*stain)-.13*rut;
		float height = (.52*bevel+.43*gravel+.15*patchiness-sink)*(1.-.91*wet)*(1.-far);
		vec3 n = bump_dd(VERTEX,NORMAL,height,.019);
		vec2 grain = texture(detail,p*.47).rg*2.-1.;
		pavement_n = normalize(n+(VIEW_MATRIX*vec4(grain.x,0.,grain.y,0.)).xyz*(.24-.21*far)*(1.-.69*wet));
		gloss = mix(.62+.11*hand.y-.09*rut,.116+.084*gravel,wet);
		urban = stone*(1.-wet*.31);
		if (far<1.) {
			float close = 1.-smoothstep(4.,13.,-VERTEX.z);
			float mask = 1.-far;
			float hollow = vnoise2(p*.134+8.14);
			Paving scan = cobbles(road,eye,3.2,close,patchiness*.54+hollow*.46+.079*rut+.23*(stain-.53)-.064,stain);
			drift_leaves(scan,p,edge_dirt,1.-smoothstep(7.,23.,-VERTEX.z));
			vec3 tint = scan.colour*(.86-.26*edge_dirt-.13*rut+.15*patchiness);
			tint *= 1.-.48*gutter;
			urban = mix(urban,tint,mask);
			gloss = mix(gloss,scan.rough,mask);
			pavement_ao = mix(1.,scan.ao,mask);
			vec2 slope = scan.slope;
			if(parallax && close>.0) slope += disturbance(p,TIME)*scan.water*close;
			slope -= wake_slope(p)*scan.water*close;
			pavement_n = normalize(mix(pavement_n,normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,slope.y)),mask));
			float gap = max(0.,curb_gap(p,UV.x));
			if(gap<.48){
				float lip = 1.-gap*inversesqrt(gap*gap+.135*.135);
				float mottling = vnoise2(p*11.7);
				float joint = 1.-smoothstep(.003,.034+.028*mottling,gap);
				float rain = (1.-smoothstep(.008,.106+.11*stain,gap))*(.27+.54*patchiness+.18*mottling);
				float near_edge = 1.-smoothstep(12.,25.,distance_m);
				pavement_ao *= 1.-(.42*lip+.24*joint)*near_edge;
				urban *= mix(vec3(1.),vec3(.77,.73,.67),rain*near_edge);
				gloss = mix(gloss,min(gloss,.24),rain*near_edge);
				AO_LIGHT_AFFECT = .09*joint*near_edge;
			}
		}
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
			float pool=smoothstep(.606,.713,damp-.247*(ridge-.5)+wheel*.044+.103*(stain-.5))*(1.-green);
			float water=max(1.-smoothstep(.11,.327,abs(ditch)+.39*(ridge-.5)),pool*smoothstep(4.13,5.5,town.y));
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
			if(parallax && water>.0 && distance_m<20.) slope+=(disturbance(p,TIME)-wake_slope(p))*water*(1.-smoothstep(8.,20.,distance_m));
			pavement_n=normalize(mix(pavement_n,normalize(mat3(VIEW_MATRIX)*(up+vec3(slope.x,0.,slope.y))),ash));
			gloss=mix(gloss,mix(.74-.32*damp+.15*peat,.091+.077*stain,water),ash);
			pavement_ao=mix(pavement_ao,mix(.6+.4*ridge,1.,water),ash);
			urban=mix(urban,mix(cinder,vec3(.023,.022,.018)+cinder*.18,water),ash);
		}
	}
	float cobble_m=distance_m/min(ground_zoom,3.5);
	if(has_shingle && pos.y<.42 && pos.y> -2.6 && cobble_m<13. && UV.y<1.){
		float cover=pebble_cover(p)*(1.-smoothstep(5.,13.,cobble_m));
		natural*=1.-.49*cover;
		ground_ao*=1.-.53*cover;
	}
	ALBEDO = mix(natural,urban,UV.y);
	NORMAL = normalize(mix(ground_n,pavement_n,UV.y));
	ROUGHNESS = mix(ground_r,gloss,UV.y);
	AO = mix(ground_ao,pavement_ao,UV.y);
}
