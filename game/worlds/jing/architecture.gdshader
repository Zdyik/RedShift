shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D weathering : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float lamplight : hint_range(0.,1.) = 0.;
uniform bool photo = false;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D timber_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D timber_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rubble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rubble_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rubble_arm : repeat_enable, filter_linear_mipmap_anisotropic;

// Colour contains the paint recipe in sRGB. The spare byte indexes the
// finish and LOD, so lanterns, tile, masonry and lattice share one surface.
varying flat int finish;
varying flat int detail;
varying flat float seed;
varying flat vec2 span;
varying vec3 paint;
varying vec3 local;
varying vec3 axis;

void vertex() {
	int code = int(COLOR.a * 255.0 + 0.5);
	finish = code % 32;
	detail = (code / 32) % 4;
	paint = pow(COLOR.rgb,vec3(2.2));
	local = VERTEX;
	axis = NORMAL;
	span = abs(UV);
	// Stay constant over 512 metre floating-origin shifts.
	vec2 plot = mod(round(MODEL_MATRIX[3].xz * 4.0),2048.0);
	seed = hash12(plot);
	if (code >= 128) {
		// Nearby houses use similar clay. The individual glaze varies
		// through charcoal, moss green and a few weathered terracotta roofs.
		float fire = hash12(floor(plot / 173.0) + 11.7);
		vec3 ash = vec3(.053,.056,.068) * (.64 + seed*.96);
		vec3 glaze = mix(ash,vec3(.045,.129,.105),smoothstep(.43,.86,fire));
		glaze = mix(glaze,vec3(.184,.067,.034),smoothstep(.81,.97,seed)*.88);
		if (photo) {
			vec3 clay = mix(vec3(.038,.041,.043),vec3(.075,.066,.055),fire);
			paint = mix(paint,clay*(.68+seed*.52),.40);
		} else {
			paint = mix(paint,glaze,finish == 0 ? .64 : .32);
		}
	}
}

float seam(float dist, float width, float filter_width) {
	return 1.0 - smoothstep(width, width + filter_width, dist);
}

// A rosette and mirrored mountain ranges with a stepped brass border.
float seal(vec2 uv, float px) {
	vec2 p = abs(uv);
	float radius = length(p);
	float lotus = 0.345+0.105*cos(8.0*atan(p.y,p.x+0.0001));
	float disc = min(abs(radius-0.526),abs(radius-lotus));
	float ray = seam(disc,0.023,px)+seam(radius,0.134,px);
	vec2 corner = abs(p-vec2(1.875,0.52));
	float trim = min(abs(max(corner.x,corner.y)-0.139),abs(max(p.x-1.38,p.y)-0.666));
	float peak = min(abs(p.x-1.31)*1.1-0.28,abs(p.x-0.94)*1.14-0.143);
	float hills = seam(abs(peak+uv.y),0.038,px)*step(0.67,p.x)*step(p.x,1.84);
	float river = seam(abs(p.y-0.38),0.015,px)*step(0.68,p.x)*step(p.x,1.78);
	float sun = seam(length(vec2(p.x-1.65,uv.y-0.173)),0.09,px);
	return max(seam(trim,0.013,px),max(sun,max(peak<0.32?hills:0.0,max(river,ray))));
}

void fragment() {
	vec3 base = paint * (0.82 + seed * 0.34);
	vec3 glow = vec3(0.0);
	float rough = 0.82;
	float metal = 0.0;
	float relief = 0.0;
	vec2 map_uv = UV;
	vec2 slope = vec2(0.);
	float occlusion = 1.;
	float footprint = max(length(fwidth(UV)),0.00001);
	float fine = 1.0 - smoothstep(0.012,0.105,footprint);
	float edge = min(footprint * 0.65,0.032) + 0.002;
	if (detail < 2) {
		vec2 chart = abs(axis.y)>0.80 ? local.xz : (abs(axis.x)>0.7 ? local.zy : local.xy);
		float chips = 0.5;
		if (detail == 0 && !photo) {
			chips = vnoise2(chart * 19.0 + 17.0 * seed);
			float stain = vnoise2(chart * 1.17);
			float pits = texture(weathering,chart * 0.38+vec2(seed,0.0)).r;
			base *= 0.39 + 0.16*chips + 0.29*stain + 2.28*pits;
			float wet = 1.0 - smoothstep(0.08,1.05,local.y + stain * 0.35);
			base *= 1.0 - wet * vec3(0.45,0.31,0.53);
		}
		if (photo) {
			// Staining follows local gravity. The second, elongated sample leaves
			// rain traces in the plaster at openings and beneath the drip edge.
			vec2 wall = chart + vec2(seed*19.73,seed*3.1);
			float streak = texture(plaster,wall*vec2(.47,.066)).g;
			float soot = texture(plaster,wall*.078).r;
			float splash = 1.-smoothstep(.07,1.12,local.y+.82*streak-.16);
			base *= (0.65+.76*streak+.56*soot)*(1.-splash*vec3(.49,.40,.53));
			occlusion *= 1.-splash*.36;
			if (finish == 4) {
				map_uv = wall*.294;
				vec3 chalk = texture(plaster,map_uv).rgb;
				float grime = smoothstep(.15,.29,streak+.16*soot);
				base *= (.34+2.1*chalk.g)*mix(vec3(.68,.68,.63),vec3(1.),grime);
				float drip = smoothstep(.53,1.,UV.y/max(span.y,.001));
				base *= 1.-drip*(.24+.24*(1.-grime));
				slope = (texture(plaster_n,map_uv).xy*2.-1.)*.52;
				rough = mix(.67,.98,texture(plaster_r,map_uv).r);
			} else if (finish == 6 || finish == 7) {
				// Seven masonry courses per texture. Colour and micro-relief
				// share the wall projection, including corners and gate reveals.
				map_uv = wall*(finish==6 ? vec2(.31,.52) : vec2(.23,.34));
				vec3 mineral = texture(stone,map_uv*1.33).rgb;
				// Mixed aggregate and wash-off beneath the cap. The very dark
				// foot is confined to the damp zone above the paving.
				float wash = texture(plaster,wall*vec2(.92,.088)+seed).g;
				float age = vnoise2(wall*vec2(.91,.57)+wash*.54);
				float salt = smoothstep(.21,.34,wash*.73+age*.17);
				vec3 weather = mix(vec3(.35,.386,.366),vec3(.94,.952,.982),salt);
				base *= (.43+2.18*mineral.g)*weather;
				slope = (texture(stone_n,map_uv).xy*2.-1.)*.82;
				rough = .64+.33*texture(stone_r,map_uv).r;
				occlusion *= clamp(1.14-.53*length(slope),.58,1.);
			} else if (finish == 2 || finish == 3 || finish == 9 || finish == 11 || finish == 12 || finish == 13) {
				bool standing = finish==3 || finish==9;
				map_uv = (standing ? wall : wall.yx)*vec2(.48,.36);
				if (finish==12) map_uv = UV*vec2(.54,.32);
				vec3 grain = texture(timber,map_uv).rgb;
				float bare = smoothstep(.055,.151,grain.g);
				base *= (.56+6.6*grain.g);
				if (finish==3 || finish==9) base = mix(base,grain*1.14,.42*bare);
				slope = (texture(timber_n,map_uv).xy*2.-1.)*.6;
				rough = mix(.41,.88,texture(timber_r,map_uv).r);
			}
		}
		if (finish == 17) {
			// Coarse fieldstone beneath coursed masonry and on the back of
			// steps. Use one scale for colour, occlusion, roughness and relief.
			map_uv = chart*.363+vec2(seed,.41*seed);
			vec3 blocks = texture(rubble,map_uv).rgb;
			vec3 arm = texture(rubble_arm,map_uv).rgb;
			base *= .18+mix(vec3(dot(blocks,vec3(.21,.72,.07))),blocks,.43)*2.74;
			slope = (texture(rubble_n,map_uv).xy*2.-1.)*.81;
			occlusion *= .36+.64*arm.r;
			rough = clamp(arm.g,.51,.97);
		} else if (finish == 18) {
			map_uv = chart*.65+seed;
			base *= .51+1.68*texture(stone,map_uv).g;
			base *= .86+.22*hash12(floor((local.xz+local.y)*.35));
			slope = (texture(plaster_n,map_uv).xy*2.-1.)*.74;
			rough = .78+.12*texture(plaster_r,map_uv).r;
		} else if (finish == 16) {
			map_uv = chart*1.23+seed;
			float patina = texture(plaster,map_uv).g;
			base *= .56+1.32*patina;
			metal = .69;
			rough = .33+patina*.56;
			slope = (texture(plaster_n,map_uv).xy*2.-1.)*.51;
		} else if (finish == 15 || finish == 19) {
			// Incised rosettes on the round ceramic ends and stone reliefs.
			vec2 p = finish==15 ? UV : UV/max(span,vec2(.021));
			float r = length(p);
			float petal = .465+.176*cos(8.*atan(p.y,p.x+.00001));
			float groove = min(abs(r-petal),min(abs(r-.83),abs(r-.153)));
			float aa = min(.26,fwidth(r));
			float print_mask = 1.-smoothstep(.018,.044+aa,groove);
			float radius = finish==15 ? .12 : .61;
			if (finish==19) {
				float trim_edge = min(abs(max(abs(p.x),abs(p.y))-.92),abs(max(abs(p.x),abs(p.y))-.827));
				print_mask = max(print_mask,1.-smoothstep(.014,.023+aa,trim_edge));
				if (span.y>1.08) {
					// The large pier slabs are stone reliefs, with weathering in
					// the incised field and highlights on the raised carving.
					map_uv = chart*.46+seed;
					base = vec3(.147,.149,.133)*(.47+2.1*texture(stone,map_uv).g)*(.69+.29*print_mask);
					slope = (texture(plaster_n,map_uv).xy*2.-1.)*.72;
				} else {
					base = mix(base*vec3(.52,.67,.73),base*.91,print_mask);
				}
			} else {
				base *= .66+.49*print_mask;
			}
			rough = .61;
			relief = print_mask*radius*.026;
		} else if (finish == 0) {
			// Convex cover tiles, concave pans, and staggered courses.
			vec2 tile = UV * vec2(4.7,3.5);
			float cap = pow(0.5+0.5*cos(6.28318*tile.x),3.0);
			float row = fract(tile.y+0.07*cap);
			float seam_y = smoothstep(0.86,1.0,row);
			float firing = hash12(floor(tile));
			relief = (0.034*cap - 0.009*row)*fine;
			base *= 0.86 + 0.12*firing + (0.37*cap - 0.45*seam_y)*fine;
			rough = 0.42 + firing*0.16;
			if (photo) {
				vec2 chart_uv = UV*.36+seed;
				float patina = texture(plaster,chart_uv).g;
				float cover = smoothstep(.05,.72,cap);
				base *= (.5+1.44*patina)*(1.-.34*seam_y*fine);
				base *= .86+.27*cover*fine+.23*hash12(floor(tile*vec2(1.,.21)));
				rough = .49+.24*firing+.13*patina;
				occlusion *= 1.-(.27*seam_y+.21*(1.-cap))*fine;
				relief = (.041*cap-.014*row-.012*seam_y)*fine;
			}
		} else if (finish == 6 || finish == 7) {
			vec2 block = chart * (finish == 6 ? vec2(1.32,3.65) : vec2(0.91,1.98));
			block.x += mod(floor(block.y),2.0)*0.5;
			vec2 q = (0.5-abs(fract(block)-0.5))/vec2(1.32,3.65);
			float mortar = seam(min(q.x,q.y),0.004+0.006*chips,edge);
			float fleck = hash12(floor(block));
			if (!photo) {
				base *= 0.80 + fleck*0.4 - mortar * fine * 0.39;
				relief = (0.006*chips-0.008*mortar)*fine;
			}
		} else if (finish == 8) {
			// Paper lights behind wooden lattice with a diamond in each cell.
			vec2 q = abs(fract(UV*2.18)-0.5)/2.18;
			float post = seam(0.229-max(q.x,q.y),0.018,edge);
			float bars = seam(min(q.x,q.y),0.009,edge);
			float diamond = seam(abs(q.x+q.y-0.13),0.013,edge);
			float lattice = mix(0.51,max(post,max(bars,diamond*step(0.32,seed))),fine);
			float light = mix(0.08,0.98,smoothstep(0.39,0.64,seed));
			base *= (1.0-lattice*0.92)*(0.26+0.58*light);
			float lamp = mix(light, .16 + .84 * light, lamplight);
			glow = paint * lamp * (.4 + 2.61 * lamplight) * (1.0-lattice);
			glow *= mix(vec3(1.), vec3(1.,.73,.54),lamplight);
			relief = lattice * fine * 0.018;
			if (photo) {
				float curtain = hash12(floor(local.xz*.36+.2)+floor(local.y/4.)+seed);
				float lit = lamp*smoothstep(.09,.67,curtain);
				float shaded = 1.-.71*smoothstep(-.72,.86,UV.y/max(span.y,.01));
				float paper = texture(plaster,UV*.82+seed).g;
				base = mix(paint*(.21+.37*curtain)*(.47+paper*1.54)*shaded,vec3(.027,.016,.01),lattice);
				glow = vec3(1.54,.78,.29)*lit*lamplight*(1.-lattice)*shaded;
				rough = .76;
				occlusion *= .66;
			}
		} else if (finish == 10) {
			float rib = 1.0-0.21*pow(0.5+0.5*cos(local.y*117.0),3.0)*fine;
			glow = (paint + vec3(.17,.033,.004))*(1.8+3.65*lamplight)*rib;
			base *= rib;
			if (photo) glow = (paint+vec3(.061,.004,.001))*(1.84+1.78*max(.0,dot(NORMAL,VIEW)))*lamplight*rib;
		} else if (finish == 14) {
			float stamp = min(1.0,seal(UV,edge));
			base = mix(base,vec3(0.91,0.61,0.20),stamp);
			glow = vec3(0.13,0.071,0.022)*stamp;
			if (photo) {
				float tarnish = texture(plaster,UV*.61+seed).g;
				base *= .27+.89*tarnish;
				glow *= lamplight*.26;
			}
			metal = 0.48*stamp;
			relief = 0.012*fine*stamp;
			rough = 0.43;
		} else if (finish == 5 || finish == 1) {
			rough = 0.32+chips*0.14;
			metal = finish == 5 ? 0.57 : 0.06;
			if (photo) rough = finish == 5 ? .48 : .67;
		} else if (finish == 11) {
			// The outlines of clouds follow the painted tie beams.
			vec2 p = abs(fract(UV*vec2(1.12,2.32))-0.5);
			float ring = length((p-vec2(0.19,0.05))*vec2(1.88,1.0));
			float curl = min(abs(ring-0.244),abs(ring-0.12));
			float motif = fine*seam(min(curl,abs(p.y-0.405)),0.036,edge*1.82);
			base = mix(base,vec3(0.67,0.43,0.16),motif*0.73);
			metal = motif * 0.38;
			rough = 0.52;
		} else if (finish != 4) {
			vec2 grain_uv = (finish == 3 || finish == 9 || finish == 12) ? UV : UV.yx;
			float grain = vnoise2(grain_uv * vec2(93.0,3.8));
			if (!photo) {
				base *= 1.0+fine*0.28*(grain-0.5);
				rough = 0.56 + 0.13*grain;
			}
			if (finish == 9) {
				vec2 boss = fract(UV*vec2(3.1,2.86))-0.5;
				float stud = seam(length(boss),0.093,edge*2.86)*fine;
				float board = seam(abs(boss.x+0.5),0.027,edge*3.1)*fine;
				base = mix(base*(1.0-0.61*board),photo ? vec3(.26,.164,.071) : vec3(.89,.54,.14),stud);
				metal = stud*0.72;
				relief = 0.017*stud-0.007*board;
			} else if (finish == 12 || finish == 13) {
				float joist = seam(abs(fract(UV.x*4.7)-0.5),0.14,edge*4.7)*fine;
				base *= 0.74+joist*0.66;
				relief = joist*0.013;
			}
		}
	} else if (finish == 4 && span.y > 1.5) {
		// A distant ward still reads as bays, paper and shaded lintels.
		float bays = max(2.0,round(2.0*span.x/3.15));
		vec2 uv = (UV/span+1.0)*0.5;
		float bay = abs(fract(uv.x*bays)-0.5);
		vec3 beam = vec3(0.127,0.037,0.022);
		vec3 window = vec3(0.102,0.067,0.043)*(0.65+seed);
		base *= 0.71;
		base = mix(base,window,float(uv.y>0.29 && uv.y<0.77 && bay<0.36));
		base = mix(base,beam,float(bay>0.444 || uv.y>0.77 || uv.y<0.12));
		base *= 1.0-0.48*smoothstep(0.44,0.87,uv.y);
		// Distant windows keep the same firing pattern as the close facades.
		float opening = float(uv.y>.29 && uv.y<.77 && bay<.36);
		glow = vec3(1.23,.49,.115) * opening * lamplight * (.21+.79*smoothstep(.39,.64,seed));
	}
	if (photo) {
		if (detail<2) {
			// A projected weathering chart has no stored tangents. Derive its
			// view-space frame from the true face orientation, so rotating an
			// entire house or turning a corner also rotates the micro-relief.
			vec3 dx = dFdx(VERTEX);
			vec3 dy = dFdy(VERTEX);
			vec2 du = dFdx(map_uv);
			vec2 dv = dFdy(map_uv);
			vec3 ax = cross(dy,NORMAL);
			vec3 ay = cross(NORMAL,dx);
			vec3 t = ax*du.x+ay*dv.x;
			vec3 b = ax*du.y+ay*dv.y;
			float scale = inversesqrt(max(max(dot(t,t),dot(b,b)),1.0e-18));
			vec3 detail_n = (t*slope.x-b*slope.y)*scale;
			NORMAL = normalize(bump_dd(VERTEX,NORMAL,relief,.79)+detail_n);
		}
		AO = occlusion;
		AO_LIGHT_AFFECT = .22;
	} else if (detail == 0) {
		NORMAL = bump_dd(VERTEX,NORMAL,relief,1.0);
	}
	ALBEDO = base;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = glow;
}
