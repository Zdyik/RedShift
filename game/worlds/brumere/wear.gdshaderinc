// In the order of Batch.Wear. The shape code is independent of the finish.
const int HAND = 1;
const int SEAT = 2;
const int COUNTER = 3;
const int DRAWER = 4;
const int FOUNDRY = 5;
const int GREASE = 6;
const int RAIL = 7;
const int MENDED = 8;
uniform sampler2D sawn : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sawn_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D touch : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_arm : repeat_enable, filter_linear_mipmap_anisotropic;
varying flat float service;

// A single shared template. Solve the edge radius *after* instance scaling.
// Corner offsets agree at the seams between the six patches.
void form_part(inout vec3 point, inout vec3 dir, vec3 size, int shape, int stock, vec2 seed, int zone) {
	float fillet = stock==5 ? .0042 : (stock==9 ? .009 : (stock==2 ? .0028 : .0055));
	if (zone==FOUNDRY) fillet = .012;
	if (zone==DRAWER) fillet = .006;
	float r = min(fillet,.26*min(size.x,min(size.y,size.z)));
	if (shape==2) {
		vec3 corner = sign(point);
		r *= .74+.52*hash(corner.xy+corner.z*3.12+seed);
		point = corner*(.5-(1.-abs(dir))*r/size);
	} else if (shape==4) {
		// The two rounded shoulders are separate from the centre fan.
		float rho = length(point.xz);
		if (rho<.05) {
			dir = vec3(0.,sign(point.y),0.);
		} else {
			vec2 radial = point.xz/rho;
			vec2 arc = clamp((vec2(rho,abs(point.y))-.4)*10.,vec2(0.),vec2(1.));
			dir = normalize(vec3(radial.x*arc.x,sign(point.y)*arc.y,radial.y*arc.x));
			float eccentric = dot(radial,vec2(.7,.3)+seed);
			r *= .95+.09*eccentric;
			point.xz = radial*(.5-(1.-arc.x)*r/size.x);
			point.y = sign(point.y)*(.5-(1.-arc.y)*r/size.y);
		}
	}
}

// Distance to a true outside edge. Suppress planar projection seams on round
// stock. Avoid giving small hardware the same thickness of wear as a beam.
float exposed_edge(vec3 pos, vec3 half_span, float form) {
	vec3 d = max(half_span-abs(pos),vec3(0.));
	float rim = min(max(d.x,d.y),max(min(d.x,d.y),d.z));
	if (form==4.) rim = length(vec2(d.y,max(0.,half_span.x-length(pos.xz))));
	float width = min(.021,.53*min(half_span.x,min(half_span.y,half_span.z)));
	return (form<.5 ? 0. : 1.-smoothstep(.0,max(.0001,width),rim));
}

float rubbing(int zone, vec3 pos, vec3 dir, vec3 extent, float lip) {
	if (zone==HAND) return .95;
	if (zone==COUNTER) return smoothstep(extent.z-.31,extent.z,pos.z)*smoothstep(-.06,.053,pos.y);
	if (zone==SEAT || zone==RAIL || zone==MENDED) {
		float h = zone==SEAT ? dir.y : dir.z;
		return smoothstep(.15,.91,h)*(.5+.47*cos(pos.x*6.85))*(1.-smoothstep(1.04,1.59,abs(pos.x)));
	}
	if (zone==DRAWER) return (1.-smoothstep(.021,.103,length(pos.xy+vec2(0.,.054))))*max(0.,dir.z);
	if (zone==GREASE) return .24;
	return lip*.23;
}

// Broken rims left by damp crockery. Radii are in metres. The grain breaks
// up the rings, which stay put even when the world origin is rebased.
float cup_mark(vec2 delta, float r, float fleck) {
	float ring = abs(length(delta)-r+.0023*fleck);
	return (1.-smoothstep(.0004,.0038,ring)) * smoothstep(.04,.38,fleck);
}

void contact_wear(int stock, int zone, vec3 pos, vec3 extent, vec3 dir, vec2 chart, vec2 seed,
		float lip, float scar, float level, vec3 view_pos, inout vec3 n,
		inout vec3 paint, inout float gloss_width, inout float conductor) {
	float hand = rubbing(zone,pos,dir,extent,lip);
	vec2 wipe = chart*1.61+seed;
	float film = texture(deposits,wipe).r;
	float spot = texture(deposits,chart*6.43+seed.yx).r;
	vec2 slide = mat2(vec2(.943,.332),vec2(-.332,.943))*chart;
	float score = texture(scratches,slide*1.89+seed).r;
	float bright = smoothstep(.165,.67,score)*level;
	float polish = clamp((.54+film)*hand+.49*lip,0.,1.)*level;
	float loss = smoothstep(.12,.51,spot+.2*score+.24*film);
	float breakage = clamp(lip*loss*1.42+scar,0.,1.)*level;
	float oil = (zone==HAND || zone==DRAWER || zone==COUNTER) ?
		texture(touch,chart*5.6+seed).r*hand*level : 0.;
	if (stock==5) {
		// Rubbed shellac, exposed fibres at splits and dark end grain.
		float bare = clamp(breakage*.85+bright*(.16+.32*hand)+polish*.22,0.,1.);
		vec3 fresh = mix(paint*1.79,vec3(.362,.189,.079),.45);
		paint = mix(paint,fresh,bare);
		if (zone==COUNTER && dir.y>.6) {
			float cup = cup_mark(pos.xz-vec2(-.727,.576),.056,spot+film)
				+cup_mark(pos.xz-vec2(.095,.652),.041,spot+.13)
				+cup_mark(pos.xz-vec2(-.714,.582),.056,film)*.5;
			paint *= 1.-level*min(.59,cup*.43);
			gloss_width += cup*level*.14;
		}
		if (zone==SEAT || zone==RAIL || zone==MENDED) {
			// Follow the long grain around the return of each board, cropping
			// inside a single plank on the scan. The actual joints are geometry.
			float across = zone==SEAT ? pos.z : pos.y;
			vec2 plank_uv = vec2(pos.x*.536+seed.x,(1.+floor(seed.y*12.))*.077-across*.395);
			float ring = texture(sawn,plank_uv).r;
			float opened = smoothstep(.088,.263,ring+.031*film+.054*polish);
			float plane = level*smoothstep(.38,.87,abs(zone==SEAT ? dir.y : dir.z));
			vec3 unsealed = vec3(.356,.213,.115)*(.49+ring*2.31);
			paint *= mix(1.,clamp(.34+ring*6.61,.49,1.64),plane);
			paint = mix(paint,unsealed,opened*plane*(.52+.36*lip));
			gloss_width += plane*(.112*opened-.083*hand);
			n = relief_normal(view_pos,n,plank_uv,texture(sawn_n,plank_uv).rg,.82*plane);
			vec2 pin = vec2(abs(pos.x)-1.34,zone==SEAT ? pos.z : pos.y);
			float wet = length(pin*vec2(.66,1.))+spot*.012;
			paint *= 1.-level*.63*(1.-smoothstep(.011,.053,wet));
			if (zone!=SEAT && dir.z>.6) {
				// Rain picks up iron from the screw. A broken line of dark
				// fibres joins the left end to the repaired fixing.
				float streak = (1.-smoothstep(.003,.019,abs(pin.x+film*.013)))*smoothstep(.0,.024,-pin.y);
				paint *= 1.-level*streak*(.21+spot*.63);
				if (zone==MENDED && pos.x< -1.31) {
					float x = -pos.x-1.33;
					float split = abs(pos.y+.017*x+.002*sin(x*73.)-.004*spot);
					float line = (1.-smoothstep(.0002,.0014+.007*max(0.,x),split))*smoothstep(.0,.04,x);
					paint *= 1.-line*level*.87;
					gloss_width += .29*line*level;
				}
			}
			if (abs(dir.x)>.65) {
				float grain = sin(834.*length(pos.yz+vec2(.122,.035))+film*8.);
				paint *= 1.-level*(.23+.135*grain);
			}
		}
		if (zone==COUNTER && dir.z>.5) {
			// A pair of routed beads above and below the brass edge guards.
			float d = abs(abs(pos.y+.004)-.047);
			float cut_width = max(.00045,fwidth(d));
			float cove = 1.-smoothstep(.002,.0038+cut_width,d);
			paint *= 1.-.56*level*cove;
			gloss_width += cove*.13*level;
		}
		gloss_width += .21*breakage-.189*polish+.15*bright;
	} else if (stock==9) {
		paint += vec3(.135,.073,.032)*(.72*breakage+.21*bright);
		gloss_width += .19*breakage-.12*polish;
	} else {
		vec2 uv = chart*1.47+seed;
		vec3 coat = texture(flaking,uv).rgb;
		vec3 arm = texture(flaking_arm,uv).rgb;
		float age = smoothstep(.024,.16,coat.r-coat.b)*smoothstep(.12,.55,arm.g);
		float chip = clamp(.81*breakage+.19*bright+age*(.21+lip*.92)*level,0.,1.);
		if (stock==2) {
			// Brass oxidises in protected recesses. The raised portion
			// stays yellow and catches the reflection of a nearby lamp.
			float oxide = (1.-polish)*age*level;
			paint = mix(paint,vec3(.021,.067,.048),.64*oxide);
			paint += vec3(.183,.121,.052)*(polish*.79+.31*bright);
			gloss_width += oxide*.23-.18*polish;
			conductor = mix(conductor,.89,polish);
		} else {
			float acid = zone==GREASE ? .14 : .72;
			float corrosion = age*(1.-polish)*acid;
			vec3 substrate = mix(vec3(.174,.155,.127),coat*vec3(.62,.41,.25),corrosion);
			paint = mix(paint,substrate,chip);
			paint *= mix(1.,arm.r,level);
			conductor = mix(conductor,.8-.72*corrosion,chip);
			gloss_width = mix(gloss_width,arm.g*.93-.24*polish,chip);
			if (zone==GREASE) {
				float grease = level*(1.-smoothstep(.032,.21,abs(pos.z)+film*.13));
				paint *= 1.-.59*grease;
				gloss_width -= .23*grease;
			}
		}
		n = relief_normal(view_pos,n,uv,texture(flaking_n,uv).rg,level*(.24+.92*chip));
	}
	gloss_width += level*(.23*film-.035)+.36*oil;
	paint *= 1.+level*(.074-.41*film)+oil*.16;
}
