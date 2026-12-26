shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D binder : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cast_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alloy : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world;
varying flat vec4 code;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	code = COLOR;
}

float ribbon(float d,float w,float aa) {
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
float tile(float d,float m) { return mod(d+m*.5,m)-m*.5; }
float hatch(float d,float m,float w,float aa) { return ribbon(tile(d,m),w,aa); }
float disc(float r,float radius,float aa) { return 1.-smoothstep(radius-aa,radius+aa,r); }

// Service covers have two scalloped lifting sockets, a recessed lip,
// circumferential seals and crossed ribs on the cast iron insert.
vec3 iron(vec2 p,float aa) {
	float r = length(p);
	float body = disc(r,.51,aa);
	float rim = ribbon(r-.465,.022,aa)+ribbon(r-.315,.009,aa);
	float lattice = max(hatch(p.x+p.y,.084,.007,aa),hatch(p.x-p.y,.084,.007,aa));
	float studs = hatch(atan(p.y,p.x+.0001)+.137,.523599,.039,aa*2.6)*ribbon(r-.392,.036,aa);
	float socket = disc(length(abs(p)-vec2(.224,.012)),.039,aa);
	float vents = hatch(p.y,.052,.013,aa)*disc(r,.114,aa);
	float metal = .31 + rim*.79 + lattice*disc(r,.302,aa)*.25 + studs*.58;
	metal *= 1.-.85*max(socket,vents);
	return vec3(body,metal,rim+.4*studs);
}

// Grazing reflections continue outside the SSR buffer. Project a pair of
// opposite shopfronts into the road, with lengths set by the view ray.
vec3 window_light(vec3 eye,vec3 at,vec2 ripple,vec3 tint,float speckle){
	vec2 dir = at.xz-eye.xz;
	float w = abs(dir.x) < .001 ? .001 : dir.x;
	float wall = sign(w)*13.82;
	float jump = clamp((wall-at.x)/w,0.,8.);
	float u = at.z+dir.y*jump+ripple.x*(6.+jump*3.);
	float h = max(eye.y-.07,.06)*jump + ripple.y*1.7;
	float line = floor(u/8.);
	float k = hash12(vec2(line,sign(w)));
	vec3 neon = mix(vec3(1.,.056,.071),tint*vec3(.92,1.2,1.6),smoothstep(.15,.57,k));
	neon = mix(neon,vec3(1.24,.49,.1),smoothstep(.73,.87,k));
	float falloff = 1.-smoothstep(1.4,3.95,abs(tile(u,8.)));
	float signband = exp(-abs(h-4.25)*.72);
	float window = exp(-abs(h-1.7)*.92) * (.28+.31*speckle);
	float blade = exp(-abs(tile(u+1.51,8.))*.8)*exp(-abs(h-7.)*.2);
	return neon * (falloff*(signband+window)+.67*blade) * smoothstep(.6,3.,abs(dir.x)) * (1.-smoothstep(6.,8.,jump));
}

void fragment(){
	// Work in the local 192 m street grid, including after a world rebase.
	vec2 p = world.xz;
	vec2 q = mod(p+96.,192.)-96.;
	vec2 v = abs(q);
	bool ns = v.x < v.y;
	float x = min(v.x,v.y), z = max(v.x,v.y);
	float axis = ns ? p.y : p.x;
	float cross_pos = ns ? q.x : q.y;
	float aa = clamp(length(fwidth(p))*.45,.001,.32);
	float fine = 1.-smoothstep(.033,.14,aa);
	float close = 1.-smoothstep(27.,79.,length(VERTEX));
	bool paving = world.y > .01;
	bool plaza = code.a < .68;
	vec2 tc = paving ? p/5. : p/3.2;
	vec3 base;
	vec2 bump;
	float rough;
	if(paving){
		base = texture(cement,tc).rgb;
		bump = texture(stone,tc).xy*2.-1.;
		rough = texture(cast_rough,tc).r;
	} else {
		base = texture(tar,tc).rgb;
		bump = texture(grit,tc).xy*2.-1.;
		rough = texture(binder,tc).r;
	}
	float grit_r = texture(alloy,p*.3).r;
	float cloudy = vnoise2(p*.56)*.69+vnoise2(p*2.21)*.25+vnoise2(p*6.17)*.13;
	float weather = smoothstep(.04,.35,.38*cloudy+.57*base.r+.157*rough-.49*abs(bump.y));
	float water = smoothstep(.52,.71,cloudy+.185*grit_r-.09*rough);
	float cover = plaza ? 0. : smoothstep(10.85,13.6,x);
	float tracks = 0.;
	float metal = 0.;
	float edge = 0.;
	float finish = 0.;
	vec3 glow = vec3(0.);
	if(!paving) {
		float off = .033*sin(axis*.45)+.068*sin(axis*.127);
		float wheel = abs(tile(x-1.88+off,3.46))-.781;
		tracks = ribbon(wheel,.18,.14+aa)*smoothstep(7.,14.,z);
		float skid = hatch(wheel,.081,.018,aa)*tracks*fine;
		base *= (.39+.33*cloudy)*(1.-.36*tracks-.09*skid);
		float yellow = ribbon(x-.144,.047,aa)*step(15.,z);
		float white = ribbon(x-3.57,.064,aa)*step(16.,z)*step(3.4,mod(z,6.));
		white += ribbon(x-7.21,.076,aa)*step(13.5,z);
		white += ribbon(z-14.3,.21,aa)*step(x,7.2);
		white += ribbon(z-11.,1.69,aa)*ribbon(x,6.8,aa)*(1.-hatch(x,.83,.135,aa));
		// Direction chevrons always point along the flow of their own lane.
		float fwd = sign(cross_pos)*(ns ? -1. : 1.);
		vec2 a = vec2(tile(x-1.88,3.46),tile(axis-21.*fwd,48.)*fwd);
		float tip = ribbon(a.y+abs(a.x)*1.42-1.73,.17,aa*1.7)*ribbon(a.x,.73,aa);
		float tail = ribbon(a.x,.115,aa)*ribbon(a.y,1.63,aa);
		white += max(tip,tail)*step(16.,z)*step(x,7.1);
		finish = clamp(white+yellow,0.,1.)*mix(.18,.84,weather)*smoothstep(.13,.49,cloudy+rough*.27);
		base = mix(base,mix(vec3(.75,.819,.835),vec3(1.,.48,.024),yellow),finish);
		float trench = ribbon(x-7.827,.133,aa);
		float grill = trench*hatch(z-8.,12.,1.02,aa);
		float cut = grill*hatch(z,.094,.028,aa);
		float split = max(ribbon(x-7.65,.024,aa),ribbon(x-7.99,.028,aa));
		base *= 1.-.59*trench-.33*cut-.36*split;
		vec3 cap = iron(vec2(x-4.64,tile(z-25.,48.)),aa)*close;
		metal = max(cap.x,grill);
		base = mix(base,vec3(.116,.137,.152)*cap.y*(.64+grit_r),cap.x);
		edge = cap.z*cap.x+grill*.35;
	} else {
		// Paver rows are staggered, with a separately jointed granite kerb.
		vec2 floor_uv = vec2(axis,abs(cross_pos));
		float row = floor(floor_uv.y/.8);
		vec2 joint = abs(vec2(tile(floor_uv.x+mod(row,2.)*.8,1.6),tile(floor_uv.y,.8)));
		float seam = min(joint.x,joint.y);
		float slab = hash12(vec2(floor((floor_uv.x+mod(row,2.)*.8)/1.6),row));
		base *= (.32+.16*cloudy+.155*slab);
		base *= 1.-.71*ribbon(seam,.008,aa)*fine;
		base += .06*ribbon(seam-.018,.004,aa)*fine;
		float kerb = ribbon(x-8.18,.18,aa);
		float border = max(ribbon(x-8.412,.019,aa),ribbon(x-9.25,.03,aa));
		float guide = ribbon(x-9.79,.191,aa)*step(8.,z);
		float stud = hatch(axis,.073,.017,aa)*hatch(x,.071,.021,aa)*guide*fine;
		base = mix(base,vec3(.66,.344,.036),weather*(.58*guide+.83*kerb*step(.9,mod(z+.5,2.))));
		base += .145*stud;
		base *= 1.-.56*border;
		float lamp = min(abs(z-20.),min(abs(z-44.),abs(z-72.)));
		base *= 1.-.74*exp(-2.6*length(vec2(lamp,x-9.)));
		if(plaza){
			vec2 tiles = abs(mod(p,192.)-96.);
			float d = length(tiles);
			float lane = min(tiles.x,tiles.y);
			float track = min(abs(d-25.),abs(d-53.));
			float inlay = max(ribbon(track,.12,aa),ribbon(lane-5.4,.065,aa));
			float pulse = max(ribbon(track-.25,.032,aa),ribbon(lane-5.28,.024,aa));
			base *= mix(vec3(.54,.65,.74),vec3(.94,.93,1.05),smoothstep(.0,.87,abs(tile(lane,7.5))));
			base = mix(base,vec3(.51,.295,.113),inlay*.75);
			metal += inlay*.75;
			glow += code.rgb*pulse*(.21+.55*hatch(axis,1.,.32,aa));
			base *= .54+.46*smoothstep(10.8,14.,max(tiles.x,tiles.y));
		} else {
			base *= 1.-.52*smoothstep(12.4,14.,x);
		}
	}
	float wet = clamp((.28+.7*water+.21*tracks)*(1.-.84*cover),.04,1.);
	wet *= 1.-.47*metal;
	vec2 perturb = bump*mix(.27,.036,wet);
	if(close>.001) {
		vec2 drop = p*1.8;
		vec2 seed = hash22(floor(drop));
		float t = fract(TIME*(.91+.46*seed.x)+seed.y);
		vec2 r = fract(drop)-.5;
		float arc = length(r)-t*.47;
		perturb += .235*wet*close*(1.-cover)*(1.-t)*smoothstep(.32,.75,seed.y)*r*sin(arc*99.)*ribbon(arc,.081,aa);
	}
	vec2 ripple = bump*vec2(.138,.091)+perturb+vec2(cloudy-.5,grit_r-.6)*.24;
	vec3 view_at = vec3(cross_pos,0.,axis);
	vec3 eye = view_at + (ns ? CAMERA_POSITION_WORLD-world : (CAMERA_POSITION_WORLD-world).zyx);
	if(x<13.8 && z>9. && close>.0) {
		vec3 mirror = window_light(eye,view_at,ripple,code.rgb,grit_r);
		glow += mirror * close * (.068+.37*wet) * (.19+.75*cloudy) * (1.-.54*cover);
	}
	float lamp = min(abs(z-20.),min(abs(z-44.),abs(z-72.)));
	glow += vec3(.49,.283,.14)*exp(-lamp*.7-abs(x-6.8)*.69)*wet*.53;
	EMISSION = glow+.044*edge;
	ALBEDO = base*(1.-wet*.41);
	METALLIC = .106+.14*wet+.51*metal;
	ROUGHNESS = clamp(mix(.28+.45*rough,.078+.09*grit_r,wet)+.094*finish-.085*edge,.067,.82);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX*vec4(perturb.x,0.,perturb.y,0.)).xyz);
}
