shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/lantern_light.gdshaderinc"
#include "res://worlds/jing/river_level.gdshaderinc"
varying vec3 local;
uniform sampler2D planks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rush : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D lamp_paper : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D flake : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool photo = false;
uniform bool underway = false;
uniform float lamplight = 0.;
varying flat int kind;
varying flat float vessel;
varying vec3 pigment;

void vertex() {
	local = VERTEX;
	kind = int(COLOR.a*255.+.5);
	// Stay on the same cut of reed when sailing, turning or rebasing.
	vessel = underway ? 17. : float(INSTANCE_ID);
	pigment = pow(COLOR.rgb, vec3(2.2));
}

vec3 silk_paint(vec2 st, float design) {
	// Do not let a coarser mip borrow the adjacent lantern's painting.
	vec2 size = vec2(textureSize(lamp_paper,0))/vec2(1.,3.);
	float span = max(length(dFdx(st)*size),length(dFdy(st)*size));
	float level = log2(clamp(span,1.,size.y*.0625));
	vec2 pad = (1.5*exp2(ceil(level))+.5)/size;
	vec2 chart = (clamp(st,pad,1.-pad)+vec2(0.,design))/vec2(1.,3.);
	return textureLod(lamp_paper,chart,level).rgb;
}

void fragment() {
	vec3 c = pigment;
	float fine = 1.-smoothstep(.01,.08,length(fwidth(UV)));
	float gloss = .59;
	float relief = 0.;
	if (photo && dot(NORMAL,VIEW)<0.) NORMAL = -NORMAL;
	if (kind == 5) {
		if (photo) {
			// Each mat is a single non-tiling cut. Choose a different
			// orientation and offset at the bound edges, never mid-mat.
			vec2 piece = floor(UV*.5+.25);
			vec2 st = UV-piece*2.;
			float id = piece.x+piece.y*3.+vessel*13.;
			vec2 metres = vec2(piece.x==1. ? 1.258 : 1.064,
				abs(piece.y-1.5)>1. ? 1.076 : .896);
			vec2 extent = metres/vec2(1.39,1.32)*(.95+.054*hash11(id+.53));
			vec2 off = vec2(hash11(id+.23),hash11(id+2.71));
			vec2 chart = .013+(.974-extent)*off+st*extent;
			if (mod(id,2.)> .5) chart = chart.yx;
			if (mod(id,4.)>1.5) chart.x = 1.-chart.x;
			if (mod(id,8.)>3.5) chart.y = 1.-chart.y;
			vec3 cane = texture(rush,chart).rgb;
			float fibre = dot(cane,vec3(.28,.62,.10));
			float ridge = smoothstep(.006,.138,fibre);
			// Rope and cane touch the mat along the battens. The damp
			// oil coat near the gunwale reflects more than the dry crown.
			vec2 margin = min(st,1.-st)*metres;
			float binding = min(min(margin.x,margin.y),abs(st.x-.5)*metres.x);
			binding = min(binding,abs(abs(local.z+.27)-1.43));
			float shade = .51+.49*smoothstep(.006,.062,binding);
			float dry = smoothstep(.56,1.17,local.y+.12*fibre);
			float age = hash11(id+4.34);
			c = cane*shade*(.64+.26*dry+.12*age);
			gloss = clamp(.53+.21*dry-.17*ridge+.08*age,.36,.85);
			relief = (.0028*ridge+.0018*min(.6,fibre))*shade;
		} else {
			vec2 strands = vec2(local.z*64.,atan(local.y-.49,local.x)*89.);
			vec2 cross_weave = sin(3.14159*strands);
			float twill = cross_weave.x*cross_weave.y;
			float splint = pow(abs(cross_weave.x),6.);
			c *= .72+.41*vnoise2(strands*.11) + (.35*twill+.24*splint)*fine;
			relief = .0026*(twill+splint);
			gloss = .47;
		}
	} else if (kind == 8) {
		if (photo) {
			// Six ordered bow/stern pairings from the three lamp papers.
			float bow_step = 1.+step(3.,mod(vessel,6.));
			float design = mod(vessel+step(.0,local.z)*bow_step,3.);
			vec3 paper = silk_paint(UV,design);
			float join = smoothstep(.0,.018,min(UV.x,1.-UV.x));
			float shade = smoothstep(.0,.2,min(UV.y,1.-UV.y));
			float wick = fract(design*.372+.051*vessel);
			vec2 st = vec2(UV.x,1.-UV.y);
			vec4 frame = jing_paper(st,wick,16.,12.);
			float rib = frame.x;
			float stay = frame.y;
			float density = (.58+.42*shade)*(1.-.24*rib-.21*stay+.35*frame.w);
			c = mix(vec3(.145,.014,.006),paper,join)*density;
			relief = .0014*rib+.0009*stay+.00044*paper.g+.00051*frame.w;
			gloss = .71+.13*(1.-shade)-.12*paper.g;
			EMISSION = jing_shade(st,mix(c,paper,.7),dot(NORMAL,VIEW),lamplight*.86,wick,frame);
		} else {
			EMISSION = (c+vec3(.12,.065,.013))*(1.82+.26*sin(local.y*152.));
		}
	} else if (kind == 7) {
		METALLIC = .67;
		gloss = .36;
	} else {
		float grain = vnoise2(UV*vec2(4.,106.));
		c *= 1.+(grain-.5)*.48*fine;
		float board = abs(fract((kind == 0 ? local.y : local.x)*6.35)-.5);
		if (kind <= 1) {
			float seam = 1.-smoothstep(.008,.046,board);
			relief = (.003*grain-.006*seam);
			c *= 1.-.39*seam*fine;
		}
	}
	if (photo && kind<=4) {
		// Work in hull coordinates so grain crosses all twenty curved segments.
		bool crossboard = kind == 1 && local.y>.385 && abs(local.z)<3.345;
		bool bottom = kind==0 && local.y<-.409;
		vec2 wood = crossboard ? local.zx : vec2(kind==0 && !bottom ? local.y : local.x,local.z);
		if (kind==4) wood = vec2(local.x+local.z,local.y);
		float row = wood.x*6.29;
		float plank = hash11(floor(row)+11.);
		float edge = .5-abs(fract(row)-.5);
		float joint = (1.-smoothstep(.009,.042,edge))*fine;
		vec2 chart = vec2(.117+.112*floor(plank*7.)+(fract(row)-.5)*.062,wood.y*.25+plank);
		if (kind>=2) chart = wood*vec2(.44,.26);
		vec3 board = texture(planks,chart).rgb;
		float dry = kind==0 ? 1. : smoothstep(.053,.317,local.y+.15*board.g);
		c = mix(pigment*.57,board,kind==3 ? .21 : .67)*(.49+.51*dry);
		if (kind<=1) c *= (.82+.34*plank)*(1.-.71*joint);
		if (kind==0) c *= bottom ? 1.32 : .86;
		relief = .008*board.g-(kind<=1 ? .005*joint : 0.);
		gloss = .31+.52*texture(grain_rough,chart).r;
		if (kind==2 || kind==3) {
			vec2 trim = vec2(local.z*.51,(local.x+local.y)*1.43);
			float lost = 1.-texture(flake,trim).r;
			float exposed = smoothstep(.07,.88,lost+.19*board.g)*fine;
			c = mix(c,vec3(.23,.128,.062)*(.4+board.g*3.7),exposed*.82);
			relief -= .002*exposed;
			gloss = mix(gloss,.85,exposed);
		}
	}
	float wet = 0.;
	if (kind==0 && length(VERTEX)<54.) {
		vec3 world = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float gap = world.y-level_at(world.xz,0.);
		float wick = vnoise2(local.zy*vec2(11.,2.65))+.13*gloss;
		vec3 water = dampness(gap,wick,underway ? 1.47 : .93);
		c *= 1.-.21*water.x-.13*water.y-.06*water.z;
		// Green bounce from the river under the curve of the lower planks.
		c += vec3(.006,.017,.014)*(.36+.84*wick)*water.x*(1.-.55*water.z);
		wet = .48*water.x+.52*water.y;
		// Diffuse green bounce from the channel reaches even the underside.
		// Let direct light and the boat's own shadow control the result.
		float submerged = 1.-smoothstep(-.36,-.043,gap);
		c *= 1.+submerged*(.53+.47*wick);
		BACKLIGHT = c*vec3(.32,.53,.44)*submerged;
		wet *= 1.-.73*submerged;
	}
	NORMAL = bump_dd(VERTEX,NORMAL,relief,fine*(1.-.58*wet));
	ROUGHNESS = mix(gloss,.157,wet);
	SPECULAR = (photo && kind==8) ? .145 : mix(.38,.29,wet);
	ALBEDO = c;
}
