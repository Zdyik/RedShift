shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"

varying flat int finish;
uniform bool photo = false;
uniform float lamplight = 0.;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 paint;
varying vec3 local;
varying vec3 axis;

void vertex() {
	finish = int(COLOR.a*255. + .5);
	paint = pow(COLOR.rgb,vec3(2.2));
	local = VERTEX;
	axis = NORMAL;
}

float band(float d, float span, float pixel) {
	return 1. - smoothstep(span,span + pixel,d);
}

void fragment() {
	vec3 c = paint;
	float relief = 0.;
	float rough = .76;
	float metal = 0.;
	vec3 glow = vec3(0.);
	vec2 p = abs(axis.y)>.73 ? local.xz : (abs(axis.x)>.61 ? local.zy : local.xy);
	float pixel = clamp(length(fwidth(p)),.001,.11);
	float fine = 1.-smoothstep(.018,.082,pixel);
	float grain = vnoise2(p*32.);
	float cloud = fbm2(p*1.73,3);
	if (finish <= 4) {
		c *= .69 + .34*cloud + .25*grain;
		relief = .006*grain + .013*cloud;
		float wash = smoothstep(-.69,1.48,-local.y-1.97 + cloud*.85);
		c *= mix(vec3(1.),vec3(.38,.49,.43),wash);
		if (finish <= 1) {
			vec2 size = finish==0 ? vec2(1.2,.67) : vec2(1.5,.52);
			vec2 cell = p/size;
			cell.x += mod(floor(cell.y),2.)*.5;
			vec2 edge = (.5-abs(fract(cell)-.5))*size;
			float seam = band(min(edge.x,edge.y),.004+.006*grain,pixel*.57)*fine;
			float shade = hash12(floor(cell));
			c *= .82 + .32*shade - .45*seam;
			relief -= seam*.014;
			if (finish == 0) {
				// Twin stone borders with a repeating incised thunder pattern.
				float x = abs(local.x);
				float lane = abs(x-4.64);
				vec2 m = abs(vec2(lane,mod(local.z+.23,.46)-.23));
				float trim = max(band(abs(lane-.26),.023,pixel),band(abs(lane-.35),.015,pixel));
				float curl = band(abs(max(m.x,m.y)-.16),.018,pixel);
				float motif = max(trim,max(curl,band(m.x+m.y,.077,pixel)))*fine;
				c = mix(c,vec3(.144,.156,.141),motif*.76);
				relief -= motif*.018;
				c *= 1.-.32*smoothstep(5.45,6.06,x);
			}
		} else if (finish==3) {
			c *= .89 + .14*smoothstep(.32,.53,cloud);
		}
	} else if (finish==5) {
		c *= .93+.15*grain;
		rough = .39;
	} else if (finish==6 || finish==7) {
		c *= .72+.46*cloud;
		metal = .72;
		rough = .32;
	} else if (finish==8) {
		float rib = 1.-.37*pow(.5+.5*cos(local.y*114.),5.)*fine;
		glow = (c+vec3(.15,.059,.005))*2.18*rib;
		rough = .54;
	} else {
		c *= .78+.29*grain;
	}
	NORMAL = bump_dd(VERTEX,NORMAL,relief,fine);
	if (photo) {
		if (finish <= 4) {
			vec2 chart = p*.223;
			vec3 aggregate = texture(stone,chart).rgb;
			float patina = smoothstep(.27,.82,cloud*.57+vnoise2(p*.155)*.43);
			c *= (.31+2.48*aggregate)*(.57+.59*patina);
			c = mix(c,vec3(.027,.041,.02),.54*(1.-smoothstep(-3.9,-2.65,local.y+.69*cloud)));
			vec2 pores = texture(stone_normal,chart).rg*2.-1.;
			NORMAL = normalize(NORMAL+vec3(pores*.49,0.));
		}
		glow *= lamplight;
	}
	ALBEDO = c;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = glow;
}
