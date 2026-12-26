// One instance per tenement. The local bay grid also locates the projecting
// stone sills, iron balconies, hanging signs and shop doors built in streets.gd.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_room.gdshaderinc"

uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying flat vec2 span;
varying flat float side;
varying flat float seed;
varying flat int style;
varying flat vec3 right;
varying flat vec3 up;
varying vec2 metres;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	style = int(round(COLOR.a * 16.));
	bool x_wall = abs(NORMAL.x) > .5;
	side = 1. - abs(NORMAL.y);
	span = vec2(x_wall ? size.z : size.x, side > .5 ? size.y : size.z);
	right = x_wall ? -normalize(MODELVIEW_MATRIX[2].xyz)*NORMAL.x : normalize(MODELVIEW_MATRIX[0].xyz)*NORMAL.z;
	up = normalize(MODELVIEW_MATRIX[1].xyz);
	seed = hash13(size + NORMAL*1.28 + COLOR.rgb*73.)*371.;
	metres = (vec2(x_wall ? -VERTEX.z*NORMAL.x : VERTEX.x*(NORMAL.z+NORMAL.y),
		side > .5 ? VERTEX.y : VERTEX.z) + .5)*span;
	// Taper roof boxes to a mansard, or steep hipped roof. Retain flat
	// end faces on factory sheds and give the sloping sides true normals.
	if (style >= 8) {
		vec2 inset = min(size.xz*.42,vec2(size.y * (style == 9 ? 1.14 : .63)));
		if (style == 10) inset = vec2(.14,size.z*.48);
		if (VERTEX.y > 0.) VERTEX.xz *= 1.-2.*inset/size.xz;
		if (side > .5) {
			float run = x_wall ? inset.x : inset.y;
			NORMAL.y = run/(x_wall ? size.x : size.z);
			metres.y *= length(vec2(size.y,run))/size.y;
		}
	}
}

float cover(float d, float px) {
	return 1.-smoothstep(-px,px,d);
}

void fragment() {
	float px = max(.001,max(fwidth(metres).x,fwidth(metres).y)*.59);
	float near = 1.-smoothstep(.025,.126,px);
	float mid = 1.-smoothstep(.14,.48,px);
	vec3 ink = COLOR.rgb;
	vec3 light = vec3(0.);
	float rough = .82;
	float metal = .0;
	float h = .0;
	float grit = texture(grime,metres*.234+fract(seed)).r;
	if (style >= 8 || side < .5) {
		vec2 tile = metres*vec2(3.44,4.1);
		tile.x += floor(tile.y)*.5;
		vec2 seam = abs(fract(tile)-.5);
		float joint = max(smoothstep(.45,.5,seam.x),smoothstep(.4,.49,seam.y));
		float soot = vnoise2(metres*vec2(.5,.21)+seed);
		ink *= .47+grit*1.4+soot*.35+near*(hash12(floor(tile))*.23-.39*joint);
		rough = .28+grit;
		metal = .22;
		h = near*(fract(tile.y)*.008-.004*joint);
	} else {
		vec2 n = round(span / vec2(3.25,4.));
		vec2 bay = span / max(n,vec2(1.));
		vec2 unit = metres/bay;
		vec2 id = floor(unit);
		vec2 q = fract(unit)*bay;
		vec2 p = vec2(abs(q.x-bay.x*.5),q.y);
		vec2 room = hash22(id+seed);
		bool shop = id.y < .5;
		bool mill = style == 1;
		bool lancet = style == 3;
		bool cut_stone = style == 2 || style == 3;
		float corner = min(metres.x,span.x-metres.x);
		vec3 stone = vec3(.252,.197,.136);
		vec3 dark = vec3(.022,.025,.023);
		vec2 block = metres * (cut_stone ? vec2(1.12,2.58) : vec2(3.8,10.6));
		block.x += floor(block.y)*.5;
		vec2 j = abs(fract(block)-.5);
		float joint = max(smoothstep(.47,.5,j.x),smoothstep(.437,.5,j.y));
		float stain = .5;
		float soot = .5;
		if (mid > .001) {
			stain = vnoise2(metres*vec2(4.31,.31)+seed);
			soot = vnoise2(metres*vec2(.33,.26)+seed);
		}
		ink *= .47+.32*stain+1.71*grit+near*(.4*hash12(floor(block))-.2);
		ink = mix(ink,vec3(.133,.122,.104),joint*near*.58);
		h = (grit*.012-.005*joint)*near;
		// Alternating quoins, string courses and the shadow of a cornice.
		float quoin = cover(corner - .32 - mod(floor(metres.y*2.),2.)*.19,px);
		float cut = cover(abs(fract(metres.y*2.)-.5)-.46,px*2.);
		float band = cover(abs(p.y-.27)-.098,px);
		float trim = max(quoin*(.43+.57*cut),band);
		ink = mix(ink,stone*(.56+.45*stain+.72*grit),trim*.84);
		h += trim*near*.026;
		ink *= .6+.4*smoothstep(.01,.56,span.y-metres.y);
		ink *= .54+.46*smoothstep(.13,1.23,metres.y);

		// Window head, sill and arch stones, all measured in metres.
		float radius = bay.x*(shop ? .382 : (mill ? .325 : .249));
		float sill = shop ? .49 : .79;
		float spring = shop ? 3.14 : (lancet ? 2.27 : 2.59);
		float crown = length(vec2(p.x, max(0.,p.y-spring)))-radius;
		if (lancet) crown = length(vec2(p.x+radius*.59,max(0.,p.y-spring)))-radius*1.59;
		if (shop) crown = max(p.x-radius,p.y-spring);
		float dist = max(sill-p.y,crown);
		float pane = cover(dist,px);
		float surround = cover(dist-(mill ? .13 : .18),px);
		float outer = cover(dist-.222,px);
		float key = cover(abs(p.x-.01)-.12,px)*cover(spring-p.y,px)*cover(crown-.289,px);
		ink *= 1.-outer*.65;
		float stone_cut = fract(atan(p.y-spring,p.x+.001)*5.);
		float voussoir = smoothstep(.9,.98,stone_cut)*step(spring,p.y)*near;
		ink = mix(ink,stone*(.93+grit-.43*voussoir)*(mill ? .55 : .84),max(surround,key));
		ink = mix(ink,dark,cover(dist-.069,px));
		h += (.04*surround-.08*pane+.022*key)*near;
		// Window muntins and a transom. Fade fine bars into the glass.
		float vertical = cover(p.x-.035,px);
		float horizontal = cover(abs(q.y-(shop ? 2.48 : 1.88))-.047,px);
		float sash = max(vertical,horizontal);
		float lattice = max(cover(abs(p.x-radius*.53)-.019,px),
			cover(abs(fract((p.y-.16)*1.82)-.5)-.035,px*1.82));
		sash = max(sash*mid,lattice*near*.84);
		float glass = pane*(1.-sash);
		float on = shop ? .91 : smoothstep(.5,.79,room.x);
		vec3 lamp = mix(vec3(1.,.33,.071),vec3(1.,.65,.31),room.y);
		if (style == 2) lamp = mix(lamp,vec3(.48,.88,.72),.41);
		float shade = .45+.55*smoothstep(.15,.35,-dist);
		vec3 interior = lamp*(.39+.18*room.y)*(.46+.54*q.y/bay.y);
		if (near > .0 && pane > .0) {
			vec3 ray = vec3(-dot(VIEW,right),-dot(VIEW,up),max(.02,dot(VIEW,NORMAL)));
			vec3 trace;
			if (shop) trace = shop_view(q,vec3(bay,3.8),ray,room.y*87.,COLOR.rgb)*lamp;
			else trace = room_view(q,vec3(bay,4.1),ray,room.y*133.,lamp,vec3(.75,.58,.34));
			interior = mix(interior,trace,near*.8);
		}
		float gleam = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
		float silk = (1.-smoothstep(.05,.13,radius-p.x))*near;
		// Rain dragged ash gathers below projecting stonework and at the eaves.
		float streak = smoothstep(.16,.97,.46*soot+.54*stain);
		float darken = .94-.54*streak;
		darken *= 1.-.48*(1.-smoothstep(0.,1.85,span.y-metres.y))*stain;
		darken *= 1.-.41*(1.-smoothstep(.11,2.52,metres.y))*soot;
		ink *= mix(1.,darken,mid);
		ink = mix(ink,vec3(.017,.029,.037)+vec3(.1,.09,.062)*silk,pane);
		ink = mix(ink,dark,pane*sash);
		light = (on*interior*shade*(.7+.54*room.y)+vec3(.044,.062,.069)*(.3+gleam))*glass;
		rough = mix(rough,.18,pane);
		metal = .23*glass;
		h += pane*sash*.023*near;
		float blur = smoothstep(.58,1.86,px);
		light = mix(light,vec3(.033,.017,.006),blur);
		ink = mix(ink,COLOR.rgb*.77,blur);
	}
	NORMAL = bump_dd(VERTEX,NORMAL,h,.82);
	ALBEDO = ink;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = light;
}
