shader_type spatial;

// Intersect a ray from the viewer with a shallow shop beyond each
// piece of glass. Fixtures at different depths slide past one another.
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform sampler2D promos : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D screens : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D labels : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 ray;
varying vec2 point;
varying flat vec2 extent;
varying flat float front;

void vertex() {
	mat3 axes = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	extent = .5 * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	ray = transpose(axes) * mat3(INV_VIEW_MATRIX) * eye.xyz;
	point = VERTEX.xy * extent * 2.;
	front = NORMAL.z;
}

float rand1(vec2 q) {
	vec3 p = fract(q.xyx * vec3(.1031, .1030, .0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// A recessed menu with a warm wash of light across milled wood. The
// illustration changes with the worktop equipment outside the window.
vec3 backdrop(vec2 h, float variant, float aa, bool back) {
	float card = variant < .3 ? 0. : (variant < .58 ? 8. : 3.);
	float groove = abs(fract(h.x * 6.) - .5);
	float relief = smoothstep(.035,.082+aa,groove);
	float grain = texture(patina,h*vec2(.66,.23)).r;
	vec3 walnut = variant < .58 ? vec3(.29,.114,.036) : vec3(.13,.045,.057);
	float cone = exp(-1.9*abs(h.y-1.26)) * (1.+.64*cos(h.x*3.71));
	vec3 light = walnut * (.11+cone) * (.42+.85*grain) * (.21+.79*relief);
	float rail = abs(h.y+.33);
	light += vec3(.87,.34,.093)*(1.-smoothstep(.012,.024+aa,rail));
	if (back) {
		vec2 p = (h-vec2(.84,.49)) / vec2(2.72,1.36);
		float edge = max(abs(p.x),abs(p.y));
		if (edge < .538) {
			vec2 uv = clamp(p*vec2(1.,-1.)+.5,vec2(.01),vec2(.99));
			vec2 offset = vec2(mod(card,3.),floor(card / 3.));
			vec3 menu = texture(promos,(offset+uv)/vec2(3.,4.)).rgb;
			light = mix(menu*1.15,vec3(.022,.017,.012),smoothstep(.492,.502+aa,edge));
			light += vec3(.49,.236,.078)*(1.-smoothstep(.002,.007+aa,abs(edge-.527)));
		}
	}
	return light;
}

vec3 stock(vec2 xy, vec3 bulb, vec3 tint, float aa, bool bottles) {
	vec2 q = xy*vec2(5.8,1.98);
	vec2 uv = fract(q);
	float seed = rand1(floor(q));
	float group = rand1(floor(q*vec2(.25,1.)));
	float y = (uv.y-.086)/(.52+.29*group+.076*seed);
	float x = uv.x-.5+.11*(seed-.5);
	float r = bottles ? mix(.29,.085,smoothstep(.57,.752,y)) : .405;
	float shape = (1.-smoothstep(r-.022,r+.027+aa,abs(x)))*step(.0,y)*step(y,1.);
	shape *= step(.165,seed);
	float label = smoothstep(.104,.146,y)*(1.-smoothstep(.526,.557,y));
	vec2 art = vec2(floor(group*8.),0.)+clamp(vec2(x+.5,1.28-2.19*y),vec2(.026),vec2(.974));
	vec3 print_color = texture(labels,art*.125).rgb;
	vec3 ink = mix(bulb,tint,group) * (bottles ? .06 : .29);
	ink = mix(ink,print_color*(.41+.29*group),label);
	ink += bulb * (1.-smoothstep(.01,.039+aa,abs(x+.66*r))) * (.14+.27*group);
	ink += bulb * step(.914,y) * .21;
	vec3 light = mix(vec3(.034,.021,.012)+bulb*.31*pow(uv.y,3.),ink,shape);
	light *= .62+.37*uv.y;
	light *= .22+.78*smoothstep(.013,.028+aa,fract(xy.x*.62));
	light += bulb * (1.-smoothstep(.012,.029+aa,abs(uv.y-.039)))*.64;
	return light;
}

vec3 interior(vec2 slope, vec3 tint, float aa, float aisle) {
	vec2 edge = abs(mix(-extent, extent, step(vec2(0.), slope)) - point) / max(abs(slope), vec2(.00001));
	float depth = min(3.4, min(edge.x, edge.y));
	vec2 hit = point + slope * depth;
	float style = floor(aisle);
	float warm = style == 3. ? .0 : fract(aisle * 3.41);
	vec3 bulb = mix(vec3(1., .57, .24), vec3(.64, .88, 1.), warm);
	vec3 light = tint * (.26 + .24 * warm);
	if (depth >= 3.4 || edge.x <= edge.y) {
		float u = (depth >= 3.4 ? hit.x : depth) + aisle;
		if (style == 1.) {
			// Vertical cryo cells with tubes and a lit control bar.
			float cell = abs(fract(u * 1.2) - .5);
			light = tint * (1. - smoothstep(.0, .38, cell)) * .57;
			light += bulb * (1. - smoothstep(.007, .019 + aa, abs(cell - .33)));
			light *= .1 + .9 * step(.05, abs(hit.y + .48));
			light *= .4 + .6 * smoothstep(.2, 1., extent.y - abs(hit.y));
			light *= .14 + .52 * smoothstep(.034,.08,abs(hit.y-1.04));
			light += bulb * step(.927,fract(u*1.2)) * step(.51,fract(hit.y*8.)) * .19;
		} else if (style == 2.) {
			// Terminals in brushed dark-metal rack housings.
			vec2 coord = vec2(u*.79,(hit.y+.6)*1.48);
			vec2 box = fract(coord);
			float id = floor(rand1(floor(coord))*16.);
			vec2 tile = vec2(mod(id,4.),floor(id*.25));
			vec2 uv = (box-vec2(.5,.55))*vec2(1.19,-1.346);
			vec3 readout = texture(screens,(tile+clamp(uv+.5,vec2(.03),vec2(.97)))*.25).rgb;
			float glass = 1.-smoothstep(.484,.5+aa,max(abs(uv.x),abs(uv.y)));
			light = tint * (.021+.044*box.y);
			light = mix(light,readout*(.35+.056*id),glass);
			light += bulb * step(.96,box.x) * .21;
			light += bulb * step(.74,fract(box.x*22.)) * step(box.y,.082) * .19;
		} else if (style == 3. && (abs(hit.x-.84) < 2.36 || fract(aisle) < .58 || depth < 3.4)) {
			light = backdrop(vec2(u-aisle,hit.y),fract(aisle),aa,depth>=3.4);
		} else {
			light = stock(vec2(u,hit.y+.43),bulb,tint,aa,style==3.);
		}
	} else if (hit.y > 0.) {
		float strip = abs(fract((style == 3. ? depth : hit.x) * .5) - .5);
		light = tint * .12 + bulb * (1. - smoothstep(.05, .08 + aa, strip)) * 1.78;
	} else {
		light *= .31;
	}
	vec2 counter = point + slope * .94;
	if (depth > .94 && counter.y < -.27 && (style == 0. || style == 3.)) {
		float slat = smoothstep(.27, .31, -counter.y);
		light = mix(bulb, tint * (.07 + .09 * fract(counter.x * 6.)), slat);
	}
	// Black glazing bars and a satin safety band on the entrance.
	float x = point.x + extent.x;
	float y = point.y + extent.y;
	float bar = abs(fract((x - 2.27) / 1.78 + .5) - .5);
	float frame = max(step(x, 2.26), smoothstep(.009, .019 + aa, bar));
	frame *= smoothstep(.029, .049 + aa, abs(y - 2.43));
	if (x < 2.26 && abs(y - 1.32) < .074) light = tint * .47;
	return light * mix(.04, 1., frame);
}

void fragment() {
	float aa = min(.2, length(fwidth(point)));
	float dirt = texture(patina, point * vec2(.33, .24)).r;
	vec3 surface = vec3(.018, .027, .039);
	vec3 glow = vec3(.0);
	float matte = .23;
	if (front > .5) {
		if (COLOR.a > .95) {
			// A roll shutter or an equipment grille.
			float rib = fract(point.y * 10.1);
			float relief = mix(.5, smoothstep(.12, .9, rib), 1. - smoothstep(.015, .068, aa));
			surface = vec3(.09, .13, .17) * (.37 + .63 * relief);
			if (COLOR.a < .99) {
				float radius = length(point) / extent.y;
				float grille = abs(fract(radius * 8.) - .5);
				float fan = smoothstep(.08, .14 + aa, grille) * step(.22, radius) * step(radius, .88);
				surface = mix(vec3(.17, .22, .25), vec3(.012), fan);
			}
			matte = .48;
		} else if (COLOR.a > .89) {
			float board = abs(fract(point.x * 6.2) - .5);
			float lip = smoothstep(.0, .055 + aa, board);
			float grain = .65 + .35 * cos(point.x * 125. + dirt * 3.1);
			surface = COLOR.rgb * (.18 + .82 * lip) * grain;
			glow = vec3(.33, .096, .012) * (.25 + .75 * lip) * exp((point.y - extent.y) * 4.);
			matte = .36;
		} else if (COLOR.a > .8) {
			// Recessed lightbox behind the physical drink trays.
			vec2 pos = point / extent;
			float rim = smoothstep(.944,.978,max(abs(pos.x),abs(pos.y)));
			glow = COLOR.rgb * (.052 + rim*.94);
			glow += vec3(.17) * step(pos.y,.0) * step(.67,fract(2.*pos.y));
		} else if (COLOR.a > .76) {
			// Brushed fluted metal, with narrow gasket lines and an uplight
			// picked up at the base of the recessed public entrance.
			float rib = fract(point.x * 12.);
			float bevel = mix(.56, smoothstep(.08, .93, rib), 1. - smoothstep(.021, .060, aa));
			vec2 edge = extent - abs(point);
			float join = smoothstep(.003, .014 + aa, min(edge.x, edge.y));
			surface = mix(vec3(.078,.12,.16), COLOR.rgb, .11) * (.36 + .67 * bevel) * join;
			glow = COLOR.rgb * (.033 + .17 * exp(-.98 * (point.y + extent.y))) * join;
			matte = .24;
		} else {
			vec2 slope = ray.xy / max(.001, -ray.z);
			glow = interior(slope, COLOR.rgb, aa, COLOR.a * 5.);
			float fresnel = pow(1. - max(.0, dot(NORMAL, VIEW)), 3.);
			glow = mix(glow, COLOR.rgb * .13, fresnel * .93);
			glow *= .66 + .27 * dirt;
		}
	}
	ALBEDO = surface * (.7 + .65 * dirt);
	ROUGHNESS = matte + .14 * dirt;
	METALLIC = .36;
	EMISSION = glow;
}
