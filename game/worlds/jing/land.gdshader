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

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	place.xz += origin;
	up = NORMAL;
}

void fragment() {
	vec2 p = place.xz;
	vec3 n = normalize(up);
	float slope = max(n.y, 0.);
	float far = smoothstep(18.,160.,-VERTEX.z);
	float breakup = noise2d(p * .145) + noise2d(p * .67)*.52 + noise2d(p*2.8)*.21;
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
	float occlusion = 1.;
	if (photo) {
		// Root mats and darker vegetation cling to shallow inclines. Blend two
		// rock projections by facing to keep both valley walls in metre scale.
		float face = smoothstep(.24,.92,abs(n.x));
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
		float turf_light = noise2d(p*.047)*.31 + noise2d(p*.61)*.17 + .56;
		turf *= (.31+grass*3.42)*turf_light;
		float distance_forest = smoothstep(58.,395.,-VERTEX.z)*smoothstep(3.,27.,UV.x);
		float tree_mask = distance_forest*smoothstep(.25,.65,grove*.64+swaths*.54);
		turf = mix(turf,vec3(.036,.067,.037)*(.19+noise2d(p*.26)+noise2d(p*.12)*.56),tree_mask*.79);
		float runoff = smoothstep(.19,.97,.4*grove+.34*fissure+.25*shelves+.18*breakup);
		bare = 1.-smoothstep(.34,.85,slope+.13*(runoff-.5));
		float seams_2 = noise2d(vec2((p.x-p.y)*.063,place.y*.019)+seams*1.72);
		float hollow = smoothstep(.51,.85,COLOR.b);
		limestone *= (.29+1.35*seams_2)*(.79+.39*COLOR.b-.44*hollow);
		limestone = mix(limestone,turf*1.09,runoff*(.27+.48*slope));
		// Keep the larger beds and water streaks visible when individual
		// rock grains have disappeared into the texture mip chain.
		vec2 bedding = vec2(dot(p,vec2(.81,.59)),place.y+.081*p.x-.057*p.y);
		float warp = noise2d(bedding*.029);
		float fracture = noise2d(bedding*vec2(.124,.023)+.74*warp);
		float bed = noise2d(bedding*vec2(.043,.27)+vec2(warp,fracture*.64));
		vec2 rift = vec2(place.x+.47*place.z,-place.y)+vec2(warp*4.,fracture*2.);
		vec3 plate = texture(wall,rift*.011).rgb;
		float split = smoothstep(.16,.49,fracture)*(.44+.74*bed);
		limestone *= (.55+.55*split+.46*plate.g)*vec3(.97,1.,1.04);
		float forest_edge = smoothstep(.39,.63,slope+.17*(bed-.5))*smoothstep(.44,.77,runoff+.19*grove);
		limestone = mix(limestone,vec3(.021,.053,.029)*(.33+bed+.55*fracture),forest_edge*.78);
		// Weathered mineral fragments accumulate between grass and cliff.
		float scree = smoothstep(.33,.64,slope)*(1.-smoothstep(.74,.98,slope))*(.43+.48*hollow);
		base = mix(turf,limestone,bare);
		base = mix(base,texture(cliff,p*.21).rgb*vec3(.74,.79,.73),scree*(1.-far*.81));
		vec2 ax = texture(wall_n,across).xy*2.-1.;
		vec2 az = texture(wall_n,upright).xy*2.-1.;
		vec2 sod = texture(turf_n,p*.235).xy*2.-1.;
		relief_pbr = mix(vec3(sod.x,0.,sod.y)*.48,mix(vec3(az.x,az.y,0.),vec3(0.,ax.y,ax.x),face),bare);
		vec2 cleft = texture(wall_n,rift*.011).xy*2.-1.;
		relief_pbr += vec3(cleft.x,cleft.y,cleft.x*.47)*bare*mix(.39,1.78,far);
		rough_pbr = mix(.86,mix(texture(wall_rough,upright).r,texture(wall_rough,across).r,face),bare);
		// The unsigned distance to a route produces both wheel ruts. Break
		// them up in world space; stones, wet mud and reflections share UVs.
		float rut_d = abs(UV.x-.86+.15*(swaths-.5)+.055*(breakup-.8));
		float rut = (1.-smoothstep(.068,.195,rut_d))*smoothstep(.25,.63,swaths);
		float bank = 1.-smoothstep(.14,2.9,place.y);
		float path = max(road,bank*.82);
		vec2 duv = mat2(vec2(.87,.493),vec2(-.493,.87))*p*.145;
		vec2 fuv = p*.327+vec2(.43,.23);
		vec2 suv = p*.244;
		vec3 dusty = texture(soil,duv).rgb*vec3(1.04,.92,.76);
		vec3 loam = texture(mulch,fuv).rgb;
		vec2 dirt_arm = texture(soil_arm,duv).rg;
		vec2 forest_arm = texture(mulch_arm,fuv).rg;
		vec2 mud_normal = texture(soil_n,duv).xy*2.-1.;
		vec2 root_normal = texture(mulch_n,fuv).xy*2.-1.;
		float litter = smoothstep(.54,.95,.39*grove+.38*breakup+.47*swaths+.15*hollow);
		litter = max(litter,.62*bank)*(1.-bare)*(1.-path*.91)*(1.-far);
		base = mix(base,loam*1.07,litter);
		base = mix(base,dusty*(1.-rut*.31)*(.68+.43*swaths),path);
		vec2 ground_arm = mix(mix(vec2(1.,rough_pbr),forest_arm,litter),dirt_arm,path);
		vec3 slate = texture(stone,suv).rgb;
		slate = mix(slate,vec3(dot(slate,vec3(.23,.68,.09))),.6)*vec3(.80,.84,.83);
		base = mix(base,slate*(.61+.44*swaths),urban);
		ground_arm = mix(ground_arm,texture(paving_arm,suv).rg,urban);
		occlusion = mix(.39+.61*ground_arm.r,1.,far)*(1.-.4*bare*hollow);
		relief_pbr = mix(relief_pbr,vec3(root_normal.x,0.,root_normal.y),litter);
		relief_pbr = mix(relief_pbr,vec3(mud_normal.x,0.,mud_normal.y),path);
		vec2 chips = texture(detail,suv).xy*2.-1.;
		relief_pbr = mix(relief_pbr,vec3(chips.x,0.,chips.y),urban);
		float depression = noise2d(p*.36)*.53+noise2d(p*1.83)*.09+.38*swaths+.09*breakup;
		float rain = depression+.12*rut*(1.-urban)+.13*hollow+.15*bank;
		wet = smoothstep(.738,.788,rain)*smoothstep(.982,.999,slope)*max(urban,path)*(1.-far);
		base *= 1.-.28*wet;
		rough_pbr = mix(clamp(ground_arm.g,.48,.98),.145,wet);
		relief_pbr *= 1.-.95*wet;
	}
	if (UV2.x > .38) {
		float level = UV2.y+.017*(breakup-.92);
		float rim = smoothstep(.65,.8,fract(level))*(1.-smoothstep(.95,1.,fract(level)));
		float wind = noise2d(p*.22+vec2(TIME*.26,TIME*.16));
		float rows = (.86 + .064*sin(level*74. + swaths*1.2+wind*2.1)*(1.-far));
		float mottling = .53 + .68*noise2d(p*1.26) + .17*breakup;
		vec3 grain = mix(vec3(.236,.166,.026),vec3(.53,.362,.05),.5+.34*sin(floor(level)*2.7+swaths)+.43*(wind-.5));
		vec3 crop = mix(grain*rows*mottling,vec3(.059,.073,.022)*mottling,rim);
		base = mix(base,crop,smoothstep(.67,.975,UV2.x)*smoothstep(.52,.96,slope));
	}
	if (!photo) base = mix(base, mix(dirt,rock,.41),1.-smoothstep(.0,2.65,place.y+swaths));
	float snowline = photo ? 615. : 425.;
	base = mix(base,vec3(.67,.73,.72),smoothstep(snowline,snowline+145.,place.y+swaths*66.)*smoothstep(.33,.82,slope));
	float sheen = 1.-smoothstep(.0,.86,place.y+.25*breakup);
	float veil = noise2d(p*.0032 + TIME*vec2(.004,.009))*.74+noise2d(p*.0084 + TIME*.016)*.26;
	float shadow = 1.-.28*smoothstep(.43,.75,veil)*(1.-urban);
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
		SPECULAR = mix(.37,.27,wet);
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(relief,0.)).xyz * (.32-.2*far));
}
