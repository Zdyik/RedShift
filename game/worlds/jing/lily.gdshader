shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/river_level.gdshaderinc"
#include "res://worlds/jing/bank_film.gdshaderinc"

varying flat int part;
varying flat float seed;
varying vec3 dye;

void vertex() {
	part = int(COLOR.a*255.+.5);
	seed = INSTANCE_CUSTOM.a;
	dye = pow(COLOR.rgb,vec3(2.2));
	if (part==5) dye *= pow(INSTANCE_CUSTOM.rgb,vec3(2.2));
	float scale = length(MODEL_MATRIX[1].xyz);
	float sway = sin(1.74*TIME+seed*21.);
	// Only the stalk bends in the breeze. Pads have a small lateral
	// drift, with every rim vertex tracking the underlying water.
	VERTEX.xz += vec2(1.,.58)*sway*(.006+.034*max(0.,VERTEX.y));
	vec2 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	float freeboard = VERTEX.y*scale;
	if (part==4) {
		float rim = smoothstep(.76,1.,length(UV));
		freeboard += .004*(seed-.5)-.0025*rim;
	}
	if (all(lessThan(abs(world+river_grid.xy-river_grid.zw),vec2(24.))))
		freeboard += level_at(world,0.);
	VERTEX.y = freeboard/scale;
}

void fragment() {
	vec3 n = dot(NORMAL,VIEW)<0. ? -NORMAL : NORMAL;
	vec3 c = dye;
	float rough = .54;
	float thin = .27;
	float relief = .0;
	vec4 beads = vec4(.0);
	float close = 1.-smoothstep(4.,17.,length(VERTEX));
	if (part==4) {
		float r = length(UV);
		vec2 base = UV+seed*17.;
		float mottling = vnoise2(base*5.4);
		float grain = vnoise2(base*47.);
		float fleck = vnoise2(base*121.);
		float rim = smoothstep(.95,.998,r+.019*(grain-.5));
		// The main veins fan from the petiole. Finer ones fork off
		// toward the edge, rather than converging at the same point.
		float phase = 15.*atan(UV.y,UV.x+.00001)/TAU+.16*mottling+.08*r;
		float sector = abs(fract(phase+.5)-.5);
		float vein = 1.-smoothstep(.003,.022,sector*r);
		float branch = abs(fract(8.*r-1.7*sector+.23*mottling)-.5);
		float rib = (1.-smoothstep(.005,.064,branch))*(1.-smoothstep(.25,.51,sector));
		float veins = (vein+.54*rib)*close;
		float spot = smoothstep(.69,.92,.62*grain+.38*mottling);
		float film = smoothstep(.74,1.,r)*(.38+.62*grain);
		c *= (.72+.43*seed)*(.67+.55*mottling+.18*grain+.095*fleck);
		c *= (.86+.25*r)*(1.-.33*film);
		c += vec3(.037,.051,.01)*veins;
		c = mix(c,vec3(.17,.097,.019),clamp(.46*spot+.45*rim,0.,1.));
		relief = .00048*veins+.00026*grain+.00011*fleck+.00071*mottling;
		rough = .35+.11*grain-.17*film;
		thin = .31+.24*rim-.19*vein;
		// Sparse beads sit in the wax layer. Their highlights come from
		// the curved normal, without a fixed dot painted on the blade.
		vec2 cells=base*5.3;
		beads=deposit(cells,.56*length(fwidth(cells)),.16,.0,1.86);
		beads*=close*(1.-rim)*smoothstep(.18,.64,mottling);
		float cap=sqrt(max(.0,beads.z*beads.z-dot(beads.xy,beads.xy)));
		relief+=.0053*cap;
		rough=mix(rough,.068,beads.z);
		c*=1.-.45*beads.z+1.25*max(.0,beads.y);
	} else if (part==5) {
		float ribs = sin((UV.x-.14*UV.y)*43.);
		c = mix(vec3(.54,.26,.081),c,smoothstep(.05,.73,UV.y));
		c *= (.68+.24*UV.y+.095*ribs);
		relief = .00012*ribs;
		thin = .65;
	}
	NORMAL = bump_dd(VERTEX,n,relief,close);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = .34+.098*beads.z;
	CLEARCOAT=beads.z;
	CLEARCOAT_ROUGHNESS=.07;
	BACKLIGHT = c*vec3(1.,.85,.64)*thin;
}
