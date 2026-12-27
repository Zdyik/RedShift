shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/cart_cover.gdshaderinc"
#include "res://shaders/vesper/curb_contact.gdshaderinc"
#include "res://shaders/vesper/oxide_runoff.gdshaderinc"
#include "res://shaders/vesper/supports.gdshaderinc"
uniform sampler2D tar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D binder : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D inclusions : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cast_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alloy : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 origin_m;
uniform sampler2D sign_map : filter_nearest, repeat_disable;
uniform sampler2D signs : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 map_cell;
uniform sampler2D worn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate_level : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_level : filter_linear_mipmap, repeat_enable;
uniform sampler2D paver_level : filter_linear_mipmap, repeat_enable;
#include "res://shaders/vesper/foot_water.gdshaderinc"
uniform int rain_detail;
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

// Each pulse fades before it reaches the edge of its cell.
vec2 impact(vec2 grid,float clock,float aa){
	vec2 seed = hash22(floor(grid));
	float cycle = clock*(.82+.54*seed.x)+seed.y;
	float t = fract(cycle);
	vec2 r = fract(grid)-.5-(hash22(floor(grid)+floor(cycle)*.63)-.5)*.22;
	float d = length(r);
	float q = d-(.031+.38*t);
	float slope = sin(q*99.)*exp(-29.*abs(q+.023))*(1.-smoothstep(.26,.84,t));
	return slope*r/max(.022,d)*smoothstep(.13,.71,seed.y)*(1.-smoothstep(.009,.036,aa));
}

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
vec3 window_light(vec3 eye,vec3 at,vec2 ripple,bool ns,float speckle){
	vec2 dir = at.xz-eye.xz;
	float w = abs(dir.x) < .001 ? .001 : dir.x;
	float wall = sign(w)*12.33;
	float jump = clamp((wall-at.x)/w,0.,8.);
	float u = at.z+dir.y*jump+ripple.x*(6.+jump*3.);
	float h = max(eye.y-.07,.06)*jump + ripple.y*1.7;
	float cross_hit = (ns ? world.x : world.z)-at.x+wall;
	vec2 block = floor((ns ? vec2(cross_hit,u) : vec2(u,cross_hit))/192.)-map_cell+1.;
	if(any(lessThan(block,vec2(0.))) || any(greaterThan(block,vec2(2.)))) return vec3(0.);
	int side = ns ? (w>0. ? 3 : 1) : (w>0. ? 2 : 0);
	float along = (mod(u,192.)-96.)*((side==3 || side==0) ? 1. : -1.);
	ivec2 index = ivec2(int(clamp((along+96.)*2.,0.,383.)),int(block.x+3.*block.y)*8+side*2);
	vec4 bay = texelFetch(sign_map,index,0);
	if(bay.z<.01) return vec3(0.);
	vec4 ink = texelFetch(sign_map,index+ivec2(0,1),0);
	float x = along-bay.x;
	float height = h-bay.y-.13-.125*bay.z;
	vec2 print_uv = vec2(x,-4.*height)/bay.z+.5;
	vec2 offset = vec2(mod(bay.w,4.),floor(bay.w/4.));
	// Same full-colour transparency and page as the canopy light box.
	// Keep the widest reflected mip inside the short dimension of the print.
	float mip = 4.3+speckle*1.8;
	vec2 inset = exp2(ceil(mip))*.55/vec2(1024.,256.);
	vec3 print_rgb = textureLod(signs,(offset+clamp(print_uv,inset,1.-inset))/vec2(4.,8.),mip).rgb;
	float falloff = 1.-smoothstep(.37,.57,abs(x)/bay.z);
	float band = exp(-abs(height)*1.17);
	float pane = exp(-abs(h-1.7)*.91)*(.21+.27*speckle);
	float blade = abs(ink.w)>.01 ? exp(-abs(x-ink.w)*1.95-abs(h-6.)*.34) : 0.;
	vec3 neon = print_rgb*1.86+ink.rgb*.21;
	vec3 source = bay.w<0. ? vec3(0.) : (neon*band+ink.rgb*pane)*falloff;
	return (source+ink.rgb*.81*blade)*smoothstep(.6,3.,abs(dir.x))*(1.-smoothstep(6.,8.,jump));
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
	vec2 address = origin_m+p;
	float run = ns ? address.y : address.x;
	// The roller drags hot aggregate lengthwise. Use a different,
	// anisotropic sample for the compacted material between wheel ruts.
	vec2 rolled_uv = (ns ? p : p.yx)/vec2(4.,24.);
	vec2 rolled_dx = dFdx(rolled_uv), rolled_dy = dFdy(rolled_uv);
	// Both repeats divide a street block, including after an origin shift.
	vec2 tc = paving ? p/2.4 : p/4.;
	vec3 base;
	vec2 bump;
	float rough, height_delta, cavity_ao;
	if(paving){
		base = texture(cement,tc).rgb;
		bump = texture(stone,tc).xy*2.-1.;
		rough = texture(cast_rough,tc).r;
		height_delta = .64-texture(paver_level,tc).r;
		cavity_ao = texture(paving_ao,tc).r;
	} else {
		base = texture(tar,tc).rgb;
		bump = texture(grit,tc).xy*2.-1.;
		rough = texture(binder,tc).r;
		height_delta = .402-texture(road_level,tc).r;
		cavity_ao = texture(asphalt_ao,tc).r;
	}
	float grit_r = texture(alloy,(p+mod(origin_m,10.))*.3).r;
	vec3 grain = texture(worn,p.yx*.25+vec2(.217,.173)).rgb;
	// The 12 m sample supplies the fracture shape, the 4 m colour map
	// supplies individual grains. Both divide a 192 m block.
	float aggregate = texture(aggregate_level,p.yx/12.+vec2(.174,.531)).r;
	float shell = smoothstep(.35,.49,aggregate);
	float voids = 1.-smoothstep(.155,.305,aggregate);
	float chips = clamp(dot(grain,vec3(1.62))+.21*abs(bump.y),0.,1.);
	float cloudy = vnoise2(address*.56)*.63+vnoise2(address*2.21)*.21+vnoise2(address*6.17)*.16;
	float wear = vnoise2(address*12.)*.41+chips*.46+.25*rough;
	float pitting = vnoise2(address*5.97)+.45*vnoise2(address*28.);
	float weather = mix(.73,smoothstep(.30,.58,wear+.3*(pitting-.7)-.39*abs(bump.y)),fine);
	float bed = .64*cloudy+.29*vnoise2(address*.15)+.16*grit_r-.055*rough;
	bed += height_delta*(paving ? .43 : .33);
	bed += .13*exp(-abs(x-7.58)*4.)+.106*exp(-abs(x-11.39)*5.);
	float cover = plaza ? 0. : smoothstep(10.85,13.6,x);
	vec2 relief = vec2(0.);
	float tracks = 0.;
	float metal = 0.;
	float edge = 0.;
	float finish = 0.;
	vec3 glow = vec3(0.);
	if(!paving) {
		float off = .033*sin(run*.45)+.068*sin(run*.127);
		float wheel = abs(tile(x-1.88+off,3.46))-.781;
		tracks = ribbon(wheel,.19,.17+aa)*smoothstep(7.,14.,z);
		bed -= .082*tracks;
		float skid = hatch(wheel,.081,.018,aa)*tracks*fine;
		float abrasion = smoothstep(.37,.89,vnoise2(address*.091)+.37*height_delta+.14*tracks);
		base = mix(base*.52,grain*.51,abrasion*.73);
		base *= (.61+.36*cloudy)*(1.-.32*tracks-.11*skid)*mix(1.,.81+.43*chips,fine);
		base *= 1.-.49*smoothstep(.23,.4,height_delta);
		if(close>0.){
			// Roller-polished lanes, exposed chips at the shoulders.
			float exposed = smoothstep(.20,.82,abrasion+.23*cloudy+.15*wear);
			float shoulder = ribbon(abs(wheel)-.204,.071,.065+aa);
			float loss = close*(.31+.43*exposed+.18*shoulder)*(1.-.67*tracks);
			base *= 1.+loss*(shell*.79-voids*.69);
			base += vec3(.064,.052,.035)*shell*loss*smoothstep(.13,.41,chips);
			rough += .17*loss*voids-.194*tracks*close;
			bed += .085*loss*(voids-shell);
			float rolled = textureGrad(aggregate_level,rolled_uv,rolled_dx,rolled_dy).r;
			float pinch = smoothstep(.16,.45,rolled);
			float pressure = close*smoothstep(8.,14.,z)*(.17+.72*tracks+.21*shoulder);
			float furrow = pressure*(.77-pinch);
			base *= 1.-.65*furrow;
			rough -= .14*furrow;
			bed += .066*furrow;
			// The two asphalt passes meet near the broken white line.
			// Hairline cracking spreads outward along the ragged edge.
			float fault = x-3.71+.17*(cloudy-.5)+.039*(pitting-.71)+.016*(shell-voids);
			float age = smoothstep(.21,.57,cloudy+.19*voids)*close*smoothstep(9.,14.,z);
			float joint = ribbon(fault,.006+.019*voids,aa)*age*fine*min(1.,.011/aa);
			float rind = ribbon(fault-.04,.061,aa)*age;
			base *= 1.-.72*joint+rind*(.47*shell-.21*voids);
			bed += .097*joint;

			// Saw-cut replacements use coarser stone and a broken bead
			// of bitumen. Hash permanent addresses, measure in local metres.
			vec2 along = vec2(x-.15,axis);
			vec2 section = vec2(3.46,8.);
			vec2 local_cut = mod(along,section)-.5*section;
			vec3 id = vec3(floor(run/8.),
					floor((ns ? address.x : address.y)/192.+.5),
					sign(cross_pos)*(1.+floor(along.x/3.46))+(ns ? 0. : 11.));
			vec3 service = hash33(id);
			float active_patch = smoothstep(.37,.56,service.z)*smoothstep(13.,15.,z)*close;
			vec2 delta = local_cut-(service.xy-.5)*vec2(1.09,1.57);
			vec2 cutout = abs(delta)-vec2(.54+.46*service.y,1.08+1.63*service.x);
			float lip = max(cutout.x,cutout.y)+.089*(pitting-.71)+.047*(shell-voids);
			float fill = (1.-smoothstep(-.008-aa,.012+aa,lip))*active_patch;
			float seal = ribbon(lip,.021+.016*voids,aa)*active_patch;
			float breakout = ribbon(lip-.054,.035,aa)*active_patch*shell;
			base = mix(base,grain*(.43+.93*service.x+.55*shell),fill*.74);
			base *= 1.-.71*seal+.38*breakout;
			rough -= .12*fill+.31*seal;
			bed += .053*seal-.061*fill;
			vec2 cut_dir = cutout.x>cutout.y ? vec2(sign(delta.x)*sign(cross_pos),0.) : vec2(0.,sign(delta.y));
			relief += (ns ? cut_dir : cut_dir.yx)*seal*.19*sign(lip)*fine;
		}
		float yellow = ribbon(x-.144,.047,aa)*step(15.,z);
		float nick = fine*(pitting-.7)*.026;
		float white = ribbon(x-3.57,.064+nick,aa)*step(16.,z)*step(3.4,mod(z,6.));
		white += ribbon(x-7.21,.076+nick,aa)*step(13.5,z);
		white += ribbon(z-14.3,.21,aa)*step(x,7.2);
		white += ribbon(z-11.,1.69,aa)*ribbon(x,6.8,aa)*(1.-hatch(x,.83,.135,aa));
		// Direction chevrons always point along the flow of their own lane.
		float fwd = sign(cross_pos)*(ns ? -1. : 1.);
		vec2 a = vec2(tile(x-1.88,3.46),tile(axis-21.*fwd,48.)*fwd);
		float tip = ribbon(a.y+abs(a.x)*1.42-1.73,.17,aa*1.7)*ribbon(a.x,.73,aa);
		float tail = ribbon(a.x,.115,aa)*ribbon(a.y,1.63,aa);
		white += max(tip,tail)*step(16.,z)*step(x,7.1);
		finish = clamp(white+yellow,0.,1.)*(.12+.66*weather)*(1.-.43*tracks)*smoothstep(.14,.46,cloudy+rough*.23);
		// Repaint follows the old edge, with broken ghost paint beside it.
		base += .068*ribbon(x-7.02,.041,aa)*smoothstep(.53,.96,pitting)*weather;
		base = mix(base,mix(vec3(.75,.819,.835),vec3(1.,.48,.024),yellow),finish);
		float pitch = abs(x-6.41+.045*sin(run*.77)+.29*vnoise2(address*1.9)+.045*pitting);
		float repair = ribbon(pitch,.024+nick,aa)*smoothstep(.35,.63,vnoise2(address*.22));
		base *= 1.-.65*repair;
		bed += repair*.084;
		float trench = ribbon(x-7.827,.133,aa);
		float grill = trench*hatch(z-8.,12.,1.02,aa);
		float cut = grill*hatch(z,.094,.028,aa);
		float split = max(ribbon(x-7.65,.024,aa),ribbon(x-7.99,.028,aa));
		base *= 1.-.59*trench-.33*cut-.36*split;
		vec3 cap = iron(vec2(x-4.64,tile(z-25.,48.)),aa)*close;
		metal = max(cap.x,grill);
		base = mix(base,vec3(.116,.137,.152)*cap.y*(.64+grit_r),cap.x);
		edge = cap.z*cap.x+grill*.35;
		base *= 1.-.62*exp(-max(0.,8.-x)*4.1)*smoothstep(8.,10.,z);
		bed -= metal*.22;
	} else {
		// Expansion cuts at every second slab and a separately jointed kerb.
		vec2 floor_uv = vec2(axis,abs(cross_pos));
		float row = floor(floor_uv.y/.8);
		vec2 joint = abs(vec2(tile(floor_uv.x+mod(row,2.)*.8,1.6),tile(floor_uv.y,.8)));
		float seam = min(joint.x,joint.y);
		float slab = hash12(vec2(floor((run+mod(row,2.)*.8)/1.6),row)+floor(address/192.)*161.);
		float grit_joint = ribbon(seam,.009,aa)*fine;
		bed -= .095*smoothstep(.016,.146,seam)+.09*(slab-.5);
		bed += .081*grit_joint;
		base *= (.47+.26*cloudy+.27*slab)*(1.-.63*grit_joint);
		base *= vec3(.91,.98,1.13)*(1.-.48*smoothstep(.037,.31,height_delta));
		base *= 1.-.28*exp(-seam*29.)*(1.-weather);
		vec2 lip = vec2(tile(floor_uv.x+mod(row,2.)*.8,1.6),tile(floor_uv.y,.8));
		vec2 slope = sign(lip)*(1.-smoothstep(vec2(.0),vec2(.024+aa),joint))*.34*fine;
		slope.y *= sign(cross_pos);
		relief -= ns ? slope.yx : slope;
		if(close>0.){
			// Six 400 mm pavers across the scan. Use the actual stone
			// boundaries, nested inside the wider expansion cuts.
			vec2 face_uv = (fract(p*2.5)-.5)*.4;
			vec3 cast_id = hash33(vec3(floor(address*2.5),35.));
			vec2 setback = .2-abs(face_uv);
			float rim = min(setback.x,setback.y);
			float cavity = smoothstep(.48,.88,voids+.28*(pitting-.36));
			float broken = smoothstep(.48,.86,cast_id.z)*cavity;
			float recess = rim-.017*broken-.0026*voids;
			// Subpixel joints lose coverage at a distance instead of
			// drawing a heavy black grid over the whole concourse.
			float mortar = fine*min(1.,.006/aa);
			float pore = (1.-smoothstep(.001-aa,.006+aa,recess))*mortar;
			float bevel = ribbon(recess-.008,.003,aa)*mortar;
			vec2 wall = setback.x<setback.y ? vec2(sign(face_uv.x),0.) : vec2(0.,sign(face_uv.y));
			relief += wall*bevel*.35*close;
			// Salt leaches along joints. Shoe soles polish the centres of
			// older slabs, leaving replacement stones more intact.
			float new_cast = smoothstep(.81,.93,cast_id.y);
			float traffic = smoothstep(.03,.16,rim)*smoothstep(.24,.69,cloudy+.37*slab)*(1.-new_cast);
			float worn_stone = close*(.32+.47*cast_id.x+.16*traffic)*(1.-.67*new_cast);
			float bloom = exp(-rim*17.)*smoothstep(.29,.72,wear+.16*shell)*(1.-new_cast)*close;
			base *= 1.+close*(.25*new_cast-.11*traffic-.62*pore+.17*bevel);
			base *= 1.+worn_stone*(.83*shell-.60*voids);
			base += vec3(.101,.095,.079)*bloom*(.23+.57*shell);
			rough += (.14*pore-.18*traffic)*close+.097*worn_stone*voids;
			bed += (.09*pore-.024*new_cast)*close+.076*worn_stone*(voids-shell);
			// Occasional chipped corners end at the joint.
			vec2 corner = .2-face_uv*sign(cast_id.xy-.5);
			float trace = corner.x*.72+corner.y-.057-cast_id.y*.144
					+.043*(pitting-.71)+.014*(voids-shell);
			float fracture = smoothstep(.81,.94,cast_id.z)*close*fine;
			float fissure = ribbon(trace,.0027+.0031*voids,aa)*fracture*min(1.,.005/aa);
			base *= 1.-.65*fissure-.25*fracture*(1.-smoothstep(-.08,.0,trace));
			bed += .039*fissure;
		}
		float kerb = ribbon(x-8.146,.146,aa);
		float border = max(ribbon(x-8.412,.019,aa),ribbon(x-9.25,.03,aa));
		float guide = ribbon(x-9.79,.191,aa)*step(8.,z);
		vec2 dome = vec2(tile(axis,.073),tile(x,.071));
		float stud = disc(length(dome),.021,aa)*guide*fine;
		vec2 cast = dome*stud*21.;
		cast.y *= sign(cross_pos);
		relief += ns ? cast.yx : cast;
		float paint = .53*guide+.79*kerb*step(.9,mod(z+.5,2.));
		float cut = ribbon(tile(axis,1.),.009,aa)*kerb;
		base = mix(base,vec3(.59,.304,.032),weather*paint*smoothstep(.28,.6,pitting));
		base *= 1.-.73*cut;
		base += .096*stud*weather;
		base *= 1.-.23*exp(-abs(x-8.)*4.2);
		bed -= paint*.085;
		edge += stud*.7;
		base *= 1.-.56*border;
		if(plaza){
			vec2 delta = mod(p,192.)-96.;
			vec2 tiles = abs(delta);
			vec2 octant = vec2(min(tiles.x,tiles.y),max(tiles.x,tiles.y));
			float petal = length(octant-vec2(10.7,28.4));
			float canopy = length(max(abs(octant-vec2(18.,40.))-vec2(5.,2.),vec2(.0)));
			float roof_cover = 1.-smoothstep(.2,1.6,canopy);
			// Match the eight under-canopy lamps as their real lights fade.
			if(code.a<.37) {
				vec3 tint = mix(code.rgb,vec3(1.,.65,.30),.28);
				glow += tint*.115*exp(-.043*petal*petal)*smoothstep(47.,60.,length(VERTEX));
				// Fold the court into four local approaches, keeping the
				// signed offset of the actual shop and outer shelter. The
				// uncovered garden opposite each roof still collects rain.
				bool east_west = tiles.x>tiles.y;
				int side = east_west ? (delta.x>0.?1:3) : (delta.y>0.?0:2);
				float hand = (int(round(code.a*255.)) & (1<<side))!=0 ? -1. : 1.;
				float across = hand*(east_west ? -delta.y*sign(delta.x) : delta.x*sign(delta.y));
				vec2 local = vec2(across,octant.y);
				vec2 inner = abs(local-vec2(18.,40.));
				vec2 outer = abs(local-vec2(-37.,64.8));
				float overhang = min(length(max(inner-vec2(5.,2.),vec2(0.))),
						length(max(outer-vec2(6.8,2.85),vec2(0.))));
				roof_cover = 1.-smoothstep(.2,1.6,overhang);
				vec2 marker = (octant-vec2(45.7,73.))*vec2(.83,1.);
				vec2 bed_edge = vec2(max(0.,abs(octant.x-37.)-5.),octant.y-68.);
				// Grazing spill on wet slabs from the pylon fins, under-seat
				// rails and warm task lights. Keep the aggregate visible.
				float spill = .44*exp(-.036*dot(marker,marker))+.12*exp(-.094*dot(bed_edge,bed_edge));
				float light = .24*exp(-.043*overhang*overhang);
				vec3 wash = code.rgb*spill + vec3(1.,.64,.31)*light;
				glow += wash*(.46+.41*cloudy+.26*rough)*(.63+.37*smoothstep(0.,3.,overhang));
				base *= 1.-.43*exp(-1.42*length(bed_edge));
			}
			cover = max(code.a<.37 ? 1.-smoothstep(4.4,6.3,petal) : 0.,roof_cover);
			cover = max(cover,cart_shelter(p));
			if(code.a<.37) bed += .133*exp(-abs(petal-6.)*3.);
			bed += .115*exp(-abs(canopy-1.42)*4.);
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
	// Damp concrete absorbs light. Only pooled water gives a sharp image.
	float damp = smoothstep(.275,.58,bed)*(1.-.78*cover);
	float pool = smoothstep(.506-aa*.22,.628+aa*.22,bed+.058*(wear-.45)*fine)*(1.-cover);
	vec4 pressure=vec4(0.);
	if(has_steps && length(VERTEX)<10. && aa<.036){
		pressure=disturb_water(address,world.y,aa,max(pool,.43*damp),wear);
		damp=mix(damp,1.,pressure.z);
		pool=mix(pool,.93,pressure.z*.86);
		base*=1.-.57*pressure.z;
	}
	float wet = (.34*damp+.66*pool)*(1.-.61*metal);
	// Exposed shell and pale grit in dark paving. Keep broad water
	// reflections intact. The two physical repeats divide a 192 m block.
	if(close>0. && fine>0.){
		vec3 stone_chip=texture(inclusions,p/3.2+vec2(.31,.57)).rgb;
		float opened=texture(inclusions,p.yx/6.+vec2(.29,.4)).g;
		float show=close*fine*(1.-.87*pool)*(1.-clamp(metal+edge,0.,1.));
		float shard=clamp((stone_chip.g-.041)*4.9+(opened-.041)*2.35,-.21,1.24);
		if(paving){
			base*=1.+show*shard;
			base+=show*stone_chip*(.063+.115*shell);
			rough-=shard*show*.23;
		}else{
			float exposed=show*(.22+.42*chips)*(1.-.56*tracks);
			base*=1.+shard*exposed;
			base+=.044*stone_chip*exposed;
			rough+=exposed*(.12*shard+.21*(.45-aggregate));
		}
	}
	vec2 sand = texture(grit,p.yx*1.25).xy*2.-1.;
	vec2 perturb = (bump*(paving ? .62 : .45)+sand*.12*fine)*mix(1.,.1,pool)+relief*(1.-.85*pool);
	if(rain_detail>0 && length(VERTEX)<23. && wet>.04 && cover<.94) {
		vec2 drops = impact(p*2.,TIME*1.39,aa);
		if(rain_detail>1) drops += impact(p.yx*3.+.317,TIME*1.9+36.,aa*1.53).yx;
		float weight = wet*(1.-cover)*(1.-smoothstep(13.,23.,length(VERTEX)));
		perturb += .22*drops*weight;
		glow += vec3(.15,.21,.26)*weight*max(0.,drops.x);
	}
	perturb+=pressure.xy;
	vec2 ripple = bump*vec2(.138,.091)+perturb+vec2(cloudy-.5,grit_r-.6)*.24;
	vec3 view_at = vec3(cross_pos,0.,axis);
	vec3 eye = view_at + (ns ? CAMERA_POSITION_WORLD-world : (CAMERA_POSITION_WORLD-world).zyx);
	if(x<13.8 && z>9. && close>.0) {
		vec3 mirror = window_light(eye,view_at,ripple,ns,grit_r);
		glow += mirror * close * (.014+.074*damp+.321*pool) * (.15+.77*cloudy) * (1.-.84*cover);
	}
	float lamp = min(abs(z-20.),min(abs(z-44.),abs(z-72.)));
	glow += vec3(.49,.283,.14)*exp(-lamp*.7-abs(x-6.8)*.69)*wet*.53;
	// A patch of fine bubbles in the tread breaks the specular image.
	// Recover the street lights as the surrounding meniscus flattens.
	glow*=1.-.61*pressure.z;
	glow+=vec3(.253,.395,.47)*pressure.w;
	EMISSION = glow+.044*edge;
	ALBEDO = base*(1.-damp*.37);
	METALLIC = .028+.57*metal;
	ROUGHNESS = clamp(mix(.43+.34*rough-.25*damp,.082+.085*grit_r,pool)+.075*finish-.08*edge,.079,.86);
	// Micro-occlusion belongs to the porous substrate. Water above the
	// substrate fills recesses and carries its own reflection.
	float visibility=mix(1.,cavity_ao,.66*fine*(1.-pool));
	if(x>6.3 && x<10.1 && close>0.) {
		visibility*=curb_contact(x,z,aa,close,pitting,wear,plaza,paving,ALBEDO,ROUGHNESS,EMISSION);
	}
	if(paving && x>9.5 && close>0.) {
		vec2 contact=support_shadow(p,map_cell,min(aa,.024))*close;
		float seal=contact.y*(.57+.43*smoothstep(.21,.81,wear));
		visibility*=1.-min(.76,contact.x+.21*seal);
		// Deposits at the foot remain matte around a wet face. Occlude
		// the reflected shop sign too, or neon shines under the base.
		ALBEDO*=mix(vec3(1.),vec3(.73,.63,.55),seal);
		EMISSION*=1.-min(.89,1.17*contact.x+.39*seal);
		ROUGHNESS=mix(ROUGHNESS,max(ROUGHNESS,.59),min(1.,.71*seal+.34*contact.x));
		SPECULAR=.5*(1.-.76*contact.x-.29*seal);
	} else {
		SPECULAR=.5*mix(1.,visibility,.56);
	}
	// Only fittings in the streamed block can feed an oxide plume. Use
	// centimetre-scale pores for the dry front, then let rain fill them.
	float nearby=1.-smoothstep(11.,23.,length(VERTEX));
	if(nearby>0. && x>7.31 && aa<.065){
		float mottling=clamp(.57*pitting+.29*wear+.17*chips,0.,1.);
		float trapping=clamp(.35*shell+.47*wear+.43*voids,0.,1.);
		vec3 flow=vec3(0.);
		vec4 pulse=vec4(0.);
		if(!plaza && x<9.72) flow=curb_leach(x,z,world.y,aa,mottling,trapping,pulse);
		if(!paving && x<8.01 && z>18.6 && z<93.4){
			// Storm-inlet bedding collects silt downstream of its fastening
			// sockets. Powder is retained on the asphalt side of the flange.
			float bolt=abs(tile(z-20.,12.))-.988;
			float outlet=7.679-x;
			float seed=fract(floor((z-14.)/12.)*.758+.134);
			vec3 bleed=leach_trace(bolt,outlet,.31+.15*seed,.061,aa,mottling,trapping,seed);
			float margin=length(max(vec2(7.66-x,bolt-.052),vec2(0.)));
			float silt=(1.-smoothstep(.012,.138,margin))*smoothstep(.2,.85,mottling);
			flow=max(flow,max(bleed,vec3(.47,.78,.36)*silt)*step(7.32,x));
			float trough=abs(tile(z-20.,12.));
			// Crossfall in the traffic lane feeds the nearest slot.
			float drop=1.-smoothstep(.17,.38,abs(x-7.827));
			pulse=max(pulse,stream_at(x-7.17+max(0.,1.16-trough)*.26,seed,drop*silt));
		}
		if(paving && x>9.5) flow=max(flow,runoff_sources(p,map_cell,aa,mottling,trapping,pulse));
		if(flow.y>0. || flow.x>0.){
			// Larger flakes break at the expansion cuts. Fine salts
			// migrate laterally along each 400 mm joint. Only the wet
			// footprint needs a second sample of the height scan.
			float lod=max(.0,log2(aa*2560.));
			float cavities=textureLod(aggregate_level,p*1.3125,lod).r;
			float pockets=smoothstep(.213,.414,cavities+.061*(trapping-.56));
			vec2 edge_distance=abs(fract(p*2.5+.5)-.5)*.4;
			float joint=paving?1.-smoothstep(.004,.028+aa,min(edge_distance.x,edge_distance.y)):0.;
			float retained=clamp(.23+.74*pockets+.28*joint+.31*voids,0.,1.25);
			flow.x*=retained;
			flow.z+=.41*joint*flow.y;
			flow.y*=.51+.48*retained;
			float source_fade=nearby*(1.-smoothstep(.016,.065,aa));
			pulse*=source_fade;
			float film=clamp(wet+.14*(1.-cover)+pulse.x*.54,0.,1.);
			flow.x*=1.-.54*pulse.z;
			deposit_oxide(flow,mottling*.68+.32*pockets,film,source_fade,ALBEDO,ROUGHNESS);
			wet_return(pulse,ALBEDO,ROUGHNESS);
			float slope=pulse.w*.17+pulse.x*(pockets-.5)*.12;
			perturb+=(ns?vec2(1.,.2):vec2(.2,1.))*slope;
			EMISSION+=vec3(.076,.138,.153)*pulse.w*(.37+mottling);
			EMISSION*=1.-min(.58,.53*flow.x*source_fade)*(1.-.46*film);
		}
	}
	AO=clamp(visibility,.1,1.);
	AO_LIGHT_AFFECT=.43;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX*vec4(perturb.x,0.,perturb.y,0.)).xyz);
}
