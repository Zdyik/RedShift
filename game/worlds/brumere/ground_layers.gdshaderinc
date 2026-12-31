// The terrain uses metres in a local chart with world-locked phase.
// UV2.x is the same forest field used by tree placement. UV2.y is the
// projected canopy density. Masks never follow the camera or the wind.
#include "bank_contact.gdshaderinc"
uniform sampler2D duff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D duff_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D duff_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D duff_h : repeat_enable, filter_linear_mipmap;
uniform sampler2D moss : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D moss_h : repeat_enable, filter_linear_mipmap;
uniform sampler2D bank : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bank_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bank_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D bank_h : repeat_enable, filter_linear_mipmap;
uniform sampler2D meadow : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sward : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sward_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D outcrop : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D outcrop_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D outcrop_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D seam : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D seam_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D seam_h : repeat_enable, filter_linear_mipmap;
uniform sampler2D lichen : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lichen_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D aggregate_h : repeat_enable, filter_linear_mipmap;
uniform sampler2D shingle : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shingle_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shingle_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D shingle_h : repeat_enable, filter_linear_mipmap;

struct GroundSample {
	vec3 colour;
	vec3 slope;
	float rough;
	float ao;
};

// Find the first intersection with the scanned bed, not just a single
// offset. A secant inside the last interval prevents discrete height bands.
vec2 bed_parallax(vec2 uv,vec2 ray,vec2 du,vec2 dv){
	float high=1.;
	float a=1.-textureGrad(shingle_h,uv+.64*ray,du,dv).r;
	for(int i=1;i<=7;i++){
		float low=1.-float(i)*(1./7.);
		float b=low-textureGrad(shingle_h,uv+(low-.36)*ray,du,dv).r;
		if(b<=0.) return uv+(mix(high,low,clamp(a/max(.0001,a-b),0.,1.))-.36)*ray;
		high=low;
		a=b;
	}
	return uv;
}

GroundSample sediment(vec3 pos,vec2 chart,vec2 dx,vec2 dy,vec3 view,vec3 normal,float range_m,float sample_m) {
	GroundSample s;
	s.colour=vec3(.093,.092,.08);
	s.slope=vec3(0.);
	s.rough=.82;
	s.ao=.92;
	float visible=(1.-smoothstep(5.4,8.4,-pos.y))*(1.-smoothstep(16.,30.,sample_m));
	if(visible<=0.) return s;
	// Both coordinates are periodic over the 1380 m terrain chart. Rotate
	// with a 3-4-5 triangle and vary the deposit independently of the scan.
	mat2 basis=mat2(vec2(.8,.6),vec2(-.6,.8));
	vec2 du=basis*dx/1.38,dv=basis*dy/1.38;
	vec2 uv=basis*chart/1.38;
	vec2 wash=vec2(textureLod(bank_h,chart/2.3,6.).r,textureLod(bank_h,chart/4.6,7.).r);
	uv+=.096*(wash-.5);
	float close=1.-smoothstep(1.7,4.6,range_m);
	if(close>.0 && parallax){
		vec2 ray=basis*view.xz*(.031*close/max(.32,dot(view,normal)));
		uv=bed_parallax(uv,ray,du,dv);
	}
	vec3 stone=textureGrad(shingle,uv,du,dv).rgb;
	vec2 cavity=textureGrad(shingle_arm,uv,du,dv).rg;
	vec2 grain=textureGrad(shingle_n,uv,du,dv).rg*2.-1.;
	float relief=textureGrad(shingle_h,uv,du,dv).r;
	// Fine material banks up in the sheltered gaps. The crests of the
	// rounded stones stay exposed even where most of the bed is buried.
	float deposit=vnoise2(pos.xz*vec2(1.37,.94)+.61*wash);
	float silt=smoothstep(.38,.75,.70*deposit+.51*wash.y+.27*wash.x-.83*relief);
	float grit=textureGrad(aggregate_h,chart/.46,dx/.46,dy/.46).r;
	vec3 sand=mix(vec3(.09,.075,.058),vec3(.237,.213,.172),wash.x)*(.47+1.28*grit);
	float pores=mix(.43+.57*cavity.x,1.,silt);
	vec3 base=mix(stone*(.86+.37*wash.y),sand,silt*.88);
	s.colour=mix(s.colour,base*pores,visible);
	s.slope.xz=(grain*vec2(.91,-.91))*basis*visible*(1.-.77*silt);
	s.rough=mix(s.rough,.48+.33*cavity.y,visible);
	s.ao=mix(.92,pores,visible);
	return s;
}

// A soft maximum leaves a narrow irregular overlap between beds. Heights
// from the photos let roots and sticks survive the transition into mud.
vec4 ground_weights(vec4 climate, vec3 relief) {
	vec4 score = climate + vec4(0.,relief);
	float highest = max(max(score.x,score.y),max(score.z,score.w));
	vec4 weight = max(score - (highest-.225),vec4(0.));
	weight *= weight;
	return weight / dot(weight,vec4(1.));
}

// Sandstone on all three axes, with its tangent-space slopes transported
// to the same world basis before blending. Use a larger secondary scale
// for rock beds in long views, so the whole cliff never reads as tiles.
GroundSample crag(vec3 point, vec3 dx, vec3 dy, vec3 up, float detail_weight,
		float strata, float distant) {
	vec3 w = tri_w(up,4.);
	vec3 p = point/2.4;
	vec3 sx = dx/2.4;
	vec3 sy = dy/2.4;
	vec2 x = vec2(p.z,-p.y);
	vec2 z = vec2(p.x,-p.y);
	vec2 xx = vec2(sx.z,-sx.y);
	vec2 xy = vec2(sy.z,-sy.y);
	vec2 zx = vec2(sx.x,-sx.y);
	vec2 zy = vec2(sy.x,-sy.y);
	vec3 stone = textureGrad(outcrop,x,xx,xy).rgb*w.x
		+textureGrad(outcrop,p.xz,sx.xz,sy.xz).rgb*w.y
		+textureGrad(outcrop,z,zx,zy).rgb*w.z;
	float damp = smoothstep(.47,.78,strata+.17*up.y);
	// Large, irregular veins run nearly horizontally through the cut.
	vec2 vein_axis = vec2(65.,43.)/1380.;
	vec2 vein = vec2(dot(point.xz,vein_axis),-point.y*.093+strata*.21);
	vec3 bed = textureGrad(lichen,vein,
		vec2(dot(dx.xz,vein_axis),-dx.y*.093),
		vec2(dot(dy.xz,vein_axis),-dy.y*.093)).rgb;
	vec3 shale = mix(stone,vec3(dot(stone,vec3(.26,.64,.1))),.68)*vec3(1.26,1.39,1.51);
	GroundSample s;
	s.colour = mix(shale,bed*vec3(.74,.74,.83),.14+.38*damp+.23*distant);
	float seams = vnoise2(vein*vec2(1.,3.1)+strata*.62);
	float wash = vnoise2(point.xz*(51./1380.)+point.y*.002);
	float flutes = vnoise2(point.xz*(119./1380.)+wash*1.23+point.y*.014);
	float cleavage = smoothstep(.21,.74,flutes+.29*seams-.16*up.y);
	float fracture = smoothstep(.23,.69,flutes*.46+wash*.51+up.y*.22);
	s.colour *= (.46+.52*strata)*(.39+.24*seams+.38*fracture+.62*cleavage);
	s.ao = .82+.16*smoothstep(.018,.128,stone.r);
	s.rough = .83;
	// Shift the effective normal across seams that are still resolved
	// when the centimetre-scale normal maps have fallen below a pixel.
	vec3 fissure = vec3(flutes-.5,.36*(seams-.5),wash-.5);
	s.slope = fissure*(.21+.66*distant);
	// The inclined joint follows whole periods on both sides of the chart
	// wrap. Use the two wall projections to avoid stretching on a scarp.
	float wall=(1.-smoothstep(.52,.92,up.y))*(1.-smoothstep(.31,1.,distant));
	if(wall>.001) {
		vec3 shift=vec3(point.x,-point.y,point.z)/9.2;
		shift.y+=dot(point.xz,vec2(.01739130435,-.0231884058));
		vec2 tx=vec2(dx.x,-dx.y)/9.2;
		vec2 ty=vec2(dy.x,-dy.y)/9.2;
		tx.y+=dot(dx.xz,vec2(.01739130435,-.0231884058));
		ty.y+=dot(dy.xz,vec2(.01739130435,-.0231884058));
		vec2 ux=vec2(dx.z/9.2,tx.y);
		vec2 uy=vec2(dy.z/9.2,ty.y);
		float side=w.x/max(.0001,w.x+w.z);
		vec3 bed_colour=mix(textureGrad(seam,shift.xy,tx,ty).rgb,textureGrad(seam,shift.zy,ux,uy).rgb,side);
		float relief=mix(textureGrad(seam_h,shift.xy,tx,ty).r,textureGrad(seam_h,shift.zy,ux,uy).r,side);
		vec2 s1=textureGrad(seam_n,shift.xy,tx,ty).rg*2.-1.;
		vec2 s2=textureGrad(seam_n,shift.zy,ux,uy).rg*2.-1.;
		float split=1.-smoothstep(.24,.48,relief);
		s.colour=mix(s.colour,s.colour*(.46+bed_colour*1.71)+bed_colour*.15,wall*.89);
		s.colour*=1.-.48*wall*split;
		s.ao*=1.-.37*wall*split;
		s.slope+=mix(vec3(s1.x,s1.y,0.),vec3(0.,s2.y,s2.x),side)*wall;
	}
	if(detail_weight>.001){
		vec2 nx = textureGrad(outcrop_n,x,xx,xy).xy*2.-1.;
		vec2 ny = textureGrad(outcrop_n,p.xz,sx.xz,sy.xz).xy*2.-1.;
		vec2 nz = textureGrad(outcrop_n,z,zx,zy).xy*2.-1.;
		s.slope += (vec3(0.,nx.y,nx.x)*w.x + vec3(ny.x,0.,-ny.y)*w.y
			+vec3(nz.x,nz.y,0.)*w.z)*detail_weight;
		float rough = textureGrad(outcrop_r,x,xx,xy).r*w.x+
			textureGrad(outcrop_r,p.xz,sx.xz,sy.xz).r*w.y+
			textureGrad(outcrop_r,z,zx,zy).r*w.z;
		s.rough = mix(s.rough,clamp(.31+.63*rough-.18*damp,.34,.91),detail_weight);
	}
	return s;
}

GroundSample countryside(vec3 pos_m, vec3 chart, vec3 dx, vec3 dy, vec3 up, vec3 eye,
		vec2 cover, float rail, float range_m, float sample_m, float patchiness, float stain, float bed) {
	float detail_weight = 1.-smoothstep(14.,57.,sample_m);
	float distant = smoothstep(52.,230.,sample_m);
	float height = pos_m.y;
	vec2 p = pos_m.xz;
	float canopy = clamp(cover.y,0.,1.);
	float ridge = vnoise2(vec2(dot(p,vec2(.013,-.018)),height*.067+patchiness*1.4));
	float belt = vnoise2(p*.013);
	float shoulder = 1.-smoothstep(4.35,7.35,rail+1.43*(patchiness-.5)+1.16*(stain-.5));
	float shore = 1.-smoothstep(.18,3.4,height+stain-.52);
	float bank_mask = max(1.-smoothstep(.955,.998,up.y),1.-smoothstep(.075,.39,height));
	float pine = smoothstep(.006,.31,cover.x)+.38*smoothstep(80.,125.,height);
	float wood = clamp(.15+.68*cover.x+canopy*.79,0.,1.);
	float steep = 1.-smoothstep(.62,.922,up.y+(patchiness-.5)*.18+(stain-.5)*.084);
	steep = max(steep,.91*smoothstep(335.,460.,height+32.*stain));
	float rain = .6*patchiness+.23*stain+.17*belt+.06*wood-.22*(1.-up.y);
	float damp = max(shore,smoothstep(.42,.81,rain));
	float seep = vnoise2(p*.277+vec2(13.,4.));
	float wash = .47*stain+.53*seep;
	float upland = smoothstep(155.,390.,height);

	// Turf, pine duff, moss/litter, black earth. Broad habitat masks are
	// subdivided by runoff and short-scale disturbances, never a grid.
	vec4 climate = vec4(
		.50-.34*wood+.33*(.5-belt)-.12*upland,
		.33+.235*min(pine,1.)+.25*wood+.18*(.5-patchiness),
		.41+.16*wood+.17*damp+.50*(.5-wash)-.12*upland,
		.31+.38*damp+.59*(wash-.5)+.59*shore+.37*shoulder);
	vec2 uv = chart.xz;
	vec2 moss_uv = uv/3.;
	vec2 mud_uv = uv/2.3;
	vec2 needle_uv = uv*.5;
	vec2 turf_uv = uv/3.75;
	// A different unresolved offset in the long views breaks up repeated
	// boundaries. Keep colour, occlusion, normal and height in registration.
	vec2 drift = vec2(patchiness-.5,belt-.5)*.41;
	// Keep the two-metre needle layer in phase with roots. A warp at
	// individual contact edges would stretch strands into visible rings.
	mud_uv -= drift.yx;
	moss_uv += drift.yx;
	turf_uv -= drift;
	vec2 du = dx.xz;
	vec2 dv = dy.xz;
	vec3 relief = vec3(0.);
	vec3 level = vec3(.27,.42,.58);
	if(detail_weight>.001 && steep<.999){
		level = vec3(textureGrad(duff_h,needle_uv,du*.5,dv*.5).r,
			textureGrad(moss_h,moss_uv,du/3.,dv/3.).r,
			textureGrad(bank_h,mud_uv,du/2.3,dv/2.3).r);
		relief = (level-vec3(.27,.42,.58))*detail_weight;
		if(parallax && range_m<9.){
			// Shallow ray offset in metres. The mean of each scan sits
			// on the triangle and no displacement is applied at grazing.
			float facing = dot(eye,up);
			vec2 offset = eye.xz*smoothstep(.06,.35,facing)*(1.-smoothstep(3.,9.,range_m))/max(.32,facing);
			needle_uv += offset*relief.x*.012;
			moss_uv += offset*relief.y*.018;
			mud_uv += offset*relief.z*.019;
		}
	}
	// Crushed needles, pockets of cool moss and wet earth at the foot of
	// each solid. Scan heights interrupt the outline of the footprint.
	float press = smoothstep(.03,.94,bed*(.91+.71*relief.z+.36*wash));
	damp = mix(damp,.86,.52*press);
	climate += press*vec4(-.31,.11,.15+.16*seep,.21+.14*wash);
	vec4 w = ground_weights(climate,relief*vec3(.69,.62,.67));
	GroundSample s;
	s.colour=vec3(0.);
	s.slope=vec3(0.);
	s.rough=.86;
	s.ao=1.;
	if(steep<.999){
		if(w.x>.0001){
			vec3 grass = textureGrad(meadow,turf_uv,du/3.75,dv/3.75).rgb;
			s.colour += w.x*(grass*vec3(.61,1.23,.82)+vec3(.009,.016,.017));
			if(detail_weight>.001){
				s.slope.xz += w.x*(textureGrad(sward,turf_uv,du/3.75,dv/3.75).rg*2.-1.);
				s.rough += w.x*(textureGrad(sward_r,turf_uv,du/3.75,dv/3.75).r-.86);
			}
		}
		vec3 needles = vec3(0.);
		if(w.y>.0001 || press>.001) needles = textureGrad(duff,needle_uv,du*.5,dv*.5).rgb;
		if(w.y>.0001){
			s.colour += w.y*needles*vec3(.34,.38,.38);
			if(detail_weight>.001){
				vec2 arm = textureGrad(duff_arm,needle_uv,du*.5,dv*.5).rg;
				// The scan's mean RG rests above 0.5. Centre before
				// unpacking to remove the directional bias on flat ground.
				s.slope.xz += w.y*(textureGrad(duff_n,needle_uv,du*.5,dv*.5).rg-vec2(.55))*1.39;
				s.rough += w.y*(arm.g-.86);
				s.ao -= w.y*(1.-arm.r)*.51;
			}
		}
		if(w.z>.0001){
			s.colour += w.z*textureGrad(moss,moss_uv,du/3.,dv/3.).rgb*vec3(.41,.66,.61);
			if(detail_weight>.001){
				vec2 arm = textureGrad(moss_arm,moss_uv,du/3.,dv/3.).rg;
				s.slope.xz += w.z*(textureGrad(moss_n,moss_uv,du/3.,dv/3.).rg*2.-1.)*.87;
				s.rough += w.z*(arm.g-.86);
				s.ao -= w.z*(1.-arm.r)*.62;
			}
		}
		if(w.w>.0001){
			vec3 soil = textureGrad(bank,mud_uv,du/2.3,dv/2.3).rgb;
			s.colour += w.w*(soil*vec3(1.29,1.66,1.94)+vec3(.008,.011,.014));
			if(detail_weight>.001){
				vec2 arm = textureGrad(bank_arm,mud_uv,du/2.3,dv/2.3).rg;
				s.slope.xz += w.w*(textureGrad(bank_n,mud_uv,du/2.3,dv/2.3).rg*2.-1.);
				s.rough += w.w*(arm.g-.86);
				s.ao -= w.w*(1.-arm.r)*.76;
			}
		}
		// Rain darkens mud first. Water collects only in the low portions
		// of scanned, nearly horizontal ground, exposing raised roots.
		float water = smoothstep(.49,.69,damp*.69+.28*wash-level.z*.52)*w.w*
			smoothstep(.931,.999,up.y)*detail_weight;
		s.slope.xz *= vec2(1.,-1.)*detail_weight*(1.-.93*water);
		s.ao = mix(1.,s.ao,detail_weight)*(1.-.11*canopy);
		s.colour *= (1.-.16*damp-.13*water)*(1.-.12*canopy);
		s.colour *= (.56+.39*belt+.12*stain)*mix(vec3(.87,.96,1.),vec3(1.1,.98,.82),ridge);
		if(press>.001){
			s.colour = mix(s.colour,needles*vec3(.31,.35,.32),.46*press);
			s.ao *= 1.-.096*press;
		}
		s.rough = mix(mix(.86,clamp(s.rough,.56,.95)-damp*(.115+.23*w.w),detail_weight),.146,water);
		// Stony railway verges and wet gravel shelves. The town and the
		// separate ballast mesh retain their own materials and UVs.
		float gravel = max(shore*.83,shoulder)*smoothstep(.13,.66,1.-.39*stain-.52*relief.y);
		if(gravel>.001){
			vec3 ledge = textureGrad(lichen,uv*.8,du*.8,dv*.8).rgb;
			ledge = mix(ledge,vec3(dot(ledge,vec3(.26,.57,.17))),.81)*vec3(.71,.66,.62);
			s.colour = mix(s.colour,ledge*(1.-.31*damp),gravel);
			if(detail_weight>.001){
				vec2 grain = textureGrad(lichen_n,uv*.8,du*.8,dv*.8).rg*2.-1.;
				s.slope.xz=mix(s.slope.xz,grain*vec2(1.,-1.)*detail_weight,gravel);
			}
			s.rough = mix(s.rough,.82-(.48-.28*bank_mask)*shore,gravel);
		}
	}
	// As individual blades recede, retain the colour and clump scale of
	// the meadow. Damp gullies and the needle bed stay visible between.
	float distant_grass = smoothstep(23.,71.,sample_m)*(1.-smoothstep(264.,394.,height))
		*(1.-shoulder)*(1.-shore)*smoothstep(.74,.97,up.y)*(1.-canopy*.65);
	float pasture = smoothstep(.17,.67,.46*seep+.28*patchiness+.26*belt);
	vec3 herbs = mix(vec3(.045,.062,.032),vec3(.108,.118,.058),pasture);
	s.colour = mix(s.colour,herbs,distant_grass*(.35+.36*pasture));
	if(steep>.001){
		GroundSample cliff = crag(chart,dx,dy,up,detail_weight,ridge,distant);
		s.colour = mix(s.colour,cliff.colour,steep);
		s.slope = mix(s.slope,cliff.slope,steep);
		s.ao = mix(s.ao,cliff.ao,steep);
		s.rough = mix(s.rough,cliff.rough,steep);
	}
	// On the bed, interleave stone, sand and mud by scan height. Match the
	// chart period so the grain doesn't slide across floating-origin shifts.
	if(height<2.65 && height>-7. && rail>9. && detail_weight>.001){
		float shelf = (1.-smoothstep(.29,2.65,height))*smoothstep(-7.,-2.7,height);
		// Pockets of shingle and thinner bands of silt high on the beach.
		// Vary the width of each deposit with the local runoff field.
		float band = vnoise2(vec2(height*3.8+seep*2.8+stain*1.36,dot(p,vec2(.33,.55))));
		float deposit = smoothstep(.21,.79,.36*stain+.77*band+.29*(ridge-.5));
		vec2 st = uv*(5./9.2)+drift.yx*.32;
		vec2 sx = du*(5./9.2), sy = dv*(5./9.2);
		float pebble = textureGrad(aggregate_h,st,sx,sy).r;
		float slope = max(.29,dot(eye,up));
		st += eye.xz*((pebble-.48)*.016/slope)*(1.-smoothstep(3.,8.,range_m));
		vec3 mineral = textureGrad(aggregate,st,sx,sy).rgb;
		vec2 cavity = textureGrad(aggregate_arm,st,sx,sy).rg;
		vec2 grain = textureGrad(aggregate_n,st,sx,sy).rg*2.-1.;
		float laid = smoothstep(.14,.72,.89*pebble+.54*(stain-.42)+.38*(seep-.5));
		float spread = shelf*detail_weight*bank_mask*mix(.19,.94,laid)*(.44+.56*deposit);
		vec3 sand = mix(vec3(.56,.63,.56),vec3(1.48,1.18,.89),deposit);
		s.colour = mix(s.colour,min(mineral,vec3(.55))*sand*(.57+.72*cavity.x),spread);
		s.ao *= 1.-spread*(1.-cavity.x)*.79;
		s.slope.xz = mix(s.slope.xz,grain*vec2(.91,-.91),spread);
		// Shallow sand waves left by the tide. The ridges are stationary
		// while refracted light travels over them. Interrupt them where
		// the material changes to exposed gravel or compact black silt.
		if(height<-.27 && pos_m.z>22900.){
			float sandbar=smoothstep(.27,.82,-height)*shelf*detail_weight
				*smoothstep(22900.,23900.,pos_m.z)*(1.-.68*spread);
			vec2 dir=normalize(tide);
			vec2 across=vec2(dir.y,-dir.x);
			vec2 q=p-jetty;
			float cross_m=dot(q,across);
			float phase=dot(q,dir)*21.6+4.*sin(cross_m*1.21+.38*seep)+3.7*band;
			float ripple=sin(phase)+.23*sin(phase*2.-.86);
			float tint=clamp(.49+.34*ripple+.37*(deposit-.5)+.29*(pebble-.5),.0,1.);
			s.colour+=sandbar*mix(vec3(.007,.008,.006),vec3(.088,.069,.043),tint)*(.47+.53*cavity.x);
			s.slope.xz-=dir*sandbar*.094*(cos(phase)+.46*cos(phase*2.-.86));
		}
		// Keep rain pools on level ground. Matte mineral on the incline
		// avoids reflecting the sun as a white patch high up the bank.
		s.rough = mix(s.rough,max(s.rough,.52+.23*cavity.y),shelf*bank_mask);
	}
	// Damp wrack after the wash recedes. The run-up is evaluated on
	// actual exposed terrain, so it follows every bank and rock ledge.
	// Use the estuary's world-space phase even after a floating-origin shift.
	if(height<.58 && detail_weight>.001 && rail>9.){
		float wrack = vnoise2(p*vec2(1.74,2.38)+stain*1.76);
		float pore = clamp(.84-.65*relief.y+.41*(wash-.5),.0,1.);
		vec2 contact = bank_contact(pos_m,length(eye.xz)*range_m,pore)*detail_weight;
		float weed = smoothstep(.45,.76,wrack+.23*relief.x)*(1.-smoothstep(.05,.24,abs(height-.22-.12*stain)));
		s.colour *= mix(vec3(1.),vec3(.47,.66,.36),weed*detail_weight);
		// Keep the scanned grain and existing rain pools. A nearly smooth
		// extra layer here used to reflect a solid stripe of sky on land.
		s.colour *= 1.-contact.y*(.19+.21*pore)-.12*contact.x;
		s.slope *= 1.-.36*contact.x;
		s.rough = mix(s.rough,min(s.rough,.43+.095*pore),.54*contact.y);
		s.rough = mix(s.rough,.36+.094*pore,contact.x);
	}
	float snow = smoothstep(448.,584.,height+48.*patchiness+33.*stain)*smoothstep(.63,.994,up.y);
	s.colour = mix(s.colour,vec3(.57,.612,.658)*(.8+.29*stain),snow);
	s.slope *= (1.-.71*snow);
	s.rough = mix(s.rough,.9,snow);
	return s;
}
