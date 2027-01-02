shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/rock_weather.gdshaderinc"

uniform sampler2D elevation : repeat_enable, filter_linear_mipmap;
uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cleavage : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;

uniform bool mountain = false;
varying vec3 face_at;
varying vec3 guide;
varying vec3 bed_at;
varying vec3 matrix_at;
varying float incision;
varying float fold;

void vertex(){
	// Metres in the landmark frame, identical in the main and shadow passes.
	// A hanging wall and its foot share the same projection at the seam.
	guide = NORMAL;
	vec3 w = tri_w(guide,5.);
	vec3 v = VERTEX;
	fold = vnoise3(v*vec3(.048,.031,.045));
	float slip = vnoise3(v*vec3(.092,.063,.083)+vec3(2.4,13.,5.));
	float dip = .08*v.x-.112*v.z;
	float roll = vnoise3(v*vec3(.029,.043,.037)+vec3(8.,12.,-5.));
	float h = -v.y-dip+roll*5.4;
	bed_at = vec3(v.x+fold*4.7,h-fold*4.8-slip*1.55,v.z+slip*3.1)*vec3(.074,.088,.081);
	matrix_at = vec3(v.x-fold*1.6,-v.y+.76*dip+slip*2.1,v.z+fold*1.8)*.157;
	float bed = textureLod(strata,bed_at.zy,4.).r*w.x
		+ textureLod(strata,bed_at.xz,4.).r*w.y
		+ textureLod(strata,bed_at.xy,4.).r*w.z;
	float coarse = textureLod(elevation,matrix_at.zy,4.).r*w.x
		+ textureLod(elevation,matrix_at.xz,4.).r*w.y
		+ textureLod(elevation,matrix_at.xy,4.).r*w.z;
	float cut = 1.-smoothstep(.38,.62,bed);
	incision = UV.x*clamp(1.17*(bed-.67)+.66*(coarse-.5)-.23*cut,-.62,.52);
	VERTEX += guide*incision;
	face_at = VERTEX;
}

void fragment(){
	float dist = length(VERTEX);
	vec3 n = normalize(guide);
	vec3 w = tri_w(n,5.);
	vec3 p = face_at;
	// The metre-scale marble scan repeats every twelve metres. On the
	// exposed bases of the sect peaks sample a second, oblique family of
	// faults instead. Fragment-space coordinates avoid stretching an
	// interpolated vertex noise value across a long distant triangle.
	float relief_weight=mountain?smoothstep(37.,132.,-p.y)*smoothstep(93.,336.,dist):0.;
	vec3 beds=bed_at;
	vec3 matrix=matrix_at;
	float ridge=.5;
	if(relief_weight>.0){
		vec3 dip=vec3(p.x,-p.y-.29*p.x+.17*p.z,p.z);
		float pressure=vnoise3(dip*.037+vec3(7.,24.,13.));
		ridge=vnoise3(dip*vec3(.055,.131,.044)+.37*pressure);
		vec3 warp=dip+vec3(8.*pressure+3.*ridge,13.*pressure-2.*ridge,5.*ridge-9.*pressure);
		beds=mix(beds,warp*vec3(.034,.026,.041),relief_weight);
		matrix=mix(matrix,(warp.zyx+vec3(1.,1.3,-.94)*ridge)*vec3(.057,.093,.062),relief_weight);
	}
	// Use measured occlusion to keep the inside of a fracture separate
	// from the lit edge. Avoid tinting fresh patches with the dark patina.
	vec3 raw = stone_color(marble,beds,w);
	vec2 arm = texture(weather,beds.zy).rg*w.x + texture(weather,beds.xz).rg*w.y
			+ texture(weather,beds.xy).rg*w.z;
	float h = texture(strata,beds.zy).r*w.x + texture(strata,beds.xz).r*w.y
			+ texture(strata,beds.xy).r*w.z;
	vec3 grit = stone_grain(cleavage,beds,w);
	vec3 rock = stone_color(cliff,matrix,w);
	float marble_l = dot(raw,vec3(.28,.57,.15));
	float rock_l = dot(rock,vec3(.28,.57,.15));
	// Decouple the foot-scale joints, patches of oxidised stone, and
	// fine grains. Reject close samples when smaller than a pixel in flight.
	float near_weight = 1.-smoothstep(38.,97.,dist);
	vec3 grain = vec3(.15,.15,.12);
	if (near_weight>0.) {
		vec3 fine = vec3(p.x,-p.y,p.z)*.71+vec3(.11,.04,.24)*fold;
		grain = mix(grain,stone_color(vein,fine,w),near_weight);
		grit += near_weight*(.79*stone_grain(relief,matrix_at,w)+.74*stone_grain(burr,fine,w));
	}
	float chip = smoothstep(.01,.62,-UV.y);
	float recess = 1.-smoothstep(-.38,-.03,incision);
	float edge = smoothstep(.61,.83,h+.14*(arm.r-.75));
	float flow = vnoise3(p*vec3(.49,.23,.43));
	float stain = vnoise3(p*vec3(.178,.128,.161)+vec3(17.,-6.,7.));
	// Secondary crust bridges the hairline cracks in irregular patches.
	// The colour, pore occlusion and sharpness follow the same mask.
	float uncovered = smoothstep(.33,.74,.66*stain+.46*fold+.34*rock_l-.15*flow);
	float intact = .28+.72*uncovered;
	float split = (1.-smoothstep(.37,.87,arm.r))*intact;
	float wet = smoothstep(.36,.82,.61*stain+.41*flow+.24*split+.16*recess-.19*n.y);
	float bare = smoothstep(.43,.71,.25*edge+.32*flow+.31*fold+.49*rock_l-.19*wet);
	float oxide = smoothstep(.029,.184,raw.r-raw.b)*(.07+.87*stain);
	float pore = dot(grain,vec3(.31,.53,.16));
	vec3 fresh = mix(vec3(.72,.82,.87),vec3(1.29,1.01,.68),oxide);
	vec3 core = (.019+.47*marble_l)*fresh;
	vec3 crust = (.021+.79*rock_l)*mix(vec3(.61,.72,.76),vec3(1.24,1.01,.74),fold);
	// Retain texture contrast in both the mineral core and its coating.
	vec3 stone = mix(crust,core,intact*(.41+.46*bare));
	stone *= mix(.94,.64+1.27*marble_l,intact)*(.72+2.21*rock_l)*(.76+1.79*pore);
	stone *= mix(vec3(1.),vec3(.47,.58,.64),wet)*(1.-.22*recess)*(1.-.24*split);
	stone *= 1.+.17*edge+.21*chip;
	float ledge = smoothstep(.23,.81,n.y);
	float moss = smoothstep(.57,.93,.38*stain+.22*flow+.42*ledge+.28*max(0.,UV.y)+.42*pore);
	stone = mix(stone,vec3(.051,.073,.024)*(.29+4.35*grain)*(.56+.74*arm.r),moss*.89);

	if(mountain){
		// Metre-scale grain alone averages out across a kilometre. Break
		// up the sunlit cliff with wooded gullies and broad water stains.
		float gully=vnoise3(p*vec3(.028,.009,.034)+.18*flow);
		float band=vnoise3(p*vec3(.012,.055,.013)+.21*fold);
		float soil=smoothstep(.45,.73,.46*gully+.19*band+.18*wet+.27*ledge+.13*fold);
		float groundward=1.-smoothstep(-210.,-19.,p.y);
		float heath=soil*(.34+.55*groundward)*(.46+.54*smoothstep(-.12,.27,n.y));
		stone*=.62+.38*band+.19*fold;
		stone=mix(stone,vec3(.032,.052,.023)*(.27+1.36*stain+.36*fold),heath);
		float pocket=smoothstep(.26,.72,.32*ridge+.24*stain+.21*gully+.52*ledge-.13*bare);
		vec3 growth=vec3(.039,.063,.033)*(.19+1.53*flow+.61*ridge);
		stone*=mix(1.,.41+.51*ridge+.48*band,relief_weight);
		stone=mix(stone,growth,pocket*.97*relief_weight);
		moss=max(moss,heath);
	}
	vec3 face = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(face,NORMAL)<0.) face = -face;
	vec3 axis = normalize(mix(NORMAL,face,.21+.25*bare+.47*chip));
	vec3 mineral = mat3(VIEW_MATRIX)*(grit-n*dot(n,grit));
	NORMAL = bump_dd(VERTEX,normalize(axis+mineral*(.84+.28*intact)),.21*h+.006*arm.r,.69);
	ALBEDO = stone;
	AO = clamp(mix(1.,arm.r,.71*intact)*(1.-.21*recess-.17*smoothstep(.12,.71,-n.y)),.22,1.);
	AO_LIGHT_AFFECT = .54;
	ROUGHNESS = clamp(.13+.75*arm.g+.13*moss-.19*wet,.41,.98);
	if(finish_detail && dist<55.){
		float weight=(1.-smoothstep(24.,55.,dist))*(1.-.75*moss);
		rock_grain(VERTEX,p,n,weight,wet,NORMAL,ROUGHNESS);
	}
	SPECULAR = .28;
}
