// The terrain uses metres in a local chart with world-locked phase.
// UV2.x is the same forest field used by tree placement. UV2.y is the
// projected canopy density. Masks never follow the camera or the wind.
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

struct GroundSample {
	vec3 colour;
	vec3 slope;
	float rough;
	float ao;
};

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
		vec2 cover, float rail, float range_m, float patchiness, float stain, float bed) {
	float detail_weight = 1.-smoothstep(14.,57.,range_m);
	float distant = smoothstep(52.,230.,range_m);
	float height = pos_m.y;
	vec2 p = pos_m.xz;
	float canopy = clamp(cover.y,0.,1.);
	float ridge = vnoise2(vec2(dot(p,vec2(.013,-.018)),height*.067+patchiness*1.4));
	float belt = vnoise2(p*.013);
	float shoulder = 1.-smoothstep(4.35,7.35,rail+1.43*(patchiness-.5)+1.16*(stain-.5));
	float shore = 1.-smoothstep(.18,3.4,height+stain-.52);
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
			s.rough = mix(s.rough,.82-.48*shore,gravel);
		}
	}
	// As individual blades recede, retain the colour and clump scale of
	// the meadow. Damp gullies and the needle bed stay visible between.
	float distant_grass = smoothstep(23.,71.,range_m)*(1.-smoothstep(264.,394.,height))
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
	// Damp wrack after the wash recedes. The run-up is evaluated on
	// actual exposed terrain, so it follows every bank and rock ledge.
	// Use the estuary's world-space phase even after a floating-origin shift.
	if(height<.58 && detail_weight>.001 && rail>9.){
		float salt = smoothstep(22900.,23900.,p.y);
		float swell = sin(dot(p,vec2(.53,1.62))+TIME*1.23);
		float wrack = vnoise2(p*vec2(1.74,2.38)+stain*1.76);
		float flecks = vnoise2(p*vec2(9.17,13.24)+vec2(.3*swell-.49*TIME,.04*TIME));
		float wash_level = (.083+.044*swell+.067*wash+.028*flecks)*mix(.33,1.,salt);
		float lip = height+.046*(relief.y-.45)-wash_level;
		float film = detail_weight*(1.-smoothstep(-.035,.057,lip));
		float weed = smoothstep(.45,.76,wrack+.23*relief.x)*(1.-smoothstep(.05,.24,abs(height-.22-.12*stain)));
		s.colour *= mix(vec3(1.),vec3(.47,.66,.36),weed*detail_weight);
		s.colour = mix(s.colour,vec3(.019,.048,.051),film*.66);
		s.slope *= 1.-.68*film;
		float lace = 1.-smoothstep(.008,.069,abs(lip+.016));
		float foam = lace*smoothstep(.41,.73,flecks+.21*wrack)*salt*detail_weight;
		s.colour = mix(s.colour,vec3(.43,.5,.49),foam*.67);
		s.rough = mix(s.rough,.148+.21*foam,film);
	}
	float snow = smoothstep(448.,584.,height+48.*patchiness+33.*stain)*smoothstep(.63,.994,up.y);
	s.colour = mix(s.colour,vec3(.57,.612,.658)*(.8+.29*stain),snow);
	s.slope *= (1.-.71*snow);
	s.rough = mix(s.rough,.9,snow);
	return s;
}
