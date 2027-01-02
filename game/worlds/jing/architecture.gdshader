shader_type spatial;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "res://worlds/jing/lantern_light.gdshaderinc"
#include "res://shaders/town_front.gdshaderinc"
#include "res://worlds/jing/window_layout.gdshaderinc"
#include "res://worlds/jing/wear.gdshaderinc"
#include "res://worlds/jing/workshop.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D cut_sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D lime_face : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D clay_face : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D weathering : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray town_masonry : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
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
varying flat vec2 window_origin;
varying flat vec2 span;
varying vec3 paint;
varying vec3 local;
varying vec3 axis;
varying vec4 cuts;

#include "res://shaders/horizon_surface.gdshaderinc"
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
	window_origin=vec2(.0);
	if (finish==4 && UV2.y<-.5) {
		int side=abs(NORMAL.z)>.5 ? (NORMAL.z>.0 ? 0 : 2) : (NORMAL.x>.0 ? 1 : 3);
		window_origin=jing_origin(seed,side);
	}
	if (finish==15 && photo) {
		float mould = round(UV.x*.25);
		UV.x -= mould*4.;
		// A negative stamp identifies the hanging lip between two discs.
		span.x = mould<0. ? -1. : mod(mould+floor(seed*3.),3.);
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
			// Old re-roofed courts next to recently fired, darker clay.
			vec3 lime_ash=mix(vec3(.74,.79,.81),vec3(1.09,1.02,.88),fire);
			paint=mix(paint,clay,.58)*lime_ash*(.61+.96*seed);
		} else {
			paint = mix(paint,glaze,finish == 0 ? .64 : .32);
		}
	} else if(finish==0 || finish==1) {
		float quarry=hash12(plot+vec2(7.17,3.13));
		paint*=mix(vec3(.76,.87,.95),vec3(1.25,1.08,.86),quarry);
	}
}

float seam(float dist, float width, float filter_width) {
	return 1.0 - smoothstep(width, width + filter_width, dist);
}

float band_at(float y,float a,float b,float pixel) {
	return clamp((min(y+.5*pixel,b)-max(y-.5*pixel,a))/pixel,0.,1.);
}

// The rolled cap is ((1+cos(t))/2)^3. Its second and third harmonics
// cross Nyquist much earlier than the pitch of the clay rows. Attenuate
// them independently so grazing views keep the lengthwise tile pattern.
float roof_cap(float phase,float cycles_per_pixel) {
	float c = cos(6.2831853*phase);
	vec3 signal = vec3(c,2.*c*c-1.,c*(4.*c*c-3.));
	vec3 weight = 1.-smoothstep(vec3(.16),vec3(.54),cycles_per_pixel*vec3(1.,2.,3.));
	return clamp(.3125+dot(signal*weight,vec3(.46875,.1875,.03125)),0.,1.);
}

// Box integral of the running slope and the 14% overlap at the end of
// each course. An interval may cross a row boundary, even at close range.
vec2 roof_row_integral(float t) {
	float f = fract(t);
	float u = clamp((f-.86)/.14,0.,1.);
	return vec2(.5*(floor(t)+f*f),.07*floor(t)+.14*u*u*u*(1.-.5*u));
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
	vec2 pixel_uv = max(fwidth(UV),vec2(.00001));
	float footprint = length(pixel_uv);
	float fine = 1.0 - smoothstep(0.012,0.105,footprint);
	float edge = min(footprint * 0.65,0.032) + 0.002;
	float nearest = outer_cut(cuts);
	float inside = inner_cut(cuts);
	float hand = 1.-smoothstep(14.,62.,-VERTEX.z);
	float rim = hand*(1.-smoothstep(.0009,.017+edge,nearest));
	SPECULAR = .5;
	if (finish==4 && UV2.y<-.5) {
		float count = round(abs(UV2.x));
		vec2 size = span*2./vec2(count,1.);
		vec2 st = (UV/span*vec2(.5,-.5)+.5)*vec2(count,1.);
		vec2 dx = dFdx(UV)/size*vec2(1.,-1.);
		vec2 dy = dFdy(UV)/size*vec2(1.,-1.);
		vec3 up = normalize(VIEW_MATRIX[1].xyz);
		vec3 right = normalize(cross(up,NORMAL));
		vec3 ray = vec3(-dot(VIEW,right),dot(VIEW,up),dot(VIEW,NORMAL));
		// Pick a complete house once. Rows advance with the same storey
		// register on both sides of the district's LOD boundaries.
		float layer = min(3.,floor(seed*4.));
		float floor_id = -round(UV2.y)-1.;
		vec2 unit = st+window_origin-vec2(0.,floor_id);
		vec2 tilt;
		float pane, resolved;
		vec2 cell = floor(unit);
		int tile=jing_tile(cell);
		bool folded=jing_folded(layer,tile);
		float fitted=detail==0 ? 1.-smoothstep(21.,32.,length(VERTEX)) : 0.;
		// Do not shift a second painted window behind the fitted timber.
		// On the cleaned plates the mask and the colour must share coordinates.
		vec4 gap=jing_gap(layer,tile);
		float parallax=folded || gap.y>.0 ? .0 : .164*(1.-fitted);
		vec4 plate = town_plate(unit,dx,dy,layer,ray,parallax/size,tilt,pane,resolved);
		// There is now an open wooden rail in front of the green silk.
		// Continue the fabric through its old silhouette, including alpha.
		if (layer==3. && fitted>.0 && pane>.0) {
			float hem=fract(unit.y)-.557;
			float replace_rail=smoothstep(-.018,.012,hem)*fitted*pane;
			vec2 silk=vec2(unit.x,floor(unit.y)+.539-.57*hem);
			vec4 curtain=textureGrad(town_fronts,vec3(silk*.25,layer),dx*.25,dy*.25);
			plate=mix(plate,curtain,replace_rail);
			tilt*=1.-replace_rail;
		}
		float dwell = mix(.5,hash12(cell+seed*29.),resolved);
		float open_quarter=0.;
		if (photo && !folded && layer<=2. && fitted>.0 && pane>.0) {
			// Paper spans the back of all four closed lights. The real
			// lattice and its shadow now break up the light in front.
			vec2 pt=(fract(unit)-vec2(.145,.22))/vec2(.71,.47);
			vec2 paper_uv=(vec2(floor(2.*dwell),float(tile%2))+.023+pt*.954)*.5;
			vec3 silk=textureGrad(art_paper,paper_uv,dx*vec2(.67,1.015),dy*vec2(.67,1.015)).rgb;
			float amber=layer==1. ? .72 : (tile==2 || tile==7 || tile==9 || tile==14 ? .44 : .062);
			if(layer==0.){
				// Keep the frosted sheet in the rebate. Only the quarter
				// cleared by the sliding sash exposes the rear room.
				amber=mix(.58,.83,dwell);
				// Unprinted mulberry paper has a light body even where a
				// motif falls in deep shadow. Retain its uneven absorption.
				silk=mix(silk,vec3(.79,.718,.591),.47);
				float slide=jing_slide(tile);
				float middle=.5+.119*slide;
				open_quarter=abs(slide)*band_at(pt.x,middle-.114,middle+.114,max(.0001,abs(dx.x)+abs(dy.x)));
				open_quarter*=band_at(pt.y,.061,.945,max(.0001,abs(dx.y)+abs(dy.y)));
			}
			vec3 back=silk*vec3(1.,.89,.75)*amber;
			float light=smoothstep(.0,.49,min(pt.x,1.-pt.x))*.134+.183;
			plate=mix(plate,vec4(back,light*amber),pane*fitted);
			tilt*=1.-pane*fitted;
		}
		// Retain the existing solid door and threshold. At the last LOD
		// back the opening with shadowed wood instead of a luminous pane.
		float door = .0;
		if (UV2.x<0.) {
			vec2 width = max(abs(dx)+abs(dy),vec2(.0001));
			door = band_at(st.x,.5*count-.36,.5*count+.36,width.x)
				*band_at(st.y,.216,1.,width.y);
		}
		vec2 wall = UV+vec2(seed*23.,floor_id*3.);
		float dust = texture(weathering,wall*vec2(.44,.12)).g;
		float aging = .82+.51*dust+.14*seed;
		float shade = smoothstep(.41,1.,1.-st.y);
		// The upper bays sit behind deep overhangs. Preserve the dark
		// reveal and bright lime panels past the last shadow cascade.
		bool pagoda=abs(span.y-2.24)<.006;
		bool high_bay=pagoda || abs(span.y-2.8)<.006 || abs(span.y-1.7)<.006;
		float reveal=smoothstep(high_bay?.41:.57,.94,1.-st.y);
		float interior=1.-smoothstep(.045,.195,st.y);
		float edge_dust=1.-smoothstep(.015,.154,min(fract(st.x),1.-fract(st.x)));
		vec3 tint = mix(vec3(.89,.87,.84),paint*1.96,.28);
		base = mix(plate.rgb*tint,vec3(.065,.024,.011),door)*aging;
		base *= (1.-.32*shade)*(1.-.34*pane);
		float sun_lime=(1.-pane)*(1.-door)*(1.-edge_dust);
		float soot_curtain=clamp(.72*reveal+.19*edge_dust+.23*interior,.0,1.);
		vec3 mineral=mix(vec3(.89,.82,.74),vec3(.61,.566,.495),seed);
		base=mix(base,mineral*(.44+.54*dust),sun_lime*(high_bay?.51:.093)*(1.-soot_curtain));
		base*=1.-.57*soot_curtain;
		// The timber posts straddle each bay boundary. Occlude the bright
		// sliver of plaster beside the 29 cm post, including the recess
		// revealed by oblique views. Average the return as it gets smaller.
		float pitch_px = (abs(dx.x)+abs(dy.x))*size.x;
		float joint = (.5-abs(fract(st.x)-.5))*size.x;
		float post = (1.-smoothstep(.115,.28+pitch_px*.5,joint))*
			(1.-smoothstep(.08,.32,pitch_px));
		base = mix(base,base*vec3(.47,.36,.29)+vec3(.018,.005,.002),post);
		// Sunlight on open shutters should not put a white specular veil
		// over the dark room behind them. Paper admits soft light instead.
		SPECULAR = .42-.36*pane;
		float paper = 1.;
		if (photo && hand>0.) {
			// The old rice-paper stock still supplies fibre variation.
			paper += (textureGrad(art_paper,fract(unit)*.48+vec2(.01),dx*.48,dy*.48).g-.38)*.41*hand;
			vec3 lime = workshop_sample(lime_face,wall*vec2(.275,-.312));
			base *= 1.+lime*.26*hand*(1.-pane);
			base *= mix(1.,paper,pane);
			float wet = (1.-smoothstep(.16,1.3,local.y+dust*.59))*hand;
			base *= 1.-wet*vec3(.43,.39,.51);
		}
		float lit = mix(.55,smoothstep(.14,.72,dwell),resolved);
		float lamp = (.19+.81*smoothstep(.19,.65,seed))*lit;
		vec3 room_light = vec3(1.4,.74,.29);
		if (photo) {
			// The lattice is real geometry. Light behind it spreads across
			// the paper, with the strongest patch beside the room's lamp.
			vec2 pane_pos = (fract(unit)-vec2(.5,.455))*vec2(2.82,4.26);
			vec2 lamp_pos = vec2(.53*sin(dwell*25.8),.45-.63*dwell);
			vec2 off = pane_pos-lamp_pos;
			float depth = .51+.28*dwell;
			float spot = pow(1.+dot(off,off)/(depth*depth),-1.5);
			float margin = 1.-smoothstep(.62,1.,max(abs(pane_pos.x),abs(pane_pos.y)));
			float focus = pane*resolved*(1.-smoothstep(.032,.154,max(length(dx),length(dy))));
			vec3 silk_color = mix(vec3(1.31,.49,.152),vec3(1.71,.92,.41),dwell);
			room_light = mix(room_light,silk_color*(.37+.35*margin+1.84*spot),focus);
			if (focus>.01) {
				// Thicker fibres and paste around the rebate pass less light.
				// Leave the furniture and the actual lattice in front of it.
				float fibre = textureGrad(plaster,wall*1.94,dx*size*1.94,dy*size*1.94).r;
				float stock = clamp(.89+1.1*(paper-1.)+.59*fibre,.53,1.32);
				float side = abs(pane_pos.x)*2.;
				float hem = 1.-smoothstep(.016,.064+pitch_px,abs(side-1.));
				room_light *= mix(1.,stock*(1.-.21*hem)*(.69+.31*max(.0,ray.z)),focus);
			}
		}
		glow = room_light*plate.a*lamplight*lamp*paper*(1.-door);
		if (photo && layer==0. && fitted>.0){
			// Street light transmitted back through the sheet is broader
			// than the room lamp. It falls away where the stiles overlap.
			vec2 pane_uv=(fract(unit)-vec2(.145,.22))/vec2(.71,.47);
			float backing=smoothstep(.012,.228,min(pane_uv.y,1.-pane_uv.y));
			float edge_light=smoothstep(.013,.287,min(pane_uv.x,1.-pane_uv.x));
			float weight=(.32+.68*backing)*(.58+.42*edge_light);
			glow+=vec3(.047,.038,.027)*weight*pane*fitted*paper*(1.-door)*(1.-lamplight*.82);
		}
		float view_depth = 1.-smoothstep(.008,.042,max(footprint/size.x,footprint/size.y));
		if (door<1. && pane>.001) {
			vec2 p=fract(unit);
			vec2 px=max(abs(dx)+abs(dy),vec2(.001));
			float clear=.0;
			if (gap.y>.0) {
				vec4 rect=mix(gap,vec4(.141,.859,.216,.694),folded ? fitted : .0);
				clear=band_at(p.x,rect.x,rect.y,px.x)*band_at(p.y,rect.z,rect.w,px.y);
			}
			// Only the actual gap sees the rear room. Clear both old
			// radiance and relief so no pale porcelain survives at night.
			float dark=1.-smoothstep(.008,.052,dot(plate.rgb,vec3(.3,.6,.1)));
			float open=layer==0. ? float(tile==1 || tile==3 || tile==4 || tile==6 || tile==9 || tile==11 || tile==12 || tile==14) :
					(layer==3. ? float(tile==0 || tile==2 || tile==4 || tile==6 || tile==9 || tile==11 || tile==12 || tile==14) : .0);
			float opening=max(clear,dark*open*view_depth);
			if(photo && layer==0.)opening=mix(opening,open_quarter,fitted);
			float weight=opening*pane*(1.-door)*resolved;
			if (weight>.001) {
				float room_id=min(3.,floor(4.*dwell));
				vec3 stock=jing_stock(layer,tile);
				// Give the porcelain its own silhouette against folded
				// cloth, instead of lining up with a second painted vase.
				if (stock.x>.5) room_id=1.;
				if (stock.y>.5) room_id=.0;
				vec3 inner=town_interior(unit,size,ray,room_id,2.45,dx,dy);
				float edge_dist=min((.355-abs(p.x-.5))*size.x,(.235-abs(p.y-.455))*size.y);
				float falloff=.42+.58*smoothstep(.0,.43,edge_dist);
				vec3 bounce=mix(vec3(.012,.007,.004),inner*(.386+lamp*lamplight*1.21),view_depth);
				base=mix(base,vec3(.006,.0038,.0024),weight);
				glow=mix(glow,bounce*falloff,weight);
				tilt*=1.-weight;
			}
			float jamb=min((.355-abs(p.x-.5))*size.x,(.235-abs(p.y-.455))*size.y);
			base*=1.-.52*fitted*(1.-smoothstep(.048,.213,jamb));
			if (photo) glow*=1.-.49*fitted*pane*(1.-smoothstep(.021,.132,jamb));
		}
		occlusion = (.94-.15*shade-.23*pane)*(1.-.32*soot_curtain);
		rough = .78+.07*pane;
		NORMAL = normalize(NORMAL+(right*tilt.x+up*tilt.y)*.66*(1.-door));
	} else if (detail < 2) {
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
				bool standing = (finish==3 && span.x<3.*span.y) || finish==9 || (finish==2 && span.y>span.x);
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
			// UV restarts at each physical strip. The edge and the two
			// braided ties now come from geometry in both render passes.
			float width = max(.001,span.y);
			float belly = 1.-smoothstep(.14,.99,abs(UV.y)/width);
			float grain = sin(UV.y*2400.+sin(UV.x*11.))* (1.-smoothstep(.0004,.0017,pixel_uv.y));
			float age = .5+.5*sin(local.y*58.+seed*16.);
			float read = 1.-smoothstep(.18,.84,pixel_uv.y/width);
			base *= (.75+.2*age+(.27*belly-.11+.08*grain)*read)*(.83+.25*seed);
			relief = (.00061*belly+.000064*grain)*read;
			rough = .85-.13*belly*read;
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
			float read = 1.-smoothstep(.07,.23,footprint);
			if (span.x<0.) {
				// Water runs down the tongue. Lime remains at the edge
				// of the wet track; the flanks die under the two caps.
				float valley = abs(UV.x+.022*sin(local.x*77.+seed));
				float run = 1.-smoothstep(.04,.4,valley);
				float scale = seam(abs(valley-.28+.14*UV.y),.04,footprint);
				float shade = smoothstep(.44,1.,valley);
				// Shallow relief from the same clay mould as the neighbouring
				// caps, pressed above the spout and rubbed away down the middle.
				vec2 pt = vec2(.5+.46*UV.x,.12+.83*UV.y);
				vec3 press = patina_face(cut_sheet,floor(seed*3.),pt,footprint*.62);
				float trace = clamp((press.g-.089)*4.,-.3,.52)*read;
				base *= (.83+trace-.19*run+.29*scale*read)*(1.-.54*shade);
				occlusion = .93-.47*shade;
				rough = .74-.17*run+.06*scale*read;
				relief = (.0018*scale-.0025*run)*read+.0027*trace;
			} else {
				vec2 face_uv = .5+UV*vec2(.485,-.485);
				vec3 stamp = patina_face(cut_sheet,span.x,face_uv,footprint*.485);
				float depth = dot(stamp,vec3(.26,.63,.11));
				float edge_dust = smoothstep(.81,1.01,length(UV));
				float firing = hash12(vec2(round(local.x*4.7),seed));
				base = mix(base,stamp*.49,.76)*(.74+.33*firing)*(1.-.31*edge_dust);
				rough = clamp(.69+.135*edge_dust-.42*depth,.44,.91);
				relief = (.0074*depth-.0024*edge_dust)*read;
			}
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
				// Slight wandering of the overlapping lips along the slope.
				tile.y += .036*fired.g+.091*(hash12(vec2(floor(tile.x+.5),seed))-.5);
				tile.x += .029*(fired.r-.2)+.018*sin(UV.y*3.33+seed*7.);
			}
			float cap = roof_cap(tile.x,pixel_uv.x*4.7);
			float station = fract(tile.y+.07*cap);
			float interval = clamp(pixel_uv.y*3.5,.001,1.);
			vec2 pan = (roof_row_integral(station+.5*interval)-roof_row_integral(station-.5*interval))/interval;
			float row = pan.x;
			float seam_y = pan.y;
			// Suppress single-tile colour and roughness changes together.
			// Keep the variation of the larger kiln batches along each pan.
			float single = 1.-smoothstep(.16,.67,max(pixel_uv.x*4.7,pixel_uv.y*3.5));
			float firing = mix(.5,hash12(photo ? floor(tile+vec2(.5,0.))+seed : floor(tile)),single);
			relief = (0.034*cap - 0.009*row)*fine;
			base *= 0.86 + 0.12*firing + (0.37*cap - 0.45*seam_y)*fine;
			rough = 0.42 + firing*0.16;
			if (photo) {
				float pores = dot(fired,vec3(.25,.64,.11));
				float cover = smoothstep(.05,.72,cap);
				base *= (.91+.54*fired+.29*pores)*(1.-.34*seam_y*fine);
				float run = mix(.5,hash12(floor(tile*vec2(1.,.21))+seed),single);
				base *= .87+.23*cover*fine+.18*run;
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
		} else if (finish == 10) {
			float rib = 1.0-0.21*pow(0.5+0.5*cos(local.y*117.0),3.0)*fine;
			glow = (paint + vec3(.17,.033,.004))*(1.8+3.65*lamplight)*rib;
			base *= rib;
			if (photo) glow = (paint+vec3(.061,.004,.001))*(1.84+1.78*max(.0,dot(NORMAL,VIEW)))*lamplight*rib;
			if (photo && detail==0) {
				float wick = fract(seed+span.x*.316);
				vec4 frame = jing_paper(UV,wick,13.,12.);
				float reed = frame.x;
				float stay = frame.y;
				float overlap = frame.z;
				float soot = smoothstep(.23,.51,abs(UV.y-.5));
				vec2 paper_uv = vec2(UV.x*2.,UV.y)+wick;
				float paper = texture(plaster,paper_uv*1.5).r;
				float faded = smoothstep(.51,.76,vnoise2(paper_uv*5.)+paper*.39);
				float skin = (.71+.72*paper)*(1.-.31*soot-.17*overlap-.27*reed);
				float fibre = texture(plaster,paper_uv*vec2(2.83,1.64)).g;
				skin *= 1.+hand*(clamp((fibre-.246)*1.7,-.18,.17)-.15*stay*fine+.32*frame.w);
				vec3 print_color = artwork(art_lamps,vec2(0.,span.x),vec2(1.,3.),vec2(UV.x,1.-UV.y));
				float binding = smoothstep(.0,.026,min(UV.x,1.-UV.x));
				vec3 dyes = mix(paint,print_color,binding*.93);
				base = mix(dyes,vec3(.41,.092,.03),faded*.24)*skin;
				vec3 shade_dye = dyes*mix(1.,skin,.26);
				glow = jing_shade(UV,shade_dye,dot(NORMAL,VIEW),lamplight,wick,frame);
				SPECULAR = .145;
				rough = .81+.12*soot-.096*overlap;
				relief = (.00158*reed+.00061*paper+.00042*frame.w+.00048*overlap+.00122*stay*fine)*hand;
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
				// Continue the board joints over the eased fascia bead.
				float along = photo && finish==13 ? (abs(axis.x)>.7 ? local.z : local.x) : UV.x;
				float pitch = clamp(fwidth(along)*4.7,.001,1.);
				float cell = fract(along*4.7);
				float joist = (band_at(cell,.36,.64,pitch)+band_at(cell,-.64,-.36,pitch)+band_at(cell,1.36,1.64,pitch))*fine;
				base *= 0.74+joist*0.66;
				relief += joist*0.013;
				if (photo && detail==0 && finish==13 && span.y>.039) {
					// A moulded lower arris catches oblique light. Sections
					// between the rafter seats are held by pairs of bronze pins.
					vec2 q = vec2((fract(along*4.7)-.5)/4.7,abs(UV.y)-.57*span.y);
					float head = seam(length(q),.008,footprint);
					float rebate = seam(abs(abs(UV.y)-span.y+.027),.004,footprint);
					float gilt = head+.32*rebate;
					base = mix(base,vec3(.24,.132,.054),gilt*hand*.69);
					metal = .51*head;
					relief += hand*(.005*head-.003*rebate);
				}
			}
		}
	} else if (photo && finish == 0) {
		// Keep the roof body darker than the warm paper walls, including
		// when the outermost prototype can no longer resolve individual tiles.
		vec2 batch=UV*vec2(.37,.23)+seed*7.;
		float kiln=vnoise2(batch);
		float deposit=texture(plaster,UV*vec2(.21,.074)+seed).g;
		vec3 clay=workshop_sample(clay_face,UV*vec2(.77,.62)+vec2(6.5,2.8)*seed);
		base*=(.57+.28*kiln+.34*deposit)*(1.+.54*clay+.29*clay.g);
		rough=.69+.075*kiln;
		occlusion=.87;
	} else if (photo && (finish==6 || finish==7 || finish==17 || finish==18)) {
		// City walls and foundations keep bedding and rain deposits beyond
		// the shadow cascade, even when the top course is no longer modelled.
		vec2 chart = abs(axis.y)>.8 ? local.xz : (abs(axis.x)>.7 ? local.zy : local.xy);
		vec2 wall = chart+vec2(seed*19.73,seed*3.1);
		vec3 field = texture(rubble,chart*.239+seed).rgb;
		float run = texture(plaster,wall*vec2(.92,.088)+seed).g;
		base *= (.42+1.84*field)*(.64+.9*run);
		rough = .84;
	} else if (photo && finish == 12) {
		base*=.61;
		occlusion=.53;
	}
	if (finish==6 && UV2.y<-.5) {
		vec2 uv = vec2(.5+UV.x/(span.x*2.),1.-local.y/7.8);
		vec2 pad = clamp(fwidth(uv)*.56,vec2(.001),vec2(.13));
		vec3 face = textureGrad(town_masonry,vec3(clamp(uv,pad,1.-pad),step(.5,seed)),dFdx(uv),dFdy(uv)).rgb;
		float eave = smoothstep(6.64,7.67,local.y);
		float tone = .74+.29*seed+.19*texture(weathering,UV*vec2(.76,.12)+seed).g;
		base = face*tone*(1.-.34*eave);
		occlusion = .91-.22*eave;
		rough = .81;
		relief += .026*face.g*fine;
	}
	if (finish==0) {
		// Twelve convex covers across, thirteen laps down. Align to the
		// real 4.7/m drip ends instead of changing pattern with the mesh.
		vec2 pans = UV*vec2(4.7/12.,3.5/13.)+vec2(0.,seed);
		vec3 tile = textureGrad(town_masonry,vec3(pans,2.),dFdx(pans)*1.34,dFdy(pans)*1.34).rgb;
		float ash = clamp(dot(tile,vec3(.29,.61,.1))/.165,.25,1.87);
		float bands = texture(weathering,UV*vec2(.22,.09)+seed*13.).g;
		base *= (.71+.81*bands)*mix(1.,ash,.54);
		rough = mix(rough,.79-.12*ash,.35);
		// Mineral runs along the pans and warm ochre lichens collect in
		// patches across several courses. Keep the broad groups through
		// all index levels, retiring the narrow ribs by projected width.
		vec2 runoff=UV*vec2(.391,.062)+vec2(seed*35.,seed*6.);
		vec3 stain=texture(weathering,runoff).rgb;
		float mark=smoothstep(.09,.32,stain.r*.86+.58*bands);
		float age=hash12(vec2(39.171,seed));
		float patch=smoothstep(.18,.71,mark*.46+.32*age+.22*ash-.154);
		float lichen=smoothstep(.48,.94,patch)*smoothstep(.16,.44,stain.g+bands*.64);
		vec3 fleck=mix(vec3(.125,.106,.062),vec3(.126,.138,.088),age);
		float width=max(fwidth(UV.x)*4.7,.001);
		float stripe=roof_cap(UV.x*4.7,width);
		float rib=(stripe-.38)*(1.-smoothstep(.18,1.,width));
		base*=max(.4,.76+.52*mark+.32*rib);
		base=mix(base,fleck*(.58+.57*ash),lichen*.45);
		rough=clamp(rough+.13*lichen-.11*rib,.36,.96);
		if(photo && finish_detail && detail<2){
			// Tie ash and mineral wash to the actual drainage direction.
			// The glaze survives on the curved cover. Moisture stays in
			// the sheltered lower pan and underneath the exposed lap.
			vec2 course=UV*vec2(4.7,3.5);
			float exposed=1.-smoothstep(.1,.54,max(pixel_uv.x*4.7,pixel_uv.y*3.5));
			float cover=.5+.5*cos(course.x*TAU);
			float hollow=1.-smoothstep(.16,.68,cover);
			float row_seed=hash12(vec2(floor(course.x+.5),seed*13.41));
			float kiln=hash12(floor(course+vec2(.5,.0))+seed*38.3);
			float grain=texture(dressed,UV*vec2(.87,.49)+seed*7.31).g;
			float run=texture(plaster,UV*vec2(.46,.077)+seed*9.).r;
			float scale=smoothstep(.24,.54,grain+.19*bands);
			float basin=smoothstep(.18,.59,run+.32*row_seed+.07*scale);
			float water=hollow*basin*exposed;
			float fire=(kiln-.5)*exposed;
			float chalk=scale*(.24+.76*basin)*exposed;
			base*=vec3(1.)+fire*vec3(.38,.27,.19)+exposed*(row_seed-.5)*.17;
			base=mix(base,base*vec3(.54,.67,.57),water*(.37+.53*planet_weather.y));
			base+=vec3(.015,.014,.011)*chalk;
			rough=clamp(rough+.14*chalk+.15*fire-.17*water-.093*cover*exposed,.27,.93);
		}
	}
	if (finish==1 || finish==15) {
		// The rounded edge is baked lighter than unexposed slate. The
		// eave stays readable even when individual pan caps undersample.
		float patina=texture(weathering,vec2(local.x+local.z,local.y)*vec2(.46,.32)+seed*5.).r;
		float salt=smoothstep(.04,.34,patina);
		base*=1.06+.39*salt;
		base+=vec3(.046,.036,.018)*salt*smoothstep(-.36,.69,axis.y);
	}
	if (photo) {
		if (detail<2) {
			if (finish==1 || finish==15) {
				// Parts of the curved crown share one projection instead of
				// restarting at each facet. End discs have their own face UV.
				vec2 clay_uv = finish==15 ? local.xy*1.82 : vec2(local.x+local.y*.39,local.z+local.y*.72)*1.17;
				vec3 clay = workshop_sample(clay_face,clay_uv+vec2(seed,3.6*seed));
				base *= vec3(.63,.708,.773)+.68*clay+.24*clay.g;
				relief += .00247*clay.g*fine;
				rough = clamp(rough-.17*clay.g,.38,.92);
				if (finish==1 && detail==0) {
					if (UV.y>7.9) {
						// Ridge cap lap and the horizontal bead above the
						// mortar. Let both dissolve with the surface footprint.
						float h = UV.y-8.;
						float joint = seam(UV.x,.006+.009*clay.g,edge)*fine;
						float bead = seam(abs(h-.109),.009,edge)*fine;
						float bed = 1.-smoothstep(.054,.14,h);
						base *= 1.-.53*joint-.28*bed+.16*bead;
						occlusion *= 1.-.4*joint-.3*bed;
						relief += .006*bead-.009*joint;
					} else {
						float trim = 1.-smoothstep(.006,.023,span.y);
						base *= 1.-.29*trim;
					}
				}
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
			// Once the fibres no longer resolve, carry their variance in
			// the specular lobe instead of flickering normal perturbations.
			float resolved=1.-smoothstep(.053,.235,footprint);
			vec3 detail_n = (t*slope.x-b*slope.y)*scale;
			NORMAL = normalize(bump_dd(VERTEX,NORMAL,relief*resolved,.79)+detail_n*resolved);
			rough=mix(max(rough,.64),rough,resolved);
			if(finish_detail && hand>0.){
				bool clay=finish==0 || finish==1 || finish==15;
				bool stock=finish==2 || finish==3 || finish==9 || finish==11 || finish==12 || finish==13;
				bool hardware=finish==5 || finish==16 || finish==21 || finish==22;
				bool ashlar=finish==4 || finish==6 || finish==7;
				if(clay || stock || hardware || ashlar){
					vec2 section=local_chart(local,axis);
					float layer=clay ? 4. : (stock ? 2. : (hardware ? 3. : 1.));
					vec2 grain_uv=section*1.63;
					if(clay)grain_uv=(finish==0 ? UV : section)*vec2(2.43,1.79);
					if(stock)grain_uv=(span.x>span.y ? section : section.yx)*vec2(1.17,3.4);
					if(hardware)grain_uv=section*vec2(3.21,5.47);
					float polish=hardware ? .19+.33*metal : (stock ? .27*rim : .0);
					float glaze=clay ? .17*smoothstep(.44,.94,axis.y) : .0;
					float amount=hand*resolved*(finish==4 ? .44 : .95);
					tooling(VERTEX,grain_uv+seed*3.17,layer,amount,polish+glaze,.0,NORMAL,rough);
				}
			}
			rough = filtered_roughness(rough,NORMAL);
		}
		// Local diffuse return from the stone street and lit gallery.
		// Down-facing beams see the pavement. The open vertical faces
		// also receive a cooler sky lobe. Keep slots and joints dark.
		if(detail<2 && finish!=0 && finish!=1 && finish!=15){
			float storey=smoothstep(3.65,5.5,local.y);
			float yard=.28+.72*smoothstep(.08,.71,local.y);
			float street=(.82-.67*axis.y)*(1.-.53*storey)*yard;
			float sky=.23+.77*smoothstep(-.79,.84,axis.y);
			float room=smoothstep(2.96,4.26,local.z)*smoothstep(3.26,4.39,local.y);
			float apron=room*(1.-smoothstep(5.32,7.28,local.y));
			float patch=1./(1.+.41*pow(abs(abs(local.x)-1.83),2.));
			vec3 daylight=vec3(.235,.201,.158)*street+vec3(.056,.076,.104)*sky;
			vec3 night=vec3(.029,.048,.091)*sky+vec3(.032,.021,.013)*street
				+vec3(.364,.167,.064)*apron*(.34+.66*patch);
			float accessible=occlusion*occlusion*(1.-.78*metal);
			float pale=finish==4 ? .52 : 1.;
			glow+=base*mix(daylight,night,lamplight)*accessible*pale*hand;
		}
		AO = occlusion;
		AO_LIGHT_AFFECT = detail>=2 ? .59 : .22;
	} else if (detail == 0) {
		NORMAL = bump_dd(VERTEX,NORMAL,relief,1.0);
	}
	// Follow the moulded pans and the pitch: open tile grooves catch a
	// water film first. Do not varnish the soffit or the paper windows.
	if (finish==0 || finish==1 || finish==15) {
		float crown = smoothstep(.09,.84,axis.y);
		float valley = finish==0 ? 1.-roof_cap(UV.x*4.7,pixel_uv.x*4.7) : .47;
		float soaked = crown*planet_weather.y*(.73+.27*valley);
		base *= 1.-.27*soaked;
		rough = mix(rough,.19+.12*(1.-fine),soaked);
		float drift = smoothstep(.13,.83,planet_wind.z)*crown*(.43+.53*valley);
		base = mix(base,vec3(.52,.58,.63)*occlusion*(.83+.17*seed),drift);
		rough = mix(rough,.84,drift);
	} else if (finish==6 || finish==7) {
		vec3 face = mat3(INV_VIEW_MATRIX)*NORMAL;
		float windward = clamp(-dot(face.xz,planet_wind.xy)*.046,.0,.45);
		float soaked = planet_weather.y*clamp(face.y+windward+.13,.0,1.)*occlusion;
		base *= 1.-.26*soaked;
		rough *= 1.-.34*soaked;
	}
	ALBEDO = base;
	METALLIC = metal;
	horizon_surface(VERTEX,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,metal>.3?3.:((finish==0 || finish==1 || finish==15)?4.:((finish==2 || finish==3)?2.:1.)),NORMAL,rough);
	ROUGHNESS = rough;
	EMISSION = glow;
}
