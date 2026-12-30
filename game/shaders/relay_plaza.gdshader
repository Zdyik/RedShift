shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/relay_quarry.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_sweepings.gdshaderinc"
uniform sampler2D concrete_floor_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_r : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	vec2 p=vec2(atan(pos.x,3760.-pos.y)*3570.,pos.z-430.);
	vec2 slab=vec2(3.18,1.59);
	vec2 pixel=max(fwidth(p),vec2(.0001));
	float width=length(pixel);
	float line=abs(mod(p.y+6.36,12.72)-6.36);
	float metal=(1.-smoothstep(.012,.022+width,abs(line-.15)))*.048/(.048+width);
	vec3 shade=mix(vec3(.092,.108,.121),vec3(.143,.147,.149),smoothstep(.14,.16+width,line));
	Mineral m=stone_face(p,slab,shade,.51);
	vec2 grain_offset=hash22(floor(p/slab)+27.81);
	vec4 rock=quarry_cut(6.+floor(3.*grain_offset.y),p*.39+grain_offset,width*.39);
	m.base*=1.+.61*rock.rgb;
	m.relief+=.00093*rock.a;
	m.polish-=.141*rock.a;
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	// The public square is bush-hammered stone with burnished pedestrian
	// tracks. Its veins are not a clear coat. Keep the brass inlays bright.
	float grit=texture(concrete_floor_r,p*.31).r;
	float wear=texture(concrete_floor_d,p*vec2(.037,.081)+.37).g;
	float traffic=smoothstep(.159,.337,wear);
	float rubbed=mix(.74,.485,traffic);
	float polish=clamp(rubbed+.19*(m.polish-.28)+.74*(grit-.83),.38,.89);
	ALBEDO=mix(m.base*mix(.84,1.034,traffic),vec3(.532,.324,.132),metal);
	ROUGHNESS=mix(polish,.337,metal);
	METALLIC=mix(.006,.87,metal);
	SPECULAR=mix(.316,.44,metal);
	EMISSION=m.base*.023+skylight(reflected,2.98+2.17*polish)*(.012+.047*fres);

	// A single quarry scan is cut into different pieces per slab. Keep
	// the gradients continuous, including across cuts and material IDs.
	vec2 scan_uv=p*.31;
	vec2 du=dFdx(scan_uv),dv=dFdy(scan_uv);
	if(pos.z>692.)scan_uv+=grain_offset;
	float response=clamp(1.-metal,0.,1.)*(1.-smoothstep(.026,.16,width*.31));
	float variation=textureGrad(concrete_floor_d,scan_uv,du,dv).g-0.244;
	ALBEDO*=1.+response*clamp(variation*3.7,-.57,.56);
	float relief=m.relief;
	vec2 mineral_xy=textureGrad(concrete_floor_n,scan_uv,du,dv).rg;
	Sweepings debris=sweepings(p,grain_offset,width);
	// Grime follows the drainage strips and collects under the planter
	// plinths. Use the same arc coordinate as the street furniture so it
	// does not slide as the station moves.
	float runoff=0.;
	if(pos.z>692.){
		// Only the narrow caulk is black. The broad skewed groove and the
		// grit held along its lip keep the footprint legible at eye level.
		vec2 inset=(.5-abs(fract(p/slab)-.5))*slab;
		vec2 seam=(1.-smoothstep(vec2(.003),.009+pixel*.67,inset))*.017/(.017+pixel);
		float caulk=max(seam.x,seam.y);
		float edge=min(inset.x,inset.y);
		float fade=1.-smoothstep(.09,.53,width);
		float bevel=(1.-smoothstep(.005,.027+.35*width,edge))*fade;
		float dust=(1.-smoothstep(.006,.103+.12*width,edge))*fade*clamp(.48-variation*3.6,.03,.98);
		float patina=(1.-metal)*fade;
		ALBEDO*=mix(vec3(1.),mix(vec3(.789,.824,.858),vec3(1.179,1.135,1.066),grain_offset.y),patina);
		ALBEDO*=1.-(1.-metal)*(.47*caulk+.157*bevel+.397*dust);
		relief-=(.0047*bevel+.0032*caulk)*(1.-metal);
		ROUGHNESS+=patina*(.17*dust+.136*caulk+.135*(grain_offset.x-.5));
		float avenue=pos.z<782.?711.:(pos.z<928.?853.:(pos.z<1084.?1003.:(pos.z<1239.?1166.:(pos.z<1377.?1312.:1442.))));
		float z=pos.z-avenue;
		float kerb=abs(z)-8.33;
		// Past the last cascade the sun reaches the entire deck. Preserve
		// the long shadows of the street walls and the separate traffic lanes.
		float far_street=smoothstep(113.,346.,length(VERTEX));
		// A street is a flat chord. Reconstruct the lateral distance
		// on its own facet so shadow feet line up even near a joint.
		float turn=round(atan(pos.x,3760.-pos.y)/.026179939)*.026179939;
		float x=pos.x*cos(turn)-(3760.-pos.y)*sin(turn);
		float crosswalk=1.-smoothstep(2.37,3.23,abs(x-1.7));
		float arcades=smoothstep(4.8,19.,abs(z));
		float track=1.-smoothstep(1.36,2.17,abs(abs(z)-11.));
		float skyline=mix(.143,.358,smoothstep(.0,26.,abs(x+4.)))*arcades;
		float block=mix(.38,skyline,arcades)*(1.-.52*track);
		ALBEDO*=mix(1.,block+.112*crosswalk,far_street);
		EMISSION*=1.-far_street*.75;
		ROUGHNESS=mix(ROUGHNESS,.72,far_street);
		SPECULAR=mix(.316,.103,far_street);
		float seat=z<0.?abs(x-29.):min(abs(x+24.),abs(x-42.));
		float post=min(min(abs(x+36.),abs(x+10.)),min(abs(x-19.),abs(x-36.)));
		float shade_dist=min(length(max(vec2(0.),vec2(seat-2.31,abs(kerb+.966)-.642))),length(vec2(post,kerb-.15))-.24);
		float contact=1.-smoothstep(.0,.49+width,shade_dist);
		float bed=length(vec2(x-sign(z)*15.5,abs(z)-13.86))-3.11;
		float chair=min(abs(seat-2.193),abs(seat-.612));
		float feet=length(vec2(chair,kerb+1.537))-.103;
		float foot_ao=1.-smoothstep(-.03,.225+width,feet);
		contact=max(contact,1.-smoothstep(-.21,.83+width,bed));
		runoff=(1.-smoothstep(.14,1.71+variation,abs(kerb)))*fade;
		// The tree islands leave a narrow damp ring in the porous stone.
		float mulch=(1.-smoothstep(.12,.64+variation,abs(bed-.18)))*fade;
		ALBEDO*=1.-vec3(.418,.484,.526)*mulch;
		ROUGHNESS-=.125*mulch;
		// Leaf fragments catch under the benches and wash into cracks.
		// Concentrate granular dirt beside (not on) the drainage strip.
		float grain=debris.stone;
		float eddy=smoothstep(.21,.69,wear*1.58+.22*grain+.19*variation);
		float trap=max(max(contact,mulch),max(runoff,.62*dust));
		float fines=trap*(.38+.62*eddy)*patina;
		float leaf=clamp(.09+1.34*fines+.64*mulch,0.,1.)*debris.leaf*patina;
		float trapped=max(leaf,.64*fines);
		ALBEDO*=1.-vec3(.35,.43,.53)*fines*(.91-.91*grain);
		ALBEDO=mix(ALBEDO,debris.colour,leaf);
		ROUGHNESS=mix(ROUGHNESS,debris.roughness,trapped*.8);
		mineral_xy=mix(mineral_xy,debris.normal_xy,trapped);
		relief+=.0012*leaf-.0009*fines;
		// A chipped corner leaves an irregular fracture across a single slab.
		// Follow the sawn edge inwards. The other end dies in the bed joint.
		vec2 side=fract(p/slab);
		vec2 corner=mix(side,1.-side,step(vec2(.5),grain_offset))*slab;
		float crack=corner.y+corner.x*(.38+.91*grain_offset.x)-.22-.65*grain_offset.y;
		crack+=.17*variation+.011*grain+.079*(traffic-.5);
		float fissure=(1.-smoothstep(.002,.009+.67*width,abs(crack)))*
			.012/(.012+width)*step(.58,fract(grain_offset.y*4.94))*patina;
		ALBEDO*=1.-.81*fissure;
		relief-=.0036*fissure;
		ROUGHNESS+=.13*fissure;
		// On the central facet the arcade piers and the two raised
		// planters project into the square from the frontage at z=1208.
		if(abs(p.x)<41. && abs(pos.z-1205.)<5.){
			float lateral=abs(x);
			float arcade=smoothstep(7.7,9.8,lateral)*(1.-smoothstep(37.9,40.6,lateral));
			float shelter=arcade*smoothstep(1201.3,1204.6,pos.z);
			float pier=12.+8.6*clamp(round((lateral-12.)/8.6),0.,3.);
			vec2 col=abs(vec2(lateral-pier,pos.z-1205.18))-vec2(.49,.54);
			vec2 box=abs(vec2(abs(lateral-24.91)-8.6,pos.z-1204.38))-vec2(2.964,.523);
			float foot=min(length(max(col,vec2(0.))),length(max(box,vec2(0.))));
			contact=max(contact,1.-smoothstep(.013,.641+width,foot));
			float drip=abs(pos.z-1203.35);
			float channel=(1.-smoothstep(.084,.10+pixel.y,drip))*arcade*fade;
			float bar=abs(fract(x*12.5)-.5);
			float grille=mix(.39,1.-smoothstep(.106,.204+pixel.x*6.,bar),1.-smoothstep(.016,.072,pixel.x));
			float rim=smoothstep(.064,.08+pixel.y,drip);
			float ribs=max(grille,rim);
			ALBEDO*=1.-.243*shelter;
			ALBEDO=mix(ALBEDO,mix(vec3(.007,.009,.012),vec3(.235,.169,.09),ribs),channel);
			METALLIC=mix(METALLIC,.77*ribs,channel);
			ROUGHNESS=mix(ROUGHNESS,.61-.25*ribs,channel);
			relief-=.009*channel*(1.-ribs);
		}
		float ao=(1.-contact*.67*fade)*(1.-.69*foot_ao*fade);
		AO=ao;
		AO_LIGHT_AFFECT=.44;
		ALBEDO*=ao*(1.-runoff*.38);
		EMISSION*=ao;
	}
	NORMAL=bump_dd(VERTEX,NORMAL,relief,1.);
	NORMAL=relief_normal(VERTEX,NORMAL,p*.31,mineral_xy,response*.598);
	ROUGHNESS=filtered_roughness(clamp(ROUGHNESS-runoff*.084,.19,.95),NORMAL);
}
