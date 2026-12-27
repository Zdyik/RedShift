shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/wear.gdshaderinc"
#include "res://worlds/jing/workshop.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D cut_sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D lime_face : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D clay_face : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D weathering : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float lamplight : hint_range(0.,1.) = 0.;
uniform bool photo = false;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D timber_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D timber_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hardwood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dressed : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dressed_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D plaster : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rubble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rubble_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rubble_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_paper : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_lamps : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_panels : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_beams : source_color, repeat_disable, filter_linear_mipmap_anisotropic;

// Colour contains the paint recipe in sRGB. The spare byte indexes the
// finish and LOD, so lanterns, tile, masonry and lattice share one surface.
varying flat int finish;
varying flat int detail;
varying flat float seed;
varying flat vec2 span;
varying vec3 paint;
varying vec3 local;
varying vec3 axis;
varying vec4 cuts;

void vertex() {
	int code = int(COLOR.a * 255.0 + 0.5);
	finish = code % 32;
	detail = (code / 32) % 4;
	paint = pow(COLOR.rgb,vec3(2.2));
	local = VERTEX;
	axis = NORMAL;
	cuts = CUSTOM0;
	span = abs(UV);
	if (finish==9 && detail==0 && photo) {
		// The sign separates paired knockers from studded gate leaves.
		float board = round(UV.x*.125);
		UV.x -= 8.*board;
		span = vec2(fract(abs(board)*.618034),sign(board));
	}
	// Stay constant over 512 metre floating-origin shifts.
	vec2 plot = mod(round(MODEL_MATRIX[3].xz * 4.0),2048.0);
	seed = hash12(plot);
	if (finish==15 && photo) {
		float mould = round(UV.x*.25);
		UV.x -= mould*4.;
		span.x = mod(mould+floor(seed*3.),3.);
	}
	if (finish==10 && detail==0 && photo) {
		float strip = floor((UV.x+.25)*.5);
		UV.x -= strip*2.;
		span.x = mod(strip+floor(seed*3.),3.);
	}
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

// Project a complete artwork onto one wood or paper face. Derivatives
// stay in the same cell when a distant sample reaches the painted edge.
vec3 artwork(sampler2D src, vec2 tile, vec2 grid, vec2 uv) {
	vec2 pt = uv/grid;
	vec2 edge = min(.145/grid,2.5/vec2(textureSize(src,0))+fwidth(pt)*1.25);
	return textureGrad(src,tile/grid+clamp(pt,edge,1./grid-edge),dFdx(pt),dFdy(pt)).rgb;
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
	float nearest = outer_cut(cuts);
	float inside = inner_cut(cuts);
	float hand = 1.-smoothstep(14.,62.,-VERTEX.z);
	float rim = hand*(1.-smoothstep(.0009,.017+edge,nearest));
	if (detail < 2) {
		vec2 chart = abs(axis.y)>0.80 ? local.xz : (abs(axis.x)>0.7 ? local.zy : local.xy);
		float chips = 0.5;
		if (detail == 0 && !photo) {
			chips = vnoise2(chart * 19.0 + 17.0 * seed);
			float stain = vnoise2(chart * 1.17);
			float pit_mask = texture(weathering,chart * 0.38+vec2(seed,0.0)).r;
			base *= 0.39 + 0.16*chips + 0.29*stain + 2.28*pit_mask;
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
				// A trowelled lime skin spans the wall continuously, including
				// panels assembled from multiple pieces beside the windows.
				vec3 lime = workshop_sample(lime_face,wall*vec2(.275,-.312));
				float lime_depth = dot(lime,vec3(.28,.61,.11));
				base *= 1.+.57*lime+.53*lime_depth;
				rough = clamp(rough-.16*lime_depth,.58,.98);
				relief = .0031*lime_depth*fine;
				if (detail==0) {
					// Rain running under a ledge carries soot down; rising damp
					// breaks the limewash in irregular patches from the foot.
					float runs = vnoise2(wall*vec2(6.2,.61)+soot*.42);
					float rain = smoothstep(.44,.86,runs+streak*.21);
					float tide = vnoise2(wall*vec2(1.42,1.83))+.43*runs+.67*chalk.g;
					float damp = 1.-smoothstep(.06,1.14,local.y-1.42*tide+.73);
					float damaged = smoothstep(.93,1.12,tide+.44*damp-.15);
					float grit = texture(stone,wall*.65).g;
					base *= 1.-rain*(.11+.34*drip+.28*damp);
					base *= mix(vec3(1.),vec3(.41,.46,.31),damp);
					base = mix(base,base*vec3(.83,.735,.57)*(.54+1.73*grit),damaged);
					relief -= .007*damaged*fine;
					occlusion *= 1.-damp*.22;
					// A lime skin wears through to an uneven mineral base, then
					// the deeper pits show parts of the original brick course.
					vec2 patch_uv = (chart*vec2(1.,-1.)+vec2(5.7,2.1)*seed)*.326;
					float depth = texture(spall,patch_uv).r;
					vec2 arm = texture(spall_arm,patch_uv).rg;
					float rain_band = smoothstep(.26,.79,rain*.46+damp*.62+.23*soot+.23*drip);
					float breakage = smoothstep(.10,.26,(1.-arm.x)+(.822-depth)*2.5+rain_band*.21);
					float lost = breakage*hand*(.25+.73*rain_band);
					vec3 chip = texture(spall_color,patch_uv).rgb;
					base *= mix(vec3(1.),vec3(.56)+chip*1.23,.64*hand);
					base = mix(base,chip*vec3(.56,.61,.58)*(.67+.31*arm.x),lost);
					slope += (texture(spall_n,patch_uv).xy*2.-1.)*vec2(1.,-1.)*hand*(.35+.81*lost);
					relief += hand*((depth-.82)*.035-.003*lost);
					occlusion *= mix(1.,arm.x,.73*hand);
					rough = mix(rough,arm.y,lost);
				}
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
				bool standing = finish==3 || finish==9 || (finish==2 && span.y>span.x);
				map_uv = (standing ? wall : wall.yx)*vec2(.48,.36);
				if (finish==9 && detail==0) map_uv += vec2(.24,1.27)*span.x;
				if (finish==12) map_uv = UV*vec2(.54,.32);
				vec3 grain = texture(timber,map_uv).rgb;
				float bare = smoothstep(.055,.151,grain.g);
				base *= (.56+6.6*grain.g);
				if (finish==3 || finish==9) base = mix(base,grain*1.14,.42*bare);
				slope = (texture(timber_n,map_uv).xy*2.-1.)*.6;
				rough = mix(.41,.88,texture(timber_r,map_uv).r);
				vec2 sawn_face = standing ? wall.yx : wall;
				if (finish==9 && detail==0) sawn_face += vec2(4.79,1.61)*span.x;
				if (finish==12) sawn_face = UV.yx+vec2(2.86,1.41)*seed;
				fir_cut(sawn_face,(finish==11 ? .28 : .57)+.27*hand,base,rough,relief);
				if (detail==0 && finish!=12) {
					vec2 fibre = standing ? wall.yx : wall;
					vec2 paint_uv = fibre*vec2(.61,.87)+vec2(.39,.14)*seed;
					if (finish==9) paint_uv += vec2(1.17,.13)*span.x;
					vec3 patina = texture(flaked_wood,paint_uv).rgb;
					float bare_wood = 1.-texture(flake,paint_uv).r;
					float score = texture(scoring,wall*.74).r;
					float clouds = vnoise2(wall*vec2(1.89,1.06)+patina.r*.48);
					float check = vnoise2(fibre*vec2(3.8,23.4)+seed*3.);
					vec3 mark = vec3(0.);
					if (finish==9 && span.y>0.)
						mark = knocker_wear(UV,check-.39);
					float stress = .23*seed+.29*splash+rim*.57+mark.y*.47+score*.51;
					float exposure = smoothstep(.68,1.02,clouds*.63+check*.39+stress);
					float split = smoothstep(.13,.65,bare_wood+.12*score);
					float eroded = clamp((exposure*split+.92*mark.x+.28*rim*check)*hand,0.,1.);
					// Chips reveal the unvarnished cut. Clean contact patches
					// become glossier, in contrast to the exposed dry fibres.
					vec3 raw = mix(grain*vec3(1.4,1.,.76),patina*vec3(1.44,1.34,1.28),.67);
					base *= mix(1.,.65+.47*clouds+.12*check,hand);
					base = mix(base,raw+vec3(.044,.026,.009),eroded);
					base *= 1.-hand*(.39*mark.z+.22*mark.y+.18*score);
					rough = mix(rough,.86,eroded);
					rough = mix(rough,.315,hand*mark.y);
					vec2 curl = texture(flake_n,paint_uv).xy*2.-1.;
					slope += curl.yx*(.19+.86*eroded)*hand;
					relief -= (.0019*eroded+.00076*score+.0026*mark.x)*hand;
					if (hand>0. && (finish==2 || finish==3 || finish==9 || finish==13)) {
						// A second, board-scale grain runs with the fibres. Less of
						// the open pores show through undisturbed lacquer.
						float board = finish==9 ? span.x : .0;
						vec2 pores_uv = fibre*vec2(.67,1.42)+vec2(.47,1.23)*board;
						float pores = texture(hardwood,pores_uv).r;
						float ray = clamp((pores-.088)*7.6,-.44,.42);
						float grain_read = hand*(.69+.25*eroded+.12*check);
						base *= 1.+ray*grain_read;
						relief += .00135*ray*grain_read;
						rough = clamp(rough-.24*ray*grain_read,.26,.95);
						if (finish==9 && cuts.w<.59 && cuts.y<.59 && min(cuts.y,cuts.w)>=0.) {
							// The face has two real mitres. A previous crossbar left
							// a plugged nail hole and a tapered split along the grain.
							vec2 old_pin = hash22(vec2(board,seed));
							vec2 q = vec2((cuts.w-cuts.y)*.5-.092*(old_pin.x-.5),
									UV.y-.371+.025*(old_pin.y-.5));
							float size = .007+.005*old_pin.y;
							float radius = length(q*vec2(.93,1.03));
							float recess = seam(radius,size,footprint);
							float halo = seam(abs(radius-size),.0015,footprint);
							float tip = abs(q.y)/(.056+.21*old_pin.x);
							float gap = abs(q.x+.005*sin(q.y*39.)+.004*ray+.034*q.y);
							float hairline = seam(gap,.0016,footprint)*(1.-smoothstep(.11,1.,tip));
							float keep = hand*(1.-smoothstep(.004,.017,footprint))*step(.36,old_pin.y);
							base *= 1.-keep*(.31*recess+.26*halo+.31*hairline);
							relief -= keep*(.0027*recess+.0014*hairline);
						}
					}
				}
			}
		}
		if (finish == 20) {
			float row = UV.y*66.;
			float thread = abs(abs(UV.x/span.x)-.71)*span.x;
			float tie = seam(thread,.009,edge);
			float reed = .58+.39*sin(fract(row)*3.14159)+.17*hash12(vec2(floor(row),seed));
			float read = 1.-smoothstep(.26,.91,fwidth(row));
			base *= mix(.81,reed,read)*(1.-.74*tie)*(.83+.25*seed);
			relief = reed*.003*read+tie*.003;
			rough = .89;
		} else if (finish == 17) {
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
			if (photo && detail==0 && hand>0.) {
				// Dressed stone still shows the mineral bed. The upward face
				// loses lichen and pick marks where shoes repeatedly pass.
				vec2 bed = chart*vec2(.81,.93)+vec2(seed,1.74*seed);
				vec3 rock = texture(dressed,bed).rgb;
				vec2 relief_xy = texture(dressed_n,bed).xy*2.-1.;
				float mineral = dot(rock,vec3(.43,.46,.11));
				float foot = smoothstep(.53,.97,axis.y)*(1.-smoothstep(.4,1.9,abs(local.x)));
				float patch = smoothstep(.009,.124,rock.g-rock.b);
				float moss = patch*(1.-foot)*(.19+.42*rim);
				float matrix = clamp((mineral-.152)*2.62,-.36,.32);
				base *= 1.+hand*(matrix*(.89-.25*foot)-.089);
				base *= mix(vec3(1.),vec3(.64,.69,.42),moss*hand);
				slope += relief_xy*(.58-.31*foot)*hand;
				// The mason dresses a narrow border first. Each hammer
				// blow cuts a short groove, becoming faint on worn treads.
				vec2 blow = vec2(chart.x+.31*chart.y,chart.y)*vec2(75.,23.);
				blow.x += 1.43*hash12(vec2(floor(blow.y),seed));
				float strike = 1.-smoothstep(.02,.19,abs(fract(blow.x+.14*matrix)-.5));
				strike *= smoothstep(.0,.23,.5-abs(fract(blow.y)-.5));
				strike *= smoothstep(.25,.86,hash12(floor(blow)+seed))*(1.-foot*.84);
				strike *= hand*(1.-smoothstep(.0025,.009,footprint));
				base *= 1.-.23*strike;
				relief += .0026*matrix*hand-.00137*strike;
				rough = clamp(rough+hand*(moss*.09-.227*foot)-.1*matrix,.52,.95);
			}
		} else if (finish == 16) {
			map_uv = chart*1.23+seed;
			float patina = texture(plaster,map_uv).g;
			base *= .56+1.32*patina;
			metal = .69;
			rough = .33+patina*.56;
			slope = (texture(plaster_n,map_uv).xy*2.-1.)*.51;
		} else if (finish == 15) {
			vec2 face_uv = .5+UV*vec2(.485,-.485);
			vec3 stamp = patina_face(cut_sheet,span.x,face_uv,footprint*.485);
			float depth = dot(stamp,vec3(.26,.63,.11));
			float edge_dust = smoothstep(.86,1.03,length(UV));
			base = mix(base,stamp*.81,.74)*(1.-.24*edge_dust);
			rough = clamp(.76+.097*edge_dust-.48*depth,.42,.94);
			relief = .0062*depth-.0018*edge_dust;
		} else if (finish == 19 && span.y<=1.08) {
			// Carved abaci, shutter skirts and balcony panels. Measure
			// the footprint before splitting a long rail into square cuts.
			vec2 extent = max(span,vec2(.001));
			float count = clamp(round(span.x/extent.y),1.,24.);
			vec2 panel = (UV/extent*vec2(.5,-.5)+.5)*vec2(count,1.);
			float width = max(length(dFdx(panel)),length(dFdy(panel)));
			float bay = clamp(floor(panel.x),0.,count-1.);
			float pattern = 3.+mod(bay+floor(seed*3.)+round(span.x*11.),3.);
			vec2 face_uv = panel-vec2(bay,0.);
			vec3 carving = patina_face(cut_sheet,pattern,face_uv,width);
			float chisel = dot(carving,vec3(.39,.48,.13));
			float raised = smoothstep(.024,.23,chisel);
			float frame = smoothstep(.42,.492,max(abs(face_uv.x-.5),abs(face_uv.y-.5)));
			float resolve = 1.-smoothstep(.105,.31,width);
			base = mix(base*.74,carving*(.84+.19*seed),.81*resolve);
			base *= 1.-.22*frame*resolve;
			rough = .72-.26*raised;
			relief = (.0043*raised-.002*frame)*resolve;
		} else if (finish == 19) {
			// The two large gate pier slabs are still cut from stone.
			vec2 p = UV/max(span,vec2(.021));
			float r = length(p);
			float petal = .465+.176*cos(8.*atan(p.y,p.x+.00001));
			float groove = min(abs(r-petal),min(abs(r-.83),abs(r-.153)));
			float aa = min(.26,fwidth(r));
			float print_mask = 1.-smoothstep(.018,.044+aa,groove);
			float trim_edge = min(abs(max(abs(p.x),abs(p.y))-.92),abs(max(abs(p.x),abs(p.y))-.827));
			print_mask = max(print_mask,1.-smoothstep(.014,.023+aa,trim_edge));
			map_uv = chart*.46+seed;
			base = vec3(.147,.149,.133)*(.47+2.1*texture(stone,map_uv).g)*(.69+.29*print_mask);
			slope = (texture(plaster_n,map_uv).xy*2.-1.)*.72;
			rough = .61;
			relief = print_mask*.01586;
		} else if (finish == 0) {
			// Convex cover tiles, concave pans, and staggered courses.
			vec2 tile = UV * vec2(4.7,3.5);
			vec3 fired = vec3(0.);
			if (photo) {
				fired = workshop_sample(clay_face,UV*vec2(.77,.62)+vec2(6.5,2.8)*seed);
				// Keep crowns aligned to the real drip tiles, but let the
				// overlapping lips wander a few mm along the roof slope.
				tile.y += .021*fired.g+.051*(hash12(vec2(floor(tile.x+.5),seed))-.5);
			}
			float cap = pow(0.5+0.5*cos(6.28318*tile.x),3.0);
			float row = fract(tile.y+0.07*cap);
			float seam_y = smoothstep(0.86,1.0,row);
			float firing = hash12(photo ? floor(tile+vec2(.5,0.))+seed : floor(tile));
			relief = (0.034*cap - 0.009*row)*fine;
			base *= 0.86 + 0.12*firing + (0.37*cap - 0.45*seam_y)*fine;
			rough = 0.42 + firing*0.16;
			if (photo) {
				float pores = dot(fired,vec3(.25,.64,.11));
				float cover = smoothstep(.05,.72,cap);
				base *= (.91+.54*fired+.29*pores)*(1.-.34*seam_y*fine);
				base *= .87+.23*cover*fine+.18*hash12(floor(tile*vec2(1.,.21))+seed);
				rough = clamp(.56+.18*firing-.19*pores,.37,.93);
				occlusion *= 1.-(.27*seam_y+.21*(1.-cap))*fine;
				relief = (.041*cap-.014*row-.012*seam_y+.0026*pores)*fine;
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
				// Each pane belongs to one room. A cell boundary running
				// across a paper screen used to split its light in half.
				vec2 center = local.xz-vec2(axis.z,-axis.x)*UV.x;
				float curtain = hash12(round(center*4.)+round(local.y-UV.y)+seed);
				float lit = lamp*smoothstep(.09,.67,curtain);
				float shaded = 1.-.71*smoothstep(-.72,.86,UV.y/max(span.y,.01));
				float paper = texture(plaster,UV*.82+seed).g;
				base = mix(paint*(.21+.37*curtain)*(.47+paper*1.54)*shaded,vec3(.027,.016,.01),lattice);
				glow = vec3(1.54,.78,.29)*lit*lamplight*(1.-lattice)*shaded;
				rough = .76;
				occlusion *= .66;
				if (detail==0 && hand>0.) {
					// The screen is pasted to the back of the lattice. A narrow
					// overlap darkens the fibres at the side of each paper strip.
					float close = hand*fine;
					float paste = 1.-smoothstep(.020,.039+edge,.229-q.x);
					float fibres = texture(plaster,UV*vec2(2.42,.97)+curtain).g;
					float density = clamp(1.+(fibres-.246)*2.9+(paper-.246)*1.6,.63,1.28);
					vec2 pane = UV/max(span,vec2(.001))*vec2(.5,-.5)+.5;
					float print_id = floor(4.*curtain);
					vec2 tile = vec2(mod(print_id,2.),floor(print_id*.5));
					vec3 sheet = artwork(art_paper,tile,vec2(2.),pane);
					// The wash attenuates transmitted light as well as reflection.
					float ink = clamp((sheet.g-.455)*1.84,-.76,.31);
					density *= 1.+ink*.91;
					float soft = smoothstep(.009,.058,min(min(q.x,q.y),.229-max(q.x,q.y)));
					float shadow = mix(.73,1.,soft)*(1.-.27*paste);
					float lathe = texture(hardwood,(q.x<q.y ? UV.yx : UV)*1.41+seed).r;
					float tint = .39+.62*curtain+.55*shaded;
					vec3 rail = vec3(.062,.031,.015)*(.19+9.5*lathe)*tint;
					vec3 shade = paint*(.21+.37*curtain)*(.47+paper*1.54)*shaded*shadow*density;
					base = mix(base,mix(shade,rail,lattice),close);
					glow *= mix(1.,density*shadow,close);
					relief += close*(.0021*lathe*lattice+.00044*paste);
				}
			}
		} else if (finish == 10) {
			float rib = 1.0-0.21*pow(0.5+0.5*cos(local.y*117.0),3.0)*fine;
			glow = (paint + vec3(.17,.033,.004))*(1.8+3.65*lamplight)*rib;
			base *= rib;
			if (photo) glow = (paint+vec3(.061,.004,.001))*(1.84+1.78*max(.0,dot(NORMAL,VIEW)))*lamplight*rib;
			if (photo && detail==0) {
				float crimp = sin(TAU*UV.x*3.+seed*8.)*.037;
				float fold = abs(fract(UV.y*13.+crimp)-.5);
				float reed = (1.-smoothstep(.017,.089+fwidth(UV.y)*5.,fold))*fine;
				float overlap = 1.-smoothstep(.009,.025,abs(UV.x-.654));
				float soot = smoothstep(.23,.51,abs(UV.y-.5));
				vec2 paper_uv = vec2(UV.x*2.,UV.y)+seed;
				float paper = texture(plaster,paper_uv*1.52).r;
				float faded = smoothstep(.51,.76,vnoise2(paper_uv*5.)+paper*.39);
				float skin = (.74+.76*paper)*(1.-.27*soot-.14*overlap-.31*reed);
				float rib_shadow = abs(fract(UV.x*12.+crimp)-.5);
				float stay = 1.-smoothstep(.023,.07+fwidth(UV.x)*6.,rib_shadow);
				float fibre = texture(plaster,paper_uv*vec2(2.83,1.64)).g;
				skin *= 1.+hand*(clamp((fibre-.246)*1.7,-.18,.17)-.091*stay*fine);
				vec3 print_color = artwork(art_lamps,vec2(0.,span.x),vec2(1.,3.),vec2(UV.x,1.-UV.y));
				float binding = smoothstep(.0,.026,min(UV.x,1.-UV.x));
				vec3 dyes = mix(paint,print_color,binding*.93);
				base = mix(dyes,vec3(.41,.092,.03),faded*.24)*skin;
				glow = (dyes+vec3(.042,.005,.001))*(1.61+1.49*max(.0,dot(NORMAL,VIEW)))
						*lamplight*rib*skin*(1.1-.49*soot);
				rough = .76+.12*soot;
				relief = (.00161*reed+.0006*paper+.00051*overlap+.0013*stay*fine)*hand;
			}
		} else if (finish == 14) {
			if (photo) {
				vec2 face_uv = UV*vec2(1./4.28,-1./1.55)+.5;
				vec3 panel = artwork(art_panels,vec2(0.,floor(seed*3.)),vec2(1.,3.),face_uv);
				float gold = smoothstep(.09,.49,panel.r)*smoothstep(.054,.29,panel.g);
				base = panel*(.78+.54*texture(plaster,UV*.61+seed).g);
				metal = .44*gold;
				relief = .0019*fine*gold;
				rough = .68-.32*gold;
			} else {
				float stamp = min(1.0,seal(UV,edge));
				base = mix(base,vec3(0.91,0.61,0.20),stamp);
				glow = vec3(0.13,0.071,0.022)*stamp;
				metal = 0.48*stamp;
				relief = 0.012*fine*stamp;
				rough = 0.43;
			}
		} else if (finish == 5 || finish == 1) {
			rough = 0.32+chips*0.14;
			metal = finish == 5 ? 0.57 : 0.06;
			if (photo) {
				rough = finish == 5 ? .48 : .67;
				if (finish==5) {
					base *= .72;
					if (detail!=0)
						bronze_skin(chart*1.35+seed,.16,.75,base,rough,metal,relief);
				}
			}
		} else if (finish == 11) {
			if (photo) {
				// A short block takes one piece of scrollwork. Long tie beams
				// carry several panels with alternating cartouches and foliage.
				float aspect = span.x/max(span.y,.001);
				if (aspect>1.6 && abs(axis.y)<.75) {
					vec2 face_uv = UV/max(span,vec2(.001))*vec2(.5,-.5)+.5;
					float count = max(1.,round(aspect/6.6));
					float u = clamp(face_uv.x,0.,.99999)*count;
					float strip = mod(floor(seed*4.)+floor(span.x*3.)+floor(u),4.);
					vec2 pt = vec2(.5+(fract(u)-.5)*min(1.,aspect/4.6),face_uv.y);
					vec2 width = vec2(1.,.25);
					vec2 step_x = dFdx(vec2(u,pt.y)*width);
					vec2 step_y = dFdy(vec2(u,pt.y)*width);
					vec2 inset = min(width*.14,vec2(.0025,.003)+abs(step_x)+abs(step_y));
					vec2 tap = vec2(0.,strip*.25)+clamp(pt*width,inset,width-inset);
					vec3 pigment = textureGrad(art_beams,tap,step_x,step_y).rgb;
					float gold = smoothstep(.11,.47,pigment.r)*smoothstep(.06,.27,pigment.g);
					float age = clamp(.44+base.g*4.3,.49,.98);
					base = mix(base,pigment*(.62+age*.46),.89);
					rough = mix(rough,.41,gold);
					metal = .29*gold;
					relief += .00064*gold*fine;
				}
			} else {
				// The outlines of clouds follow the painted tie beams.
				vec2 p = abs(fract(UV*vec2(1.12,2.32))-0.5);
				float ring = length((p-vec2(0.19,0.05))*vec2(1.88,1.0));
				float curl = min(abs(ring-0.244),abs(ring-0.12));
				float motif = fine*seam(min(curl,abs(p.y-0.405)),0.036,edge*1.82);
				base = mix(base,vec3(0.67,0.43,0.16),motif*0.73);
				metal = motif * 0.38;
				rough = 0.52;
			}
		} else if (finish != 4) {
			vec2 grain_uv = (finish == 3 || finish == 9 || finish == 12) ? UV : UV.yx;
			float grain = vnoise2(grain_uv * vec2(93.0,3.8));
			if (!photo) {
				base *= 1.0+fine*0.28*(grain-0.5);
				rough = 0.56 + 0.13*grain;
			}
			if (finish == 9 && (!photo || detail!=0)) {
				vec2 boss = fract(UV*vec2(3.1,2.86))-0.5;
				float stud = seam(length(boss),0.093,edge*2.86)*fine;
				float board = seam(abs(boss.x+0.5),0.027,edge*3.1)*fine;
				base = mix(base*(1.0-0.61*board),photo ? vec3(.26,.164,.071) : vec3(.89,.54,.14),stud);
				metal = stud*0.72;
				relief = 0.017*stud-0.007*board;
			} else if (finish == 12 || finish == 13) {
				float joist = seam(abs(fract(UV.x*4.7)-0.5),0.14,edge*4.7)*fine;
				base *= 0.74+joist*0.66;
				relief += joist*0.013;
				if (photo && detail==0 && finish==13) {
					// A moulded lower arris catches oblique light. Sections
					// between the rafter seats are held by pairs of bronze pins.
					vec2 q = vec2((fract(UV.x*4.7)-.5)/4.7,abs(UV.y)-.57*span.y);
					float head = seam(length(q),.008,footprint);
					float rebate = seam(abs(abs(UV.y)-span.y+.027),.004,footprint);
					float gilt = head+.32*rebate;
					base = mix(base,vec3(.24,.132,.054),gilt*hand*.69);
					metal = .51*head;
					relief += hand*(.005*head-.003*rebate);
				}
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
			if (finish==1 || finish==15) {
				// Parts of the curved crown share one projection instead of
				// restarting at each facet. End discs have their own face UV.
				vec2 clay_uv = finish==15 ? local.xy*1.82 : vec2(local.x+local.y*.39,local.z+local.y*.72)*1.17;
				vec3 clay = workshop_sample(clay_face,clay_uv+vec2(seed,3.6*seed));
				base *= 1.+.69*clay+.22*clay.g;
				relief += .00176*clay.g*fine;
				rough = clamp(rough-.17*clay.g,.38,.92);
			}
			if (detail==0) {
				// Joining cuts stay dark. Only an exposed shoulder is
				// rounded off. Filter out sub-pixel bevels at a distance.
				float top = .0036+.004*seed;
				float curve = max(0.,1.-nearest/top);
				float dirt = 1.-smoothstep(.002,.042,inside);
				relief -= top*.56*curve*curve*hand;
				base *= 1.-.27*dirt*hand;
				occlusion *= 1.-.46*dirt*hand;
				if (UV2.y>.5 && hand>0.) {
					// UV2 measures the bearing joint, including the projecting
					// post shoes. Dust accumulates beside the polished nose.
					float tread = float(UV2.y<1.5);
					float plane = mix(1.-abs(axis.y),smoothstep(.37,.85,axis.y),tread);
					vec2 q = vec2(local.x,mix(local.y,local.z,tread));
					float deposit = texture(rubble_arm,q*1.83+seed).r;
					float damp = smoothstep(.28,.69,vnoise2(q*vec2(3.7,9.1)+seed)+.37*(1.-deposit));
					float d = UV2.x+.016*(deposit-.75);
					float toe = hand*plane*(1.-smoothstep(.003,.071,d));
					float dust = hand*plane*(1.-smoothstep(.027,.151,d))*(.25+.73*damp);
					float grit = texture(dressed,q*2.21+seed).g;
					float chip = texture(spall,q*3.74+seed).r;
					float flakes = smoothstep(.06,.27,(.83-chip)+.49*(1.-deposit)+grit*.19);
					vec3 soil = mix(vec3(.142,.084,.037),vec3(.039,.046,.015),damp);
					base = mix(base,soil*(.26+grit*2.65+.66*flakes),dust*.89);
					// Mineral streaks originate below the edges of the two
					// iron straps. Narrow tails wash out near the tread.
					float rust_d = abs(abs(UV2.y-3.5+.012*(chip-.72))-.056);
					float rust = (1.-smoothstep(.004,.026,rust_d))*smoothstep(.02,.21,d+.049*(chip-.72));
					base = mix(base,vec3(.155,.054,.016)*(.38+.81*grit),rust*hand*plane*.55);
					// Union with the existing cut masks, avoiding double AO.
					occlusion = min(occlusion,1.-.51*toe);
					rough = mix(rough,mix(.94,.51,damp),dust);
					relief += (.006*grit+.0026*flakes)*dust-.0031*toe;
				}
				if (finish==21) {
					float r = length(UV);
					// UV is the radial plate in metres, continuous through the
					// physical collars and across both leaves of a paired door.
					vec2 disc = .5+UV*vec2(4.03,-4.03);
					vec3 casting = patina_face(cut_sheet,6.+floor(seed*3.),disc,4.03*footprint);
					float high = smoothstep(.018,.26,dot(casting,vec3(.38,.51,.11)));
					float incise = 1.-high;
					float lip = smoothstep(.098,.12,r);
					float polish = clamp(.29+.46*lip-.28*incise,.0,1.);
					map_uv = UV*2.06+vec2(seed,local.x-UV.x);
					cast_metal(map_uv,polish,.28*incise+.19,hand,base,rough,metal,relief);
					base = mix(base,casting*(.79+.38*polish),.74*hand);
					rough = mix(rough,.73-.42*high,.62*hand);
					bronze_skin(map_uv,polish,hand,base,rough,metal,relief);
					relief -= hand*.00276*incise;
					slope = (texture(pits_n,map_uv).xy*2.-1.)*.42;
				} else if (finish==22) {
					// A cold, recessed hinge carries oxide. Fingers brighten the
					// lower half of the pendant, interrupted by small casting pits.
					map_uv = UV*3.6+vec2(seed,local.x*.42+local.z*.39);
					float pit = texture(pits,map_uv).r;
					float grip = smoothstep(-.042,.093,-UV.y+.023*pit);
					float verdigris = smoothstep(-.09,.091,UV.y+.016*pit);
					cast_metal(map_uv,.2+.54*grip,.32*verdigris,hand,base,rough,metal,relief);
					bronze_skin(map_uv,.2+.54*grip,hand,base,rough,metal,relief);
					slope = (texture(pits_n,map_uv).xy*2.-1.)*(.47-.23*grip);
				} else if (finish==5 || finish==16) {
					vec2 brass_uv = local_chart(local,axis)*vec2(1.72,1.32)+seed;
					float scratch = texture(scoring,brass_uv).r;
					float dark = texture(pits,brass_uv*.54).r*.21;
					float corrosion = smoothstep(.38,.78,vnoise2(brass_uv*6.9)+.84*dark);
					float polish = smoothstep(.53,.92,abs(axis.z))*(.24+.47*scratch)+rim*.26;
					if (finish==16 && hand>0.) {
						// Rolled straps pick up small, discontinuous scale pits.
						// The top lip is rubbed smooth by passing feet.
						float scale_pit = clamp((texture(pits,brass_uv*1.63).r-.72)*5.2,.0,1.);
						float rub = smoothstep(.67,.99,axis.y)*(.31+.37*scratch);
						corrosion = mix(corrosion,.47*corrosion+.45*scale_pit,hand);
						polish = min(.93,polish+rub*hand);
						base *= 1.+hand*(.21-.53*scale_pit);
						relief -= .00093*scale_pit*hand;
					}
					corrosion *= 1.-polish;
					vec3 oxide = finish==5 ? vec3(.037,.076,.061) : vec3(.091,.041,.018);
					base = mix(base*(.64+.53*polish),oxide,hand*corrosion*.75);
					base += vec3(.061,.042,.017)*scratch*hand;
					rough = clamp(.49-.29*polish+.31*corrosion,.25,.91);
					metal = mix(.78,.14,corrosion);
					if (finish==5) bronze_skin(brass_uv,polish,hand,base,rough,metal,relief);
					relief += (.00073*corrosion-.00045*scratch)*hand;
					map_uv = brass_uv;
					slope = (texture(pits_n,brass_uv).xy*2.-1.)*.38;
				}
			}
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
			rough = filtered_roughness(rough,NORMAL);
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
