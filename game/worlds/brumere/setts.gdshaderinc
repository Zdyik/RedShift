// Project in metres on horizontal paving. Use the same UV derivatives
// throughout the relief search so neighbouring pixels choose the same mip.
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/pavement_flow.gdshaderinc"
uniform sampler2D setts : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D setts_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D setts_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D setts_h : repeat_enable, filter_linear_mipmap;
uniform sampler2D litter : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D litter_cut : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D litter_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool parallax = true;

struct Paving {
	vec3 colour;
	vec2 slope;
	float ao;
	float rough;
	float film;
	float water;
};

// A thin film follows the face of a sett long before the water in the
// joints overtops it. This layer sheds water on high, exposed stretches.
float stone_film(float basin) {
	float storage=smoothstep(.09,.61,basin);
	return pore_wetness(storage)*mix(.44,1.,storage);
}

// The photographed patch includes two longitudinal header courses. Tiling
// them across the carriageway repeats a pair of ruler-straight stripes.
// Stitch the main bed at the two measured mortar troughs instead, trimming
// the wide shoulder of each joint. Keep unwrapped derivatives for relief.
vec2 sett_bed(vec2 uv) {
	return vec2(.152+mod(uv.x-.152,.702),uv.y);
}

vec2 sett_chart(vec2 point) {
	// Local settlement of the courses and creep across the road. The same
	// continuous coordinates drive the height, colour and normal samples.
	vec2 shift = vec2(vnoise2(point*vec2(.68,1.56)),
		vnoise2(point*vec2(1.27,.76)+vec2(27.,-11.)));
	return point+vec2(.105,.072)*(shift-.5);
}

Paving cobbles(vec2 point, vec3 eye, float metre, float near_weight, float flood, float grime, float exposure) {
	vec2 uv = point/metre;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec2 home = uv;
	float level = textureGrad(setts_h,sett_bed(uv),dx,dy).r;
	if(parallax && near_weight>.001 && eye.y>.02){
		// Intersect the viewed stone at a shallow physical depth, fading to
		// the undisplaced plane at grazing angles and beyond the pavement.
		// The middle 80% of this scan spans .314 in height. A 60 mm
		// full range therefore gives about 19 mm from joint to crown.
		vec2 drift = eye.xz*(.060*near_weight/metre)/max(.235,eye.y);
		float low = 0.;
		float high = 1.;
		float above = 1.-level;
		float below = 1.;
		for (int i=0;i<5;i++) {
			float t = .5*(low+high);
			float z = textureGrad(setts_h,sett_bed(home-drift*t),dx,dy).r;
			float gap = 1.-z-t;
			if (gap>.0) { low=t; above=gap; }
			else { high=t; below=-gap; }
		}
		// Interpolate the two final signed distances. Fixed steps show
		// up as terraces in the moving reflection of a street lamp.
		uv = home-drift*mix(low,high,above/max(.0001,above+below));
		level = textureGrad(setts_h,sett_bed(uv),dx,dy).r;
	}
	uv = sett_bed(uv);
	vec3 albedo = textureGrad(setts,uv,dx,dy).rgb;
	vec2 slope = textureGrad(setts_n,uv,dx,dy).rg*2.-1.;
	vec2 arm = textureGrad(setts_arm,uv,dx,dy).rg;
	// The scan's shoulders rise through the film. Hard, worn crowns break
	// a lamp reflection into little facets. Keep porous mortar diffuse
	// until the water stands above it, then level the surface locally.
	// Shallow hollows cross the courses. The smaller variations in the
	// waterline are capped by the footprint of a pixel at grazing angles.
	float pixel = metre*max(length(dx),length(dy));
	float hollows = vnoise2(point*vec2(1.52,2.41));
	float detail_weight = 1.-smoothstep(.042,.21,pixel);
	float ridges = (vnoise2(point*5.26)-.5)*detail_weight;
	// A long pixel footprint includes the shoulder as well as the gap.
	// Only add deep contact when the cleft itself is still resolved.
	float cleft = 1.-smoothstep(.014,.094,pixel);
	float mortar = (1.-smoothstep(.586,.861,arm.x+.39*(level-.47)))*(.31+.69*cleft);
	float crown = smoothstep(.342,.605,level)*(1.-smoothstep(.748,.927,arm.y));
	float split = smoothstep(.217,.561,length(slope))*detail_weight;
	flood += .293*(hollows-.5)+.184*ridges;
	float film = stone_film(flood+.31*(.52-level)+.14*(.8-arm.y))*mix(.24,1.,exposure);
	float bed = flood-.625*(level-.48)+.078*(1.-arm.x);
	float water = paving_water(bed,pixel)*exposure;
	film = max(film,water);
	float polish = crown*(.23+.77*film)*(1.-.86*split);
	Paving s;
	s.colour = mix(albedo,vec3(dot(albedo,vec3(.28,.57,.15))),.46)*vec3(.94,1.,1.13);
	// Wear exposes lighter mineral on the tops. The stepped, chipped
	// sides retain grime, and the mortar receives little diffuse sky.
	s.colour *= (1.-.35*film-.21*water)*(.68+.44*grime+.21*hollows+.15*ridges);
	s.colour *= 1.+.078*crown-.24*mortar-.091*split;
	vec2 pitch = vec2(hollows-.5,ridges)*.102*detail_weight;
	s.slope = slope*vec2(1.,-1.)*(.88-.13*film-.34*polish+.18*split);
	s.slope = (s.slope+pitch*crown)*(1.-.974*water);
	s.ao = mix(.39,1.,arm.x)*(1.-.212*mortar-.065*split);
	float finish = arm.y*(.95-.54*film)-.215*polish+.096*mortar+.062*split+.071*ridges;
	float blur = rain_blur(.7*pixel);
	s.rough = mix(clamp(finish,.152,.965),.082+.053*grime+.021*planet_weather.x+.84*blur,water);
	s.film = film;
	s.water = water;
	return s;
}

// Windrows collect in sheltered places. Integrate the cutout in the opaque
// ground pass to keep moving edges stable and avoid a decal per block.
void drift_leaves(inout Paving scan, vec2 p, float bank, float close) {
	vec2 uv = p*.314+vec2(2.12,.29);
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float cluster = vnoise2(p*1.52)*.41+vnoise2(p*.52)*.33+vnoise2(p*5.84)*.26+bank*.217;
	float patch = smoothstep(.61,.781,cluster)*close;
	if(patch>.002){
		float shape = textureGrad(litter_cut,uv,dx,dy).r;
		float under = textureGrad(litter_cut,uv+vec2(.004,.002),dx,dy).r;
		float leaf = shape*patch;
		vec3 colour = textureGrad(litter,uv,dx,dy).rgb*vec3(.36,.47,.58)*(1.-.39*scan.film);
		colour = mix(colour,vec3(dot(colour,vec3(.28,.57,.15))),.29);
		vec2 crease = textureGrad(litter_n,uv,dx,dy).xy*2.-1.;
		scan.colour = mix(scan.colour*(1.-under*.45*patch),colour,leaf);
		scan.rough = mix(scan.rough,.512-.24*scan.film,leaf);
		scan.slope = mix(scan.slope,crease*vec2(.68,-.68),leaf);
		scan.film *= 1.-leaf;
		scan.water *= 1.-leaf;
	}
}

#include "res://shaders/water_field.gdshaderinc"
