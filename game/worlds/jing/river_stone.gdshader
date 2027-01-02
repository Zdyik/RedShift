shader_type spatial;
render_mode cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://worlds/jing/river_level.gdshaderinc"
#include "res://worlds/jing/bank_film.gdshaderinc"

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
varying vec3 chart;
varying vec3 outward;
varying vec3 shade;
varying vec2 height_m;

void vertex() {
	// Bend each cobble about its own contact plane. All vertices in
	// a closed shell share the same shear, even after an origin shift.
	vec2 key = vec2(INSTANCE_CUSTOM.a,UV.y);
	// See rock_contacts.gd::bend. Keep the walkable surface coincident
	// with the rendered one, even on sheared and sloping cobbles.
	float slot = mod(floor(key.x*65536.)*53.+round(key.y/.171)*37.,64.);
	vec2 jitter = fract((slot*vec2(23.,37.)+vec2(11.,5.))/64.);
	float height = .76+.44*jitter.y;
	vec2 tilt = (jitter-.5)*.43;
	VERTEX.xz += VERTEX.y*tilt;
	VERTEX.y *= height;
	NORMAL.y = (NORMAL.y-dot(tilt,NORMAL.xz))/height;
	vec3 offset = mat3(MODEL_MATRIX)*VERTEX;
	outward = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	chart = offset*vec3(.92,-.92,.92)+vec3(jitter.x,key.x,jitter.y)*8.41;
	height_m = vec2(length(MODEL_MATRIX[1].xyz)*VERTEX.y,MODEL_MATRIX[3].y+offset.y);
	shade = pow(COLOR.rgb,vec3(2.2))*(.76+.4*jitter.y);
}

void fragment() {
	vec3 n = normalize(outward);
	vec3 w = tri_w(n,3.6);
	vec3 scan = texture(stone,chart.zy).rgb*w.x + texture(stone,chart.xz).rgb*w.y
			+ texture(stone,chart.xy).rgb*w.z;
	float luma = dot(scan,vec3(.24,.63,.13));
	float wear = 1.-smoothstep(11.,36.,length(VERTEX));
	float grain = .64;
	vec3 slope = vec3(0.);
	if (wear>0.) {
		vec2 x = texture(pores,chart.zy).rg*2.-1.;
		vec2 y = texture(pores,chart.xz).rg*2.-1.;
		vec2 z = texture(pores,chart.xy).rg*2.-1.;
		slope = vec3(0.,x.y,x.x)*w.x + vec3(y.x,0.,-y.y)*w.y + vec3(z.x,z.y,0.)*w.z;
		grain = mix(grain,texture(grit,chart.zy).r*w.x+texture(grit,chart.xz).r*w.y
				+texture(grit,chart.xy).r*w.z,wear);
	}
	// Capillary stain follows the tilted bed, whereas the waterline is
	// level. Dry inland stones only retain a thin film close to the soil.
	float shore = 1.-smoothstep(.28,2.36,height_m.y);
	float rise = height_m.x+.086*(luma-.14)+.032*(grain-.64);
	float foot = 1.-smoothstep(.003,.069+.063*shore,rise);
	vec2 xz = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
	float gap = height_m.y-level_at(xz,0.);
	vec3 water = dampness(gap,.41*grain+.65*(1.-luma*2.),1.02);
	float wet = max(foot*(.27+.58*shore),water.x);
	vec3 mineral = mix(vec3(luma),scan,.41)*(.57+1.24*shade);
	vec3 oxide = vec3(.096,.068,.038)*(.54+3.67*luma);
	ALBEDO = mix(mineral,oxide,foot*.32)*(1.-.38*wet-.19*water.y-.13*water.z);
	AO = (.51+.49*smoothstep(.021,.146,luma))*(1.-.47*foot);
	AO_LIGHT_AFFECT = .32;
	vec3 detail = slope-n*dot(n,slope);
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*detail*(wear*(.72-.4*water.y)));
	ROUGHNESS = filtered_roughness(clamp(.33+.59*grain-.37*wet-.18*water.y,.116,.96),NORMAL);
	SPECULAR = .27+.07*wet;
	float drowned = 1.-smoothstep(-.71,-.12,gap);
	ALBEDO *= 1.+drowned*(.48+grain*.28);
	ROUGHNESS = mix(ROUGHNESS,.66,drowned);
	SPECULAR = mix(SPECULAR,.086,drowned);
	float px=.59*length(fwidth(chart));
	if(abs(gap)<.67 && wear>.0){
		float soaked, coat;
		vec4 bead=rivulets(chart*vec3(1.,-1.,1.)/.92,n,gap,.24,px,soaked,coat);
		float varnish=wear*max(coat,.56*soaked);
		ALBEDO*=1.-.33*soaked-.14*bead.w+1.81*max(.0,-bead.y);
		vec3 clear=normalize(mat3(VIEW_MATRIX)*(n+bead.xyz*1.64+.062*detail));
		NORMAL=normalize(mix(NORMAL,clear,max(varnish,bead.w)));
		ROUGHNESS=mix(ROUGHNESS,.067+.048*grain,varnish);
		SPECULAR=mix(SPECULAR,.42,varnish);
		CLEARCOAT=varnish*.71;
		CLEARCOAT_ROUGHNESS=.11;
	}
}
