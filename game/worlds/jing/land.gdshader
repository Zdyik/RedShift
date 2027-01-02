shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec2 origin;
uniform bool photo = false;
uniform sampler2D wall : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D meadow : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mulch : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mulch_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mulch_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D thatch : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D thatch_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D thatch_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D alluvial : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D alluvial_n : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D alluvial_arm : repeat_enable,filter_linear_mipmap;
uniform sampler2D alluvial_d : repeat_enable,filter_linear_mipmap;
uniform sampler2D pebble_sites : repeat_enable,filter_nearest;
uniform sampler2D leaves_col : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leaves_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leaves_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_depth : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 axle;
uniform sampler2D woodland : hint_default_black, repeat_enable, filter_linear;
uniform bool root_contact = true;
uniform sampler2D root_lines : hint_default_black, repeat_disable, filter_linear_mipmap;
uniform vec4 root_sites[4];
uniform vec2 wood_center;
uniform sampler2D distant_shade : repeat_enable, filter_linear;
uniform vec2 solar;
#include "res://worlds/jing/cloud_field.gdshaderinc"
uniform vec4 cloud_light=vec4(.81,.52,.26,1.);
uniform sampler2D root_shade : repeat_enable, filter_linear_mipmap;
uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_rough : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 place;
varying vec3 up;

float hash21(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031, .1030, .0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}
float noise2d(vec2 p) {
	vec2 ip = floor(p);
	vec2 q = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash21(ip),hash21(ip+vec2(1,0)),q.x),
		mix(hash21(ip+vec2(0,1)),hash21(ip+1.),q.x),q.y);
}
#include "res://worlds/jing/rice_land.gdshaderinc"
#include "res://worlds/jing/soil_pressure.gdshaderinc"
#include "res://worlds/jing/psrdnoise2.gdshaderinc"
#include "res://worlds/jing/river_level.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/upland.gdshaderinc"
#include "res://worlds/jing/surface_rain.gdshaderinc"
#include "res://shaders/pavement_flow.gdshaderinc"
#include "res://shaders/rain_shelter.gdshaderinc"

uniform ivec2 print_waves = ivec2(0);

// A short, damped wave packet travels across standing water. We apply its
// slope after flattening the puddle normal so specular reflections follow
// both the outgoing heel wave and the smaller wake at toe-off.
vec2 walking_ripples(vec2 p,float px) {
	vec2 tilt = vec2(0.);
	for (int j=0;j<print_waves.y;j++) {
		int i = (print_waves.x+63-j)%64;
		vec4 stamp = print_age[i];
		vec4 pose = print_pose[i];
		float contact = print_frame.z-stamp.x;
		float lift_time = stamp.w<0. ? 2. : print_frame.z-stamp.w;
		if (min(contact,lift_time)>1.06) continue;
		vec2 d = p-pose.xy;
		if (dot(d,d)>.49) continue;
		float energy = (.19+.81*stamp.z)*min(1.,abs(stamp.y));
		// A roughly 2–5 cm deep film travels at 0.45–0.7 metres/s.
		float speed = .46+.23*stamp.z;
		for (int phase=0;phase<2;phase++) {
			float age_s = phase==0 ? contact : lift_time;
			if (age_s>1.06) continue;
			vec2 off = d+pose.zw*(phase==0 ? .039 : -.09);
			float radial = length(off);
			float lag = radial-(.064+speed*age_s);
			float envelope = (1.-smoothstep(.024,.137+.055*age_s,abs(lag+.035)))
				*(1.-smoothstep(.13,1.06,age_s))*(1.-smoothstep(.48,.60,radial));
			if (envelope<=0.) continue;
			float ridge = sin(lag*(phase==0 ? 81. : 103.));
			float k = energy*envelope*(phase==0 ? .216 : -.134);
			tilt += off*(ridge*k/max(.039,radial));
		}
	}
	return tilt*(1.-smoothstep(.006,.025,px));
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	place.xz += origin;
	up = NORMAL;
	if(UV.x>200.){
		// The granite formations have a nonuniform scale. Transform their
		// normals with the reciprocal axes before projecting vertical stone.
		mat3 frame=mat3(MODEL_MATRIX);
		vec3 axis2=vec3(dot(frame[0],frame[0]),dot(frame[1],frame[1]),dot(frame[2],frame[2]));
		up=normalize(frame*(NORMAL/max(vec3(.0001),axis2)));
	}
	axle = CUSTOM0.xy;
}

void fragment() {
	vec2 p = place.xz;
	vec3 n = normalize(up);
	float slope = max(n.y, 0.);
	float far = smoothstep(18.,160.,-VERTEX.z);
	// A metre-sized detail's visibility depends on the current lens and
	// internal image resolution. Compute derivatives before any material
	// branches. The longer axis also limits relief on a grazing surface.
	vec3 land_dx = dFdx(VERTEX), land_dy = dFdy(VERTEX);
	vec2 field_dx = dFdx(p), field_dy = dFdy(p);
	vec2 terrace_span = vec2(dFdx(UV2.y),dFdy(UV2.y));
	float clip_w = abs(PROJECTION_MATRIX[2][3]*VERTEX.z+PROJECTION_MATRIX[3][3]);
	float pixel_face = 2.*clip_w/max(.001,VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]));
	float pixel_long = max(length(land_dx),length(land_dy));
	float pixel_m = max(pixel_face,pixel_long*.1667);
	float dry_far = photo ? smoothstep(.022,.189,pixel_m) : far;
	// Analytic noise has no mipmaps. Fade each octave back to its mean
	// when a footprint straddles multiple cells, conserving base colour.
	float brush = photo ? pixel_long : 0.;
	float breakup = mix(noise2d(p*.145),.5,smoothstep(.29,.92,brush*.145))
		+ .52*mix(noise2d(p*.67),.5,smoothstep(.29,.92,brush*.67))
		+ .21*mix(noise2d(p*2.8),.5,smoothstep(.29,.92,brush*2.8));
	float fleck = texture(meadow,p*.235).g;
	float grains = texture(stone,p*.34).r;
	float swaths = noise2d(p*.018) * .7 + breakup*.21;
	float road = 1.-smoothstep(2.3,3.86,UV.x + breakup*1.8 - 1.4);
	float urban = max(0.,UV.y);
	float grove = smoothstep(.18,.74,COLOR.r + .28 * swaths - .12);
	vec3 lawn = mix(vec3(.24,.21,.076),vec3(.044,.114,.055),grove);
	lawn = mix(lawn,vec3(.27,.145,.056),COLOR.g * (.28+.45*swaths));
	lawn *= (.46+2.6*fleck) * (.78 + swaths*.45);
	vec3 dirt = vec3(.30,.218,.128) * (.53 + 2.45*grains + .46*fleck);
	dirt *= 1.-.20*(1.-smoothstep(.13,.39,abs(UV.x-1.2+swaths*.37)));
	vec3 base = mix(lawn,dirt,max(road,-UV.y * smoothstep(.34,.79,swaths)*.75));
	// Interlocking paving with a narrow bevel along each joint.
	vec2 block = p * vec2(.91,1.72);
	block.x += floor(block.y)*.5;
	vec2 border = min(fract(block),1.-fract(block));
	float gaps = min(border.x, border.y*.56);
	float band = smoothstep(.003,.016,gaps);
	float tiles = mix(.55,1.,band) * (.78 + .36*hash21(floor(block)));
	vec3 paving = vec3(.151,.149,.135) * (.56+2.65*grains) * mix(tiles, .95,far);
	base = mix(base,paving,urban);
	// Layered stone follows the two vertical faces of the mountain.
	vec2 slice = vec2(dot(p,vec2(.6,.8))*.07,place.y*.036);
	float strata = noise2d(slice*vec2(1.,3.4) + swaths*1.7);
	vec3 rock = mix(vec3(.035,.059,.068),vec3(.17,.179,.155),strata*.7+swaths*.3);
	vec2 cliff_uv = vec2(p.x + p.y*.7,place.y);
	vec2 rock_uv = cliff_uv * .145;
	rock = mix(rock,texture(cliff,rock_uv).rgb * vec3(.76,.91,.96),.57-.25*far);
	rock *= (.60+texture(cliff,cliff_uv*.017).g*2.1) * (.65 + .41*breakup);
	// Long mineral seams and the distant tree line break up the smaller rock repeat.
	float seams = noise2d(slice*.35 + vec2(.55*strata,.9*swaths));
	float shelves = noise2d(vec2(slice.x*.27,place.y*.075 + swaths*.42+seams*1.81));
	rock *= (.61+.7*seams+.19*shelves)*(1.-.14*smoothstep(.57,.9,shelves));
	float lichen = smoothstep(.48,.91,.5*seams+.52*grove+slope*.32);
	rock = mix(rock,vec3(.039,.093,.061)*(.48+swaths*.71+seams*.4),lichen*.74);
	float bare = 1.-smoothstep(.46,.88,slope + .14*(swaths-.5));
	base = mix(base,rock,bare);
	vec3 relief_pbr = vec3(0.);
	float rough_pbr = .88;
	float wet = 0.;
	float sky_access = rain_exposure(place,length(VERTEX));
	float rivulet = .0;
	float occlusion = 1.;
	// If the riverbed replaces the dry materials completely, skip the
	// cliff, road, turf and puddle layers (including their texture reads).
	vec3 bed_normal = NORMAL;
	float river_cover = (1.-smoothstep(-.42,-.08,place.y))*(1.-smoothstep(37.,64.,length(VERTEX)));
	vec3 atlas_dx=mat3(INV_VIEW_MATRIX)*land_dx;
	vec3 atlas_dy=mat3(INV_VIEW_MATRIX)*land_dy;
	// Keep the calibrated ground, banks, footpaths and terraces. Resolve
	// the skyline with wider, world-scale rock and forest charts instead.
	float wild_range=smoothstep(76.,187.,length(VERTEX))*smoothstep(3.2,11.7,UV.x);
	wild_range*=smoothstep(.43,2.68,place.y)*(1.-smoothstep(.03,.38,UV2.x))*(1.-urban);
	if (photo && river_cover<1. && wild_range<1.) {
		// Root mats and darker vegetation cling to shallow inclines. Blend two
		// rock projections by facing to keep both valley walls in metre scale.
		float face = smoothstep(.17,.83,abs(n.x)/max(.01,abs(n.x)+abs(n.z)));
		vec2 upright = vec2(place.x,-place.y)*.062;
		vec2 across = vec2(place.z,-place.y)*.062;
		vec3 block_rock = mix(texture(wall,upright).rgb,texture(wall,across).rgb,face);
		float neutral = dot(block_rock,vec3(.26,.62,.12));
		vec3 limestone = mix(block_rock,vec3(neutral),.79)*vec3(1.53,1.64,1.72);
		limestone *= .45+.66*shelves+.52*seams;
		float fissure = noise2d(vec2(slice.x*1.13,place.y*.004)+seams*.87);
		limestone *= .51+.85*fissure;
		vec3 grass = texture(meadow,p*.235).rgb;
		vec3 turf = mix(vec3(.125,.117,.057),vec3(.021,.043,.021),grove);
		turf = mix(turf,vec3(.149,.104,.050),COLOR.g*(1.-grove)*.28);
		float turf_light = noise2d(p*.047)*.31 + mix(noise2d(p*.61),.5,smoothstep(.29,.92,brush*.61))*.17 + .56;
		turf *= (.31+grass*3.42)*turf_light;
		float distance_forest = smoothstep(58.,395.,-VERTEX.z)*smoothstep(3.,27.,UV.x);
		float crown = mix(noise2d(p*.26),.5,smoothstep(.29,.92,brush*.26))
			+mix(noise2d(p*.12),.5,smoothstep(.29,.92,brush*.12))*.56;
		// Broad ground detail must survive mip averaging high above the
		// forest. Use a second, oblique chart with offsets in world metres.
		vec2 canopy_uv = mat2(vec2(.795,.607),vec2(-.607,.795))*p;
		vec3 scrub = texture(mulch,canopy_uv*.023+swaths*.029).rgb;
		float clump = smoothstep(.028,.31,scrub.g);
		float cover = smoothstep(30.,178.,-VERTEX.z)*smoothstep(4.,17.,UV.x);
		turf *= mix(1.,.73+.42*clump+.14*(breakup-.73),cover);
		float shelter = clamp(.47+.33*n.z+.59*(COLOR.b-.5)+.29*(swaths-.5),0.,1.);
		float tree_line = 1.-smoothstep(437.,556.,place.y+105.*(swaths-.5)-36.*shelter);
		float tree_mask = distance_forest*smoothstep(.22,.61,grove*.49+swaths*.48+.35*shelter)*tree_line;
		vec3 needles = mix(vec3(.069,.078,.032),vec3(.017,.045,.026),shelter);
		turf = mix(turf,needles*(.18+crown*crown*.81+.42*clump),tree_mask*.92);
		float runoff = smoothstep(.19,.97,.4*grove+.34*fissure+.25*shelves+.18*breakup);
		bare = 1.-smoothstep(.44,.88,slope+.34*(runoff-.5)+.15*(shelter-.5)-.13*(1.-tree_line));
		float seams_2 = noise2d(vec2((p.x-p.y)*.063,place.y*.019)+seams*1.72);
		float hollow = smoothstep(.51,.85,COLOR.b);
		limestone *= (.29+1.35*seams_2)*(.79+.39*COLOR.b-.44*hollow);
		limestone = mix(limestone,turf*1.09,runoff*(.13+.41*slope)*tree_line);
		// Keep the larger beds and water streaks visible when individual
		// rock grains have disappeared into the texture mip chain.
		vec2 bedding = vec2(dot(p,vec2(.81,.59)),place.y+.081*p.x-.057*p.y);
		float warp = noise2d(bedding*.029);
		float fracture = noise2d(bedding*vec2(.124,.023)+.74*warp);
		float bed = noise2d(bedding*vec2(.064,.21)+vec2(warp,fracture*.81));
		vec2 rift = vec2(place.x+.47*place.z,-place.y)+vec2(warp*4.,fracture*2.);
		rift.y += .19*rift.x + 11.*shelves+4.*swaths;
		vec3 plate = texture(wall,rift*.011).rgb;
		float split = smoothstep(.16,.49,fracture)*(.44+.74*bed);
		float dip = (bedding.y+5.4*(warp-.5)+2.1*(fracture-.5)+3.7*seams_2)/23.;
		float seam = abs(fract(dip)-.5);
		float joint = (1.-smoothstep(.015,.095,seam))*(1.-smoothstep(.08,.29,fwidth(dip)));
		float stain = smoothstep(.41,.84,fracture+.4*(fissure-.43));
		float fault = texture(cliff,bedding*.014+vec2(seams*.13,fracture*.052)).g;
		limestone *= (.47+.45*split+.64*plate.g+.77*fault)*(1.-.19*joint)*(1.-.22*stain);
		limestone += vec3(.073,.066,.052)*smoothstep(.46,.84,bed)*(.22+.78*seams_2)*(1.-stain);
		float forest_edge = smoothstep(.39,.63,slope+.17*(bed-.5))*smoothstep(.44,.77,runoff+.19*grove);
		limestone = mix(limestone,needles*(.27+bed+.44*fracture),forest_edge*.84*tree_line);
		// Weathered mineral fragments accumulate between grass and cliff.
		float chute = smoothstep(.33,.82,.49*hollow+.36*(1.-fracture)+.41*bed+.14*breakup);
		float scree = smoothstep(.38,.72,slope)*(1.-smoothstep(.81,.98,slope))*(.16+.64*chute);
		// At a distance the strata are more legible than individual stones.
		// Dark rain channels follow gullies and moss collects on their ledges.
		float runnel = smoothstep(.53,.84,fracture+.33*(seams_2-.5)+.17*(plate.g-.15));
		float ledge = smoothstep(.34,.81,slope)*smoothstep(.35,.76,shelter+.21*bed);
		float damp = clamp(.55*hollow+.34*runnel+.27*stain,0.,1.);
		limestone *= mix(vec3(1.19,1.13,1.01),vec3(.55,.63,.71),damp);
		limestone = mix(limestone,needles*(.33+.69*bed+1.15*plate.g),ledge*damp*tree_line*.78);
		turf *= mix(1.,.61+.38*bed+.51*clump,tree_mask);
		base = mix(turf,limestone,bare);
		vec3 gravel = texture(cliff,p*.21).rgb*vec3(.74,.79,.73);
		base = mix(base,mix(gravel,vec3(.125,.12,.101)*(.25+.67*crown),dry_far),scree*(1.-dry_far*.32));
		// Drainage cuts follow gravity on the two valley walls. Use world
		// axes for the cuts and blend projections by the slope's aspect.
		float wild = smoothstep(4.,17.,UV.x)*(1.-urban)*(1.-smoothstep(.08,.67,UV2.x));
		float wall_mask = wild*smoothstep(37.,167.,-VERTEX.z)*(1.-smoothstep(.73,.98,slope));
		float channel_relief = 0.;
		if (wall_mask>.001) {
			vec2 scour = p+vec2(5.4*warp+1.6*bed,6.3*seams+1.9*plate.g);
			float striation = mix(noise2d(vec2(scour.x*.069,place.y*.006)),
					noise2d(vec2(scour.y*.069,place.y*.006)),face);
			float ravine = 1.-smoothstep(.018,.204,abs(striation-.47+.11*(stain-.5)));
			ravine *= .65+.35*runoff;
			float ridge_light = smoothstep(.51,.92,striation)*(1.-stain*.56);
			float shade_side = clamp(.48+.48*n.z-.32*n.x+.34*(swaths-.5),0.,1.);
			float damp_side = clamp(.31*shade_side+.28*hollow+.38*ravine+.25*runoff+.11*bed,0.,1.);
			float low_crown = 1.-smoothstep(437.,556.,place.y+105.*(swaths-.5)-36.*shade_side-21.*ravine);
			float saplings = smoothstep(.17,.49,slope+.17*ravine+.09*(crown-.7));
			float wooded = low_crown*saplings*smoothstep(.36,.68,damp_side+.11*(crown-.68));
			vec3 fir = mix(vec3(.078,.105,.027),vec3(.012,.042,.022),shade_side);
			fir *= (.14+.77*crown*crown+.37*clump+.27*bed)*(1.-.39*ravine);
			vec3 exposed = base*(1.11+.48*ridge_light-.56*ravine);
			exposed *= mix(vec3(1.24,1.11,.91),vec3(.58,.74,.82),damp_side);
			base = mix(base,mix(exposed,fir,wooded*.89),wall_mask);
			channel_relief = wall_mask*(1.44*ridge_light-4.46*ravine+2.25*wooded*(crown-.69));
		}
		float valley_fog = smoothstep(248.,974.,-VERTEX.z)*(1.-smoothstep(51.,212.,place.y+46.*warp));
		base = mix(base,vec3(.122,.158,.175),valley_fog*.18*wild);
		vec2 ax = texture(wall_n,across).xy*2.-1.;
		vec2 az = texture(wall_n,upright).xy*2.-1.;
		vec2 sod = texture(turf_n,p*.235).xy*2.-1.;
		relief_pbr = mix(vec3(sod.x,0.,sod.y)*.48,mix(vec3(az.x,az.y,0.),vec3(0.,ax.y,ax.x),face),bare);
		vec2 cleft = texture(wall_n,rift*.011).xy*2.-1.;
		relief_pbr += vec3(cleft.x,cleft.y,cleft.x*.47)*bare*mix(.55,2.13,dry_far);
		// Large joints remain legible when sky lighting reaches into the shadow.
		// Derivatives follow the visible slope, independent of the tile LOD.
		vec3 dx = land_dx, dy = land_dy;
		vec3 sx = cross(dy,NORMAL), sy = cross(NORMAL,dx);
		float det = dot(dx,sx);
		float ridge = .79*bed+1.73*fracture-.32*joint+.51*crown+2.11*fault-.74*runnel;
		ridge += channel_relief;
		// The close face uses its vertical charts for both grain and drainage.
		// Projecting the canopy field down the face stretches it into stripes.
		float crag = wild*(1.-smoothstep(.46,.76,slope))*(1.-smoothstep(.044,.182,pixel_m));
		vec3 facet = normalize(cross(dx,dy));
		facet *= sign(dot(facet,NORMAL));
		vec2 lean = vec2(.041*place.y, .13*p.x-.19*p.y);
		vec2 bow = vec2(warp*.64,fracture*.37);
		vec2 a = (vec2(p.x,-place.y)+lean+bow)*.169;
		vec2 b = (vec2(p.y,-place.y)+lean+bow)*.169;
		vec2 adx = dFdx(a), ady = dFdy(a), bdx = dFdx(b), bdy = dFdy(b);
		if (crag>.001) {
			vec3 grain = mix(textureGrad(wall,a,adx,ady).rgb,textureGrad(wall,b,bdx,bdy).rgb,face);
			vec2 ga = textureGrad(wall_n,a,adx,ady).rg*2.-1.;
			vec2 gb = textureGrad(wall_n,b,bdx,bdy).rg*2.-1.;
			float drip = mix(noise2d(a*vec2(2.3,.23)),noise2d(b*vec2(2.3,.23)),face);
			float channel = 1.-smoothstep(.01,.19,abs(drip-.51+.08*warp));
			float salt = smoothstep(.4,.78,bed+.29*(grain.g-.21))*(1.-channel);
			vec3 calcite = mix(vec3(dot(grain,vec3(.25,.62,.13))),grain,.39);
			calcite *= vec3(1.62,1.69,1.77)*(.59+.68*block_rock.g+.41*plate.r+.43*salt);
			calcite *= mix(vec3(1.05,1.,.94),vec3(.45,.5,.56),.73*channel+.27*runnel);
			calcite *= 1.-.37*joint-.17*hollow;
			calcite = mix(calcite,vec3(.047,.067,.018)*(.4+2.6*grain.g),ledge*damp*.57);
			base = mix(base,calcite,crag);
			relief_pbr = mix(relief_pbr,mix(vec3(ga.x,ga.y,0.),vec3(0.,gb.y,gb.x),face)*1.49,crag);
			// The camera can resolve a rocky surface long after the terrain
			// mesh has coarsened. Do not reveal its flat triangle boundaries.
			NORMAL = normalize(mix(NORMAL,facet,.39*crag*(1.-smoothstep(62.,151.,length(VERTEX)))));
		}
		ridge = mix(ridge,.23*bed+.62*fracture-.16*joint-.25*runnel+.28*plate.g,crag);
		vec3 grad = sign(det)*(dFdx(ridge)*sx+dFdy(ridge)*sy)/max(abs(det),.000001);
		NORMAL = normalize(NORMAL-max(bare,wall_mask*.66)*.91*grad/max(1.,length(grad)));
		float leaf = .51*clump+.71*crown+.2*breakup;
		vec3 leafy = sign(det)*(dFdx(leaf)*sx+dFdy(leaf)*sy)/max(abs(det),.000001);
		float weight = (1.-urban)*(1.-bare)*cover*(1.-smoothstep(.2,.87,UV2.x));
		NORMAL = normalize(NORMAL-.53*weight*leafy/max(1.,length(leafy)));
		rough_pbr = mix(.86,mix(texture(wall_rough,upright).r,texture(wall_rough,across).r,face),bare);
		// Road vectors retain the centreline on the fine mesh. Suppress the
		// correction inside plazas, at junctions and beyond the near ring.
		float range_m = length(VERTEX);
		float roadside = (1.-smoothstep(39.,78.,range_m))*(1.-smoothstep(2.2,3.85,UV.x));
		roadside *= (1.-step(.001,abs(UV.y)));
		float centre = mix(UV.x,length(axle),roadside);
		float tracks = 1.-smoothstep(31.,76.,range_m);
		float stagger = noise2d(p*.22+8.)-.5;
		float rut_d = abs(centre-.83 + .20*stagger+.09*(swaths-.52)+.046*(breakup-.86));
		float packed = (1.-smoothstep(.095,.31,rut_d))*tracks;
		float rut = (1.-smoothstep(.032,.165,rut_d))*smoothstep(.16,.64,swaths+.12*breakup)*tracks;
		float bank = 1.-smoothstep(.14,2.9,place.y);
		float worn_edge = UV.x + (breakup-.83)*1.38 + .55*stagger;
		float worn = 1.-smoothstep(1.41,3.26,worn_edge);
		float path = max(mix(road,worn,1.-urban),bank*.82);
		vec2 duv = mat2(vec2(.87,.493),vec2(-.493,.87))*p*.145;
		vec2 fuv = p*.327+vec2(.43,.23);
		vec2 suv = p*.244;
		vec3 dusty = texture(soil,duv).rgb*vec3(1.04,.92,.76);
		vec3 loam = texture(mulch,fuv).rgb;
		vec2 dirt_arm = texture(soil_arm,duv).rg;
		vec2 forest_arm = texture(mulch_arm,fuv).rg;
		vec2 mud_normal = texture(soil_n,duv).xy*2.-1.;
		vec2 root_normal = texture(mulch_n,fuv).xy*2.-1.;
		// Canopy cover follows the individual trunks, even across tile edges.
		// The origin always shifts in multiples of two texture periods.
		float woods_near = (1.-smoothstep(26.,43.,range_m))*(1.-urban)*(1.-path)*(1.-bare);
		woods_near *= 1.-smoothstep(69.,92.,distance(p-origin,wood_center));
		vec3 sheltering = textureLod(woodland,p/256.+vec2(.5/1024.),0.).rgb*woods_near;
		float rain_shadow = sheltering.r*clamp(.72+.42*breakup,0.,1.);
		float roots = sheltering.g*clamp(.56+breakup*.62,0.,1.);
		float litter = smoothstep(.54,.95,.39*grove+.38*breakup+.47*swaths+.15*hollow+.19*rain_shadow);
		litter = max(litter,.62*bank)*(1.-bare)*(1.-path*.91)*(1.-dry_far);
		base = mix(base,loam*1.07,litter);
		base = mix(base,dusty*(1.-rut*.31)*(.68+.43*swaths),path);
		// The colour field continues past the last 3D grass blade, with
		// warm sedges on exposed ground and cool moss on sheltered inclines.
		float bed_cover = .48+.24*sin(dot(p,vec2(39.,13.)*.01227185))
			+.19*sin(dot(p,vec2(-18.,43.)*.01227185))+.14*sin(dot(p,vec2(81.,-103.)*.01227185));
		// These three harmonics match the physical tuft roots nearby.
		// Outside their patch they beat against each other in a regular grid.
		bed_cover=mix(bed_cover,.19+.33*swaths+.21*breakup,smoothstep(34.,78.,range_m));
		float grassy = smoothstep(.085,.78,bed_cover+.29*(breakup-.73)+.17*(clump-.5));
		float verge = smoothstep(3.1,7.,UV.x)*(1.-urban)*(1.-path)*(1.-bare);
		verge *= (1.-smoothstep(.08,.59,UV2.x))*(1.-smoothstep(225.,360.,place.y));
		vec3 sward = mix(vec3(.12,.108,.035),vec3(.024,.066,.019),grassy*.64+shelter*.36);
		sward *= (.38+grass*2.83)*(.35+.76*crown+.26*clump);
		base = mix(base,sward,verge*(.19+.63*grassy)*mix(.57,1.,smoothstep(12.,33.,-VERTEX.z)));
		base *= 1.-.29*grassy*verge;
		// Humid patches stay legible beyond the last individual blades.
		float rough_sward = smoothstep(.29,.74,.52*grassy+.23*shelter+.31*grove+.15*(crown-.72));
		float apron = verge*smoothstep(11.,37.,length(VERTEX))*(1.-smoothstep(134.,265.,length(VERTEX)));
		base *= mix(vec3(1.),mix(vec3(1.08,.97,.81),vec3(.53,.74,.65),rough_sward)
			*clamp(.77+.34*clump+.35*(crown-.58),.46,1.36),apron);
		// The top layer erodes in patches. Let old litter and loose pale
		// grains show through only on the bare portions of the valley floor.
		float close_ground = (1.-smoothstep(.016,.072,pixel_m))*(1.-bare)*(1.-urban);
		vec2 ground_arm = mix(mix(vec2(1.,rough_pbr),forest_arm,litter),dirt_arm,path);
		relief_pbr = mix(relief_pbr,vec3(root_normal.x,0.,-root_normal.y),litter);
		vec2 mud_slope = mat2(vec2(.87,-.493),vec2(.493,.87))*vec2(mud_normal.x,-mud_normal.y);
		relief_pbr = mix(relief_pbr,vec3(mud_slope.x,0.,mud_slope.y),path);
		float raised = 0.;
		float cuts = 0.;
		// At a low angle the two edges of a groove catch light differently.
		float height_m = (.006*packed-.029*rut-.011*packed*breakup+.011*stagger)*path*(1.-urban);
		vec2 earth_uv = canopy_uv*.361+vec2(.04,.08)*swaths;
		vec2 edx = dFdx(earth_uv), edy = dFdy(earth_uv);
		// Keep gradients valid at divergent road / verge boundaries.
		vec2 pdx = field_dx, pdy = field_dy;
		vec2 mdx = dFdx(canopy_uv)*.478, mdy = dFdy(canopy_uv)*.478;
		if (close_ground>.001) {
			if (path<.999) {
				// A 2 m scan of needles, dead leaves, moss and small twigs.
				// Use the same wind-independent field as the tufts. Keep wet
				// ruts exposed, with only a little grit in the travelled lanes.
				vec2 mat_uv = canopy_uv*.478+vec2(.31,.81);
				vec3 needles_mat = textureGrad(thatch,mat_uv,mdx,mdy).rgb;
				vec2 mat_arm = textureGrad(thatch_arm,mat_uv,mdx,mdy).rg;
				vec2 leaf_n = textureGrad(thatch_n,mat_uv,mdx,mdy).rg*2.-1.;
				vec2 leaf_slope = mat2(vec2(.795,-.607),vec2(.607,.795))*vec2(leaf_n.x,-leaf_n.y);
				float moss = smoothstep(.21,.89,bed_cover+.33*(breakup-.77)+.7*(needles_mat.g-.14)+.36*rain_shadow+.19*roots);
				float residue = close_ground*(1.-path)*(.17+.35*moss)*smoothstep(.23,.97,place.y);
				vec3 forest = needles_mat*mix(vec3(.62,.49,.37),vec3(.18,.36,.115),moss);
				base = mix(base,forest*(.48+.58*mat_arm.x),residue);
				ground_arm = mix(ground_arm,mat_arm,residue);
				relief_pbr = mix(relief_pbr,vec3(leaf_slope.x,0.,leaf_slope.y)*1.85,residue);
			}
			if (verge>.001) {
				// Expose fallen leaves between the bright grass crowns. Their
				// height and occlusion persist in the cracks of the moss mat.
				vec2 debris_uv = p*.324+vec2(.37,.23);
				vec3 decay = textureGrad(leaves_col,debris_uv,pdx*.324,pdy*.324).rgb;
				vec2 decay_n = textureGrad(leaves_n,debris_uv,pdx*.324,pdy*.324).rg*2.-1.;
				vec2 decay_arm = textureGrad(leaves_arm,debris_uv,pdx*.324,pdy*.324).rg;
				float flakes = smoothstep(.17,.79,.73*(1.-grassy)+.26*grove+.19*(breakup-.64)
						+1.61*(decay.r-.12)+.38*(1.-decay_arm.x));
				float drift = close_ground*verge*clamp(.11+.79*flakes+.53*(sheltering.b-.54*rain_shadow),0.,1.);
				base = mix(base,decay*vec3(.59,.69,.54)*(.48+.65*decay_arm.x),drift);
				ground_arm = mix(ground_arm,decay_arm,drift);
				relief_pbr = mix(relief_pbr,vec3(decay_n.x,0.,-decay_n.y)*2.15,drift);
				// Project each tuft's cached collar shadow beneath its blades.
				// Keep it fixed in atlas space and fade with the foreground.
				vec2 cell = mod(floor(p*.5)*2.,vec2(512.));
				vec2 seed = fract(cell*mat2(vec2(.3397,.7121),vec2(.5831,.3767)));
				vec2 uvq = fract(p*.5);
				vec2 edge_dist = min(uvq,1.-uvq);
				float contact = textureGrad(root_shade,uvq-seed,pdx*.5,pdy*.5).r;
				contact *= smoothstep(0.,.054,min(edge_dist.x,edge_dist.y))*COLOR.a;
				contact *= smoothstep(-.18,.55,bed_cover+seed.y*.16)*(1.-smoothstep(14.,25.,length(VERTEX)));
				base *= 1.-.54*contact;
				ground_arm.x *= 1.-.46*contact;
			}
			float shoulder = 1.-smoothstep(2.35,5.3,worn_edge);
			if (shoulder>.001 || bank>.001) {
				vec2 gravel_uv = p*.458+vec2(.73,.16);
				vec3 grit = textureGrad(stones_diff,gravel_uv,pdx*.458,pdy*.458).rgb;
				vec2 pebble = textureGrad(stones_n,gravel_uv,pdx*.458,pdy*.458).xy*2.-1.;
				vec2 interstice = textureGrad(stones_arm,gravel_uv,pdx*.458,pdy*.458).rg;
				// A shared physical height drives the islands of clay, pooled
				// water, crevice dirt and the exposed tops of the gravel.
				vec3 clay = textureGrad(earth,earth_uv,edx,edy).rgb;
				vec2 clay_arm = textureGrad(earth_arm,earth_uv,edx,edy).rg;
				vec2 clay_n = textureGrad(earth_n,earth_uv,edx,edy).rg*2.-1.;
				vec2 tilt = mat2(vec2(.795,-.607),vec2(.607,.795))*vec2(clay_n.x,-clay_n.y);
				float raw = textureGrad(earth_depth,earth_uv,edx,edy).r;
				float mask = max(shoulder,bank)*close_ground;
				float valley = 1.-smoothstep(.22,.74,raw+.11*clay_arm.r-.08);
				float berm = smoothstep(1.39,3.07,worn_edge);
				float dirt_patch = smoothstep(.19,.81,.51*breakup+.27*stagger+.61*valley+.27*packed);
				float silt = mask*(.32+.63*dirt_patch);
				float ash = dot(base,vec3(.23,.62,.15));
				base = mix(base,mix(base,vec3(ash),.53)*.79,mask);
				base = mix(base,clay*vec3(1.22,1.21,1.13)*(.69+.55*swaths),silt);
				ground_arm = mix(ground_arm,clay_arm,silt);
				relief_pbr = mix(relief_pbr,vec3(tilt.x,0.,tilt.y)*2.58,silt);
				float grit_h = .65*grit.g+.18*interstice.r;
				float grains_mix = smoothstep(.34,.68,grit_h*1.9-.24*valley+.27*breakup+.19*berm);
				float tread = mask*(1.-packed*.82)*(.06+.77*grains_mix);
				base = mix(base,grit*vec3(1.12,1.19,1.22)*(.83+.31*swaths),tread);
				float grass_island = max(1.-smoothstep(.04,.52,centre),berm)*smoothstep(.4,.79,swaths+.13*breakup-.12*valley);
				base = mix(base,sward*.79,mask*grass_island*(.22+.61*berm));
				base *= 1.-mask*(.39*rut+.12*packed+.28*valley);
				ground_arm = mix(ground_arm,interstice,tread);
				relief_pbr = mix(relief_pbr,vec3(pebble.x,0.,-pebble.y)*2.87,tread);
				raised = tread*(smoothstep(.06,.18,grit.g)*.26-(1.-interstice.r)*.15);
				cuts = mask*((valley-.48)*.34+(1.-clay_arm.r)*.17);
				height_m += mask*(.049*(raw-.56)+.031*raised-.012*valley);
			}
		}
		// Replace the wide trunk stamp only under the four real figs.
		// Keep the litter mask, broad shade and unrelated rocks intact.
		float root_edge = 0.;
		float old_root = roots;
		if(root_contact && woods_near>.0 && range_m<26.){
			for(int i=0;i<4;i++){
				vec2 d = p-root_sites[i].xy;
				if(root_sites[i].w>.5 && dot(d,d)<15.2){
					float fade = (1.-smoothstep(16.,26.,range_m))*(1.-smoothstep(3.39,3.89,length(d)));
					vec2 cell = vec2(float(i%2),float(i/2));
					vec2 uv = .5*(cell+d*.125+.5);
					float seam = textureLod(root_lines,uv,1.05).r;
					float skirt = textureLod(root_lines,uv,2.73).r;
					root_edge = fade*woods_near*clamp(.88*seam+.92*skirt,0.,1.);
					vec2 stamp = p-round(root_sites[i].xy*4.)*.25;
					float fig = exp(-dot(stamp,stamp)*root_sites[i].z);
					old_root -= .84*fade*min(roots,fig*woods_near);
				}
			}
		}
		base *= mix(vec3(1.),vec3(.68,.79,.70),rain_shadow)*(1.-.49*old_root);
		ground_arm *= vec2(1.-.21*rain_shadow-.29*old_root,1.-.11*rain_shadow);
		vec3 slate = texture(stone,suv).rgb;
		slate = mix(slate,vec3(dot(slate,vec3(.23,.68,.09))),.6)*vec3(.80,.84,.83);
		base = mix(base,slate*(.61+.44*swaths),urban);
		ground_arm = mix(ground_arm,texture(paving_arm,suv).rg,urban);
		occlusion = mix(.39+.61*ground_arm.r,1.,dry_far)*(1.-.4*bare*hollow);
		occlusion = min(occlusion,1.-.77*root_edge);
		vec2 chips = texture(detail,suv).xy*2.-1.;
		relief_pbr = mix(relief_pbr,vec3(chips.x,0.,chips.y),urban);
		float depression = noise2d(p*.36)*.53+noise2d(p*1.83)*.09+.38*swaths+.09*breakup;
		// Permanent springs and irrigation survive a dry spell. As the
		// soil saturates the waterline rises in depressions and ruts.
		float rain = depression+.158*rut*(1.-urban)+.13*hollow+.15*bank-raised+cuts;
		rain -= .121*(1.-bank);
		float terrain_wet = max(urban,path)*(1.-far);
		// Sheen extends above the waterline. Specular peaks are reserved
		// for level basins, never the whole sun-facing hillside.
		float damp_earth = smoothstep(.49,.83,rain+.19*planet_weather.y*sky_access)*terrain_wet*(1.-urban);
		float spring = bank*smoothstep(.734,.795,rain);
		float puddle_bed = rain-.043*(1.-urban)+.075*packed;
		float rain_pool = paving_water(puddle_bed,pixel_long)*sky_access*(1.-.73*rain_shadow);
		wet = max(spring,rain_pool)*smoothstep(.982,.999,slope)*terrain_wet;
		rivulet = max(bank,packed);
		base *= 1.-.25*wet-.32*damp_earth;
		rough_pbr = mix(clamp(ground_arm.g,.56,.99)-.24*damp_earth,.106,wet);
		relief_pbr *= 1.-.97*wet;
		vec2 slosh = vec2(0.);
		if (print_frame.w>0. && range_m<11. && abs(UV.y)<.001 && UV2.x<.26 && slope>.73) {
			float px = max(length(pdx),length(pdy));
			if (print_waves.y>0 && wet>.04 && range_m<6.) {
				slosh = walking_ripples(p,px)*wet*(1.-smoothstep(4.,6.,range_m));
			}
			ivec4 contacts = nearby_steps(p);
			if (contacts.x>0) {
				// Soil compression redistributes the same measured grains as the
				// wheel ruts. Keep the wet material at the base of each recess.
				float soil_noise = clamp(1.65*base.g+.41*breakup+.25*cuts,0.,1.);
				float saturation = clamp(.68*damp_earth+.45*wet+.4*cuts+.18*bank,0.,1.);
				vec2 liquid;
				vec3 footprint = soil_impression(contacts,p,soil_noise,px,saturation,liquid);
				float substrate = smoothstep(.73,.91,slope)*(1.-bare)*(1.-smoothstep(7.,10.,range_m));
				float yielding = substrate*(.84+.13*path+.03*damp_earth);
				float pressed = yielding*max(0.,footprint.x-.71*footprint.z);
				float displaced = yielding*footprint.y*(1.-footprint.x);
				liquid *= yielding;
				float moist = clamp(.38+.54*damp_earth+.21*wet+.32*cuts,0.,1.);
				vec3 clay_face = mix(base*vec3(.36,.30,.24),vec3(.021,.012,.006),.55*moist);
				base = mix(base,clay_face,pressed);
				base *= 1.+displaced*(.36+.67*soil_noise);
				occlusion *= 1.-.48*pressed;
				rough_pbr = mix(rough_pbr,mix(.44,.15,moist),pressed);
				rough_pbr = mix(rough_pbr,.89,displaced);
				relief_pbr *= 1.-.92*pressed;
				height_m += displaced*.008-pressed*(.017+.012*moist);
				height_m += .009*liquid.x+.007*liquid.y;
				base *= 1.-.23*liquid.x-.19*liquid.y;
				rough_pbr = mix(rough_pbr,.117,max(liquid.y,.64*liquid.x*saturation));
				wet = max(wet*(1.-.78*max(pressed,displaced)),.86*liquid.y);
			}
		}
		vec3 bank_grad = sign(det)*(dFdx(height_m)*sx+dFdy(height_m)*sy)/max(abs(det),.000001);
		NORMAL = normalize(NORMAL-(1.-wet)*bank_grad/max(1.,length(bank_grad)*1.72));
		NORMAL = normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz,wet*.96));
		NORMAL += (VIEW_MATRIX*vec4(slosh.x,0.,slosh.y,0.)).xyz;
		occlusion *= 1.-.31*max(cuts*2.4,0.)-.12*path*rut*(1.-urban);
	}
	if(!photo) wild_range*=smoothstep(41.,105.,place.y);
	if(wild_range>.0){
		vec3 hue,relief_hill;
		float cavity,profile;
		float mineral=jing_outcrop(place,n,atlas_dx,atlas_dy,COLOR.rgb,pixel_m,hue,relief_hill,cavity,profile);
		if(UV.x>200.){
			vec3 facet=normalize(cross(atlas_dx,atlas_dy));
			if(dot(facet,n)<.0)facet=-facet;
			n=normalize(mix(n,facet,.43));
		}
		vec3 ax=cross(atlas_dy,n),az=cross(n,atlas_dx);
		float det_hill=dot(atlas_dx,ax);
		vec3 erosion=sign(det_hill)*(dFdx(profile)*ax+dFdy(profile)*az)/max(abs(det_hill),.00001);
		vec3 hill_normal=mat3(VIEW_MATRIX)*normalize(n+relief_hill-erosion/max(1.,1.37*length(erosion)));
		NORMAL=normalize(mix(NORMAL,hill_normal,wild_range));
		relief_pbr*=1.-wild_range;
		base=mix(base,hue,wild_range);
		bare=mix(bare,mineral,wild_range);
		occlusion=mix(occlusion,cavity,wild_range);
		rough_pbr=mix(rough_pbr,.904-.113*mineral,wild_range);
	}
	if (UV2.x > .38) {
		float level = UV2.y+.017*(breakup-.92);
		float rim = smoothstep(.65,.8,fract(level))*(1.-smoothstep(.95,1.,fract(level)));
		float wind = noise2d(p*.22+vec2(TIME*.26,TIME*.16));
		float rows = (.86 + .064*sin(level*74. + swaths*1.2+wind*2.1)*(1.-far));
		float mottling = .53 + .68*noise2d(p*1.26) + .17*breakup;
		vec3 grain = mix(vec3(.236,.166,.026),vec3(.53,.362,.05),.5+.34*sin(floor(level)*2.7+swaths)+.43*(wind-.5));
		vec3 crop = mix(grain*rows*mottling,vec3(.059,.073,.022)*mottling,rim);
		if (photo) {
			float water;
			float edge;
			crop = rice_colour(p,level,swaths,breakup,wind,dry_far,field_dx,field_dy,terrace_span,water,edge);
			float field = smoothstep(.58,.982,UV2.x+.074*(breakup-.86))*smoothstep(.5,.88,slope);
			water *= field*smoothstep(.934,.994,slope);
			float hummock = .169*edge+.042*mottling-.147*water;
			vec3 s = cross(dFdy(VERTEX),NORMAL), t = cross(NORMAL,dFdx(VERTEX));
			float det = dot(dFdx(VERTEX),s);
			vec3 grad = sign(det)*(dFdx(hummock)*s+dFdy(hummock)*t)/max(abs(det),.00001);
			NORMAL = normalize(NORMAL-field*grad/max(1.,length(grad)));
			if (water>.005) {
				// Preserve the sod edges, but level reflections inside each
				// basin. Wind runs along the sheaves, ripples cross the rows.
				vec2 slope_wind;
				float trough = psrdnoise(p*vec2(2.15,5.6)-TIME*vec2(.43,.85),
					vec2(0.),TIME*.41,slope_wind);
				vec2 tilt = -slope_wind*vec2(.003,.006)*(.45+.78*wind)*(1.-far)*(.85+planet_wind.w);
				tilt -= wake_slope(p)*.76;
				vec3 level_n = mat3(VIEW_MATRIX)*normalize(vec3(tilt.x,1.,tilt.y));
				NORMAL = normalize(mix(NORMAL,level_n,water*.97));
				crop *= 1.+.043*trough*water*(1.-far);
				wet = max(wet,water);
			}
			base = mix(base,crop,field);
			occlusion *= 1.-.22*edge*field;
			rough_pbr = mix(rough_pbr,.135,water);
			relief_pbr *= 1.-.93*water;
		} else {
			base = mix(base,crop,smoothstep(.67,.975,UV2.x)*smoothstep(.52,.96,slope));
		}
	}
	if (!photo) base = mix(base, mix(dirt,rock,.41),1.-smoothstep(.0,2.65,place.y+swaths));
	float snowline = photo ? 615. : 425.;
	base = mix(base,vec3(.67,.73,.72),smoothstep(snowline,snowline+145.,place.y+swaths*66.)*smoothstep(.33,.82,slope));
	float sheen = 1.-smoothstep(.0,.86,place.y+.25*breakup);
	float broken = 1.-smoothstep(.62,.94,planet_weather.z);
	float shadow=1.;
	if(photo && wild_range>.0 && -VERTEX.z>140.){
		float range_m=length(VERTEX);
		float distance_fade=smoothstep(208.,355.,range_m)*wild_range;
		if(distance_fade>.0 && range_m<4160.){
			vec2 horizon=jing_horizon(place,cloud_light.xyz,range_m)*distance_fade;
			float hidden=horizon.x*broken*cloud_light.w;
			float occluded=horizon.y;
			// Separate broad sun-struck walls from cool, recessed facets
			// before adding cloud shadows and the game's own aerial veil.
			float exposed=smoothstep(-.18,.76,dot(n,cloud_light.xyz));
			float alpine=distance_fade*smoothstep(37.,152.,place.y)*broken*cloud_light.w*(1.-smoothstep(3650.,4160.,range_m));
			float foot=1.-smoothstep(.18,.78,n.y);
			vec3 warm=mix(vec3(1.19,1.261,1.053),vec3(1.37,1.21,1.046),foot);
			vec3 cool=mix(vec3(.585,.752,1.07),vec3(.53,.68,.91),occluded);
			base*=mix(vec3(1.),mix(cool,warm,exposed),alpine);
			base*=mix(vec3(1.),vec3(.271,.422,.695),hidden);
			occlusion*=1.-.57*occluded;
			base*=1.-.29*occluded;
		}
	}
	if(photo && urban<.99 && broken>.001){
		// Intersect the same curved layer as the player's view ray.
		// Two heights keep the sloping sunward edges broad at dusk.
		float t=jing_cloud_eye.w;
		vec2 base_pos=cloud_origin(p,t);
		float cover=smoothstep(.22,.99,planet_weather.z);
		float veil=0.;
		for(int i=0;i<2;i++){
			float h=i==0?.286:.512;
			float dy=cloud_light.y;
			float rise=1280.-place.y+1410.*h;
			float travel=2.*rise/(sqrt(dy*dy+rise*(4./134000.))+dy);
			vec2 q=base_pos+travel*cloud_light.xz;
			float density=cloud_body(vec3(q.x,h*1410.,q.y),h,cover,t);
			veil+=smoothstep(-.14,.166,density)*.5;
		}
		shadow-=.294*veil*(1.-urban)*broken*cloud_light.w;
	}else if(!photo){
		float veil=noise2d(p*.0032-jing_cloud_eye.w*vec2(.018,.009));
		shadow-=.18*smoothstep(.43,.75,veil)*(1.-urban)*broken;
	}
	// Extend canopy contact beyond the final 344 m cascade. Three samples
	// at different heights cast a soft, broken crown and a grounded stem.
	if (photo) {
		float ring=distance(p-origin,wood_center);
		float fade=smoothstep(231.,343.,length(VERTEX))*(1.-smoothstep(741.,830.,ring));
		if(fade>.001) {
			vec2 s=p/2048.+vec2(.5/1024.);
			vec2 ray=solar/2048.;
			float root=textureLod(distant_shade,s,0.).a;
			float tree=textureLod(distant_shade,s-ray*3.6,0.).a;
			float crown=textureLod(distant_shade,s-ray*7.8,0.).a;
			float dusk=max(root*.79,.54*tree+.79*crown)*fade*(1.-urban);
			// Even from high above, individual crowns change the colour of
			// the soil. Use broad patches of humus outside the grass draw ring.
			float natural=(1.-road)*(1.-urban)*(1.-bare)*(1.-smoothstep(.09,.63,UV2.x));
			vec2 bed_uv=mat2(vec2(.87,.493),vec2(-.493,.87))*p;
			float litter=texture(thatch,bed_uv*.047).g;
			float islands=texture(mulch,bed_uv*.014).r;
			float leaf_mass=clamp(.28+.41*breakup+.31*swaths+.59*litter+.39*islands,0.,1.45);
			base*=mix(vec3(1.),mix(vec3(.52,.57,.51),vec3(1.37,1.29,1.11),smoothstep(.53,1.03,leaf_mass)),fade*natural);
			base=mix(base,vec3(.061,.048,.026)*leaf_mass,.37*root*natural*fade);
			shadow*=1.-clamp(dusk,0.,1.)*(.72+.15*grove)*(.41+.59*broken);
			base*=mix(vec3(1.),vec3(.69,.91,1.09),dusk);
		}
	}
	ALBEDO = base * (1.-.26*sheen)*shadow;
	ROUGHNESS = mix(.91,texture(cliff_rough,rock_uv).r,bare)-.36*sheen;
	// Local relief without tangents, as the terrain UVs carry road masks.
	vec3 micro = texture(detail, p*.32).xyz * 2.-1.;
	vec2 pore = texture(cliff_n,rock_uv).xy*2.-1.;
	vec3 relief = mix(vec3(micro.x,0.,micro.y),vec3(.72*pore.x,pore.y,.46*pore.x),bare);
	if (photo) {
		relief = relief_pbr;
		AO = occlusion;
		ROUGHNESS = max(.105,rough_pbr-.28*sheen);
		// The broad sky lobe must not silver the grass at grazing angles.
		SPECULAR = mix(mix(.16,.37,max(bare,urban)),.34,wet);
		AO_LIGHT_AFFECT = .23*(1.-urban);
	}
	// Below the river the ground reflects water, not the sky. Sand
	// settles in gentle ridges between darker patches of coarse gravel.
	if (place.y<-.08 && length(VERTEX)<64.) {
		float cover = river_cover;
		vec2 bed = p*vec2(.67,1.19);
		float bar = noise2d(bed*.62);
		float grain = noise2d(bed*34.);
		float cut = 18.23*p.x+3.6*noise2d(bed*.86)+5.7*bar;
		float wash = smoothstep(.24,.74,bar+.23*breakup);
		vec3 gravel = vec3(.147,.132,.093)*(.63+.86*grain);
		vec2 grit = relief.xz;
		float pebble_shadow=0.;
		if (photo) {
			// Small grains between the instanced stones. Follow the viewing
			// ray to the first crossing, then interpolate both last samples.
			// 1.25 repeats/metre keeps the floating-origin shift integral.
			vec2 st = (p-origin)*1.25;
			vec2 dx = dFdx(st), dy = dFdy(st);
			if(length(VERTEX)<5.6){
				vec2 seed=floor(p*.5);
				vec3 hashvec=fract(seed.xyx*vec3(.1031,.1030,.0973));
				hashvec+=dot(hashvec,hashvec.yzx+33.33);
				vec2 q=p*.5-fract((hashvec.xx+hashvec.yz)*hashvec.zy);
				vec3 site=textureLod(pebble_sites,q,0.).xyz;
				vec2 delta=2.*(fract(q-site.xy+.5)-.5);
				float pos=.5+.5*sin(dot(p,vec2(.83,4.11))+.73*sin(p.x*3.4));
				float radius=site.z*(.61+.34*pos)*(1.-smoothstep(3.55,5.6,length(VERTEX)));
				radius*=1.-smoothstep(2.8,3.6,CAMERA_POSITION_WORLD.y);
				pebble_shadow=(1.-smoothstep(.5,1.34,length(delta)/max(.0001,radius)))*step(.004,radius);
			}
			float shoal = 1.-smoothstep(1.85,4.72,length(VERTEX));
			float relief_depth = .5;
			if(shoal>.0){
				vec3 to_eye = mat3(INV_VIEW_MATRIX)*VIEW;
				vec2 parallax = to_eye.xz/max(.29,dot(VIEW,bed_normal))*(.016*shoal);
				vec2 pos=st+parallax*.48;
				float prev=0.;
				for(int i=0;i<=6;i++){
					float u=float(i)/6.;
					float d=textureGrad(alluvial_d,pos,dx,dy).r+u-1.;
					if(d>=.0 || i==6){
						float blend=clamp(d/max(.0001,d-prev),0.,1.);
						st=pos+parallax*(blend/6.);
						relief_depth=1.-u+blend/6.;
						break;
					}
					prev=d;
					pos-=parallax/6.;
				}
			}
			vec3 stones = textureGrad(alluvial,st,dx,dy).rgb;
			vec2 arm = textureGrad(alluvial_arm,st,dx,dy).rg;
			gravel = mix(gravel,stones*vec3(1.28,1.31,1.21),.91);
			gravel *= .64+.36*arm.r+.48*(relief_depth-.46);
			wash *= .64-.37*relief_depth;
			grit = textureGrad(alluvial_n,st,dx,dy).xy*2.-1.;
			// Submerged crevices occlude light independently of dry ruts.
			AO = mix(occlusion,mix(.26+.74*arm.r,.98,wash),cover);
			NORMAL = mix(NORMAL,bed_normal,cover);
		}
		vec3 sand = vec3(.18,.143,.089)*(.67+.36*breakup+.26*grain+.087*cos(cut));
		ALBEDO = mix(ALBEDO,mix(gravel,sand,wash)*shadow*(1.-.69*pebble_shadow),cover);
		ROUGHNESS = mix(ROUGHNESS,.86,cover);
		SPECULAR = mix(SPECULAR,.086,cover);
		vec2 corrugation = vec2(.152*sin(cut),.037*(grain-.5));
		vec2 tilt = mix(grit*vec2(.77,-.63),corrugation,wash);
		relief = mix(relief,vec3(tilt.x,0.,tilt.y),cover);
	}
	float grain_fade = mix(dry_far,far,river_cover);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(relief,0.)).xyz * (photo ? .49-.34*grain_fade : .32-.2*far));
	if (abs(place.y)<.45 && length(VERTEX)<53.) {
		vec3 water = dampness(place.y-level_at(p-origin,0.),.4+.45*breakup+.25*relief.x,1.18);
		ALBEDO *= 1.-.21*water.x-.16*water.y-.09*water.z;
		ROUGHNESS = mix(ROUGHNESS,.18,.32*water.x+.68*water.y);
	}
	// Absorbed water darkens the earth well beyond the puddles. Keep
	// exposed rock glossy, grass diffuse, and protect the submerged bed.
	float above = smoothstep(.03,.34,place.y);
	if (!photo) {
		float yard = max(urban,road)*smoothstep(.981,.998,slope);
		wet = paving_water(.57*swaths+.43*breakup-.161,pixel_long)*yard*sky_access*above;
		ALBEDO *= 1.-.31*wet;
		ROUGHNESS = mix(ROUGHNESS,.123,wet);
		NORMAL = normalize(mix(NORMAL,mat3(VIEW_MATRIX)*vec3(0.,1.,0.),wet*.951));
	}
	float soaked = above*pore_wetness(.48*swaths+.31*breakup+.21*rivulet)*(1.-wet)*(.38+.62*slope)*mix(.35,1.,sky_access);
	ALBEDO *= 1.-soaked*vec3(.23,.206,.175);
	ROUGHNESS *= 1.-soaked*(.15+.25*max(bare,urban));
	if (wet>.01 && above>.001 && sky_access>.001) {
		// Wave crests follow equal elevations on sloping paths. Slow the
		// drift on level ground and keep the paddies' own irrigation.
		vec2 fall = n.xz/max(.022,length(n.xz));
		float moving = above*wet*sky_access*(1.-step(.38,UV2.x));
		vec2 course = vec2(-place.y*12.,p.y+.48*p.x);
		vec2 current = runoff_velocity(fall,rivulet,moving);
		vec2 packet = rain_slope(p,pixel_long,above*wet*sky_access,current);
		packet += runoff_slope(course,fall,swaths,rivulet,pixel_long,moving);
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(packet.x,.0,packet.y));
		ROUGHNESS = min(1.,ROUGHNESS+rain_blur(pixel_long)*above*wet*sky_access);
	}
	// Transient snow catches on hummocks and shoulders. Retain the
	// permanent mountain snowline as well as open water in rice fields.
	float drift = smoothstep(.61,.97,slope)*above*(1.-wet)*(1.-sheen);
	float dust = smoothstep(.15,.76,planet_wind.z)*drift*smoothstep(.48,1.3,breakup+.43*swaths)*sky_access;
	ALBEDO = mix(ALBEDO,vec3(.57,.63,.68)*shadow*(.62+.43*grains),dust);
	ROUGHNESS = mix(ROUGHNESS,.87,dust);
}
