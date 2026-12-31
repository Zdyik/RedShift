shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/reflected_frontage.gdshaderinc"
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
uniform int bridge_phase[96];
uniform vec4 bridge_lines;
uniform sampler2D signs : source_color, filter_linear_mipmap, repeat_disable;
// Distance along each of the four oriented kerbs, or zero for an empty bay.
uniform vec4 berths[9];
uniform sampler2D worn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate_level : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_level : filter_linear_mipmap, repeat_enable;
uniform sampler2D paver_level : filter_linear_mipmap, repeat_enable;
#include "res://shaders/vesper/foot_water.gdshaderinc"
#include "res://shaders/rain_events.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
uniform int rain_detail;
uniform sampler2D gutter_field : hint_default_black, filter_linear, repeat_disable;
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
float approach_taper(vec2 address){
	// Every fourth row has bridges. Their column depends on the district.
	int limit=bridge_phase.length()*2;
	int row=int(floor(address.y/192.+.5));
	if(abs(row)>=limit-1 || (row&3)!=1)return 0.;
	float phase=float(bridge_phase[(row+limit)/4]);
	float col=phase+4.*floor((address.x/192.-phase)*.25+.5);
	if(abs(col)>=float(limit-1))return 0.;
	return smoothstep(bridge_lines.z,bridge_lines.w,192.-abs(address.x-col*192.));
}
float hatch(float d,float m,float w,float aa) { return ribbon(tile(d,m),w,aa); }
float disc(float r,float radius,float aa) { return 1.-smoothstep(radius-aa,radius+aa,r); }

// The buried coil is serviced through two cross drains. Only the paint,
// narrow inlaid guides and inspection cuts replace the aggregate. Rain,
// raindrop normals, kerb flow and shop reflections remain on one surface.
float induction(vec2 d,float aa,float wear,float grit_r,float weather,float pit,
		inout vec3 base,inout vec3 glow,inout float bed,inout float cover,
		inout float rough,inout float finish) {
	vec2 a=abs(d-vec2(0.,.32));
	float end=abs(a.y-3.18);
	float guide=abs(a.x-.953);
	float line=ribbon(guide,.031,aa)*ribbon(d.y,2.61,aa);
	float cut=ribbon(end,.061,aa)*ribbon(d.x,1.249,aa);
	float grille=cut*hatch(d.x,.081,.024,aa);
	float outer=ribbon(a.x-1.105,.094,aa)*ribbon(a.y,3.,aa);
	float chevron=outer*hatch(d.y+d.x,.374,.079,aa*1.32);
	float stop=ribbon(end-.118,.031,aa)*ribbon(d.x,1.173,aa);
	float paint=max(chevron,stop)*(.16+.69*weather)*smoothstep(.23,.61,wear+.22*pit);
	base=mix(base,vec3(.65,.294,.034),paint);
	float bezel=ribbon(guide,.058,aa)*ribbon(d.y,2.64,aa);
	base*=1.-.72*cut-.22*grille-.67*bezel;
	float gap=hatch(d.y,.874,.021,aa);
	float led=line*(1.-gap)*(.41+.57*weather);
	base+=vec3(.047,.113,.139)*led;
	glow+=vec3(.079,.471,.542)*led+vec3(.003,.046,.058)*bezel;
	finish=max(finish,paint);
	// Curbside grime under the sills. The actual tyre contact patches
	// are attached to each model and follow its own axle spacing.
	vec2 tread=abs(d)-vec2(.804,1.36);
	float swept=length(tread*vec2(1.74,.74));
	float tyre=1.-smoothstep(.107,.313,swept);
	float spray=ribbon(abs(d.x)-.798-.058*(pit-.6),.089,.07+aa)*(1.-smoothstep(1.51,2.8,abs(d.y)));
	float sill=length(max(abs(d)-vec2(.411,1.654),vec2(0.)));
	float hull=1.-smoothstep(.092,.702,sill);
	float post=length(max(abs(d-vec2(.822,3.12))-vec2(.195,.165),vec2(0.)));
	float shoe=1.-smoothstep(.0,.176,post);
	float blocked=max(.89*hull,max(.91*tyre,.99*shoe));
	cover=max(cover,blocked);
	bed+=.107*spray*(.31+grit_r)+.103*cut-.12*tyre-.047*bezel;
	rough+=.12*cut+.08*tyre-.121*line;
	base*=1.-.31*spray*weather;
	base+=vec3(.034,.019,.008)*cut*pit*(1.-grille);
	return max(blocked,.42*(1.-smoothstep(.34,.798,swept)));
}

// Travel is integrated from the inlet's mobile volume and discharge.
// The frame follows a quarter-turn from the longitudinal gutter into
// the grate. A thin crossfall between both bends feeds its middle slots.
uniform float stream_distance[8];
vec4 channel_flow(float x,float z,float cross_pos,float along,float pixels,float grain,out vec2 current,out vec2 sediment){
	current = vec2(0.);
	sediment = vec2(0.);
	float grate = clamp(round((z-20.)/12.),0.,6.)*12.+20.;
	float delta = z-grate;
	float path = 6.-abs(delta);
	float side = sign(cross_pos);
	float downstream = -sign(delta)*sign(along);
	float row = floor(8.*hash12(vec2(grate*side,sign(along))));
	vec4 state = textureLod(gutter_field,vec2(path/6.,(row+.5)/8.),0.);
	float stream = smoothstep(-.01,1.,path)*(1.-smoothstep(.16,.49,abs(x-7.69)));
	float opening = (1.-smoothstep(.77,1.66,abs(delta)))*smoothstep(7.48,7.69,x);
	float strength = smoothstep(.015,.59,state.x)*stream*(1.-.92*opening);
	float border = (7.61-x) + .055*(grain-.56);
	float rim = 1.-smoothstep(.0,.047+pixels,abs(border+.02-.21*state.x));
	vec2 wave = vec2(side*.069*strength*rim*sign(border+.02-.21*state.x),0.);
	vec4 result = vec4(wave,.062*strength,0.);
	if(x>=7.89 || pixels>=.026 || path<=.0) return result;
	// The terminal cells drain rapidly. The lip still receives the
	// upstream discharge until the water has crossed the iron flange.
	float bend = max(0.,path-4.95);
	float width = 7.68-x;
	vec2 turn = vec2(bend,max(.001,width));
	float radius = length(turn);
	float crossfall = smoothstep(.39,.62,bend);
	float mouth = smoothstep(7.48,7.67,x)*smoothstep(.06,.13,bend);
	float in_slot = .5-.5*cos(delta*(6.283185/.094));
	float feed = 1.-smoothstep(.23,.50,radius);
	feed *= smoothstep(.0,.052,width)*smoothstep(.05,.83,path);
	feed = mix(feed,.56*smoothstep(7.24,7.63,x)*(1.-smoothstep(7.66,7.695,x)),crossfall);
	feed *= 1.-smoothstep(.008,.026,pixels);
	if(feed<=.0) return result;
	if(bend>.0) state = textureLod(gutter_field,vec2(4.95/6.,(row+.5)/8.),0.);
	float live = feed*smoothstep(.03,.34,state.x);
	float arc = min(path,4.95)+.227*atan(turn.x,turn.y);
	float along_m = mix(arc,x-2.37,crossfall);
	float across_m = mix(radius,bend,crossfall);
	float distance_m = stream_distance[int(row)];
	// Translate the same parcels through the bend. Slot mouths draw
	// the suspended grains into narrow fans at the 94 mm bar spacing.
	float u = along_m-distance_m+row*.878;
	float v = across_m+.011*mouth*sin(abs(delta)*(6.283185/.094));
	float drift = vnoise2(vec2(u*4.1,v*18.))-.5;
	v += .034*drift+.006*sin(28.*u+v*17.);
	float silt = vnoise2(vec2(8.1*u,94.*v));
	float eddy = vnoise2(vec2(17.6*u,49.*v+drift));
	float crest = sin(58.*u+12.*drift+2.9*eddy);
	float wavelet = (.37*crest+.64*(eddy-.5))*(.47+.82*state.y);
	vec2 flow = vec2(side,downstream)*turn/max(radius,.001);
	flow = mix(flow,vec2(side,0.),crossfall);
	current = flow*min(.28,.16+.22*state.y)*live;
	vec2 lateral = vec2(-flow.y,flow.x);
	result.xy += live*(flow*wavelet*.163+lateral*(silt-.5)*.105);
	// Pinpoint bubbles with a darker core and irregular pale streamers.
	vec2 bubbles = vec2(u*34.,v*59.);
	vec2 seed = hash22(floor(bubbles));
	float d = length(fract(bubbles)-.27-.46*seed);
	float bead = (1.-smoothstep(.035,.109+pixels*16.,abs(d-.132)))*(1.-smoothstep(.003,.008,pixels));
	float boil = smoothstep(.36,.91,eddy+.16*state.a+.27*mouth*in_slot);
	float froth = smoothstep(.53,.84,silt+.28*drift)*boil;
	float beads = bead*boil*smoothstep(.62,.93,seed.x);
	result.w = live*(.42*froth+.82*beads+.063*max(.0,crest)+.34*mouth*in_slot*boil);
	sediment = vec2(silt*state.z,1.-silt)*live;
	return result;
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
vec3 window_light(vec3 eye,vec3 at,vec2 ripple,bool ns,float speckle,float clarity,float pixel){
	vec2 dir = at.xz-eye.xz;
	float w = abs(dir.x) < .001 ? .001 : dir.x;
	float wall = sign(w)*12.33;
	float jump = clamp((wall-at.x)/w,0.,8.);
	// Rough aggregate scatters the image. In pooled water keep the
	// lettering coherent and let capillary waves break up its edges.
	float u = at.z+dir.y*jump+ripple.x*(4.6+jump*2.1);
	float h = max(eye.y-.07,.06)*jump + ripple.y*1.55;
	float cross_hit = (ns ? world.x : world.z)-at.x+wall;
	float along;
	ivec2 index=frontage_index(ns,w,cross_hit,u,along);
	if(index.y<0)return vec3(0.);
	vec4 bay = texelFetch(sign_map,index,0);
	if(bay.z<.01 || bay.w<0.) return vec3(0.);
	vec4 ink = texelFetch(sign_map,index+ivec2(0,1),0);
	float x = along-bay.x;
	float height = h-bay.y-.13-.125*bay.z;
	if(bay.w>31.5){
		// Separate washed-out white title and smaller coloured OPEN insert.
		// Let puddles carry the light without reflecting a stock photograph.
		float spread=mix(1.25,.53,clarity)+.66*pixel;
		float bar=exp(-abs(height)/spread);
		float title=1.-smoothstep(1.45,2.42,abs(x+1.03));
		float status=1.-smoothstep(.47,1.31,abs(x-2.43));
		vec3 door=shop_spill(ink.rgb)*exp(-abs(h-2.4)*.81-abs(x)*.37);
		vec3 strip=vec3(.39,.43,.47)*title+shop_spill(ink.rgb)*status*.73;
		return (strip*bar+.2*door)*smoothstep(.6,3.,abs(dir.x))*(1.-smoothstep(6.,8.,jump));
	}
	vec2 print_uv = vec2(x,-4.*height)/bay.z+.5;
	vec2 offset = vec2(mod(bay.w,4.),floor(bay.w/4.));
	// Same full-colour transparency and page as the canopy light box.
	// Keep the widest reflected mip inside the short dimension of the print.
	float spread=4.46+speckle*1.25-1.58*clarity;
	float footprint=pixel*(1.+jump)*1024./bay.z;
	float mip=min(6.28,max(spread,log2(max(1.,footprint))));
	// A continuous guard avoids jumping by a texel at integer LODs.
	vec2 inset = exp2(mip)*1.02/vec2(1024.,256.);
	vec3 print_rgb = textureLod(signs,(offset+clamp(print_uv,inset,1.-inset))/vec2(4.,8.),mip).rgb;
	float falloff = 1.-smoothstep(.37,.57,abs(x)/bay.z);
	float off=abs(height);
	float edge_softness=mix(.59,.16,clarity)+min(.48,pixel*2.);
	float sign_face=1.-smoothstep(.088*bay.z,.125*bay.z+edge_softness,off);
	float spread_light=exp2(-off*1.41);
	float pane = exp(-abs(h-1.7)*.91)*(.16+.16*speckle);
	float blade = abs(ink.w)>.01 ? exp(-abs(x-ink.w)*1.67-abs(h-6.)*.36) : 0.;
	vec3 light=shop_spill(ink.rgb);
	vec3 art=shop_print(print_rgb*1.87,ink.rgb);
	vec3 source=(art*sign_face*(.58+.38*clarity)+light*(pane+.38*spread_light))*falloff;
	return (source+light*.67*blade)*smoothstep(.6,3.,abs(dir.x))*(1.-smoothstep(6.,8.,jump));
}

// Match the moving lip and the return of the pinched-off tip. A cell's
// impact centre is at least 50 mm from its boundary, so a 49 mm support
// doesn't need neighbour lookups. Keep ordinary distant rain unchanged.
vec3 rain_crater(vec2 p,float t,float pool,vec3 to_eye,vec2 drift,float pixel){
	vec2 grid=p*RAIN_GRID;
	vec2 cell=floor(grid);
	vec4 hit=rain_event(cell,t,false);
	float scale=rain_scale(hit.w);
	float age=hit.z/sqrt(scale);
	vec2 q=(grid-cell-hit.xy)/(RAIN_GRID*scale);
	float d=length(q);
	if(d>=.049 || age>=.36)return vec3(.0);
	float slope=.0;
	float shade=.0;
	vec2 train=vec2(0.);
	// The first few capillary fronts fit inside this cell. Their signed
	// slope contributes to the same reflected ray as the broad ripple.
	if(age<.33 && pixel<.0027){
		vec2 moved=q-drift*hit.z/scale;
		float r=length(moved);
		float delta=r-.007-.329*age;
		float envelope=exp(-3070.*delta*delta)*smoothstep(.0,.027,age)
				*(1.-smoothstep(.14,.33,age))*(1.-smoothstep(.0006,.0027,pixel));
		float crest=sin(delta*426.-age*14.)+.43*sin(delta*727.-age*43.);
		train=moved/max(.002,r)*crest*envelope*(.23+.17*pool);
	}
	if(age<.072){
		float rim=.003+.018*sqrt(min(1.,age/.060));
		float open=smoothstep(.0,.009,age)*(1.-smoothstep(.025,.060,age));
		float bowl=1.-smoothstep(.0,rim,d);
		float ridge=(d-rim)*261.;
		slope=open*(1.2*ridge*exp(-ridge*ridge)-.9*bowl);
		shade=open*(.29*exp(-ridge*ridge)-.84*bowl);
	}else if(age>TIP_RETURN && pool>.06){
		float dt=age-TIP_RETURN;
		q-=drop_lean(hit.x)*(TIP_Y+.075*(TIP_RETURN-PINCH));
		d=length(q);
		float s=(d-.002-dt*.358)*382.;
		float envelope=smoothstep(.0,.004,dt)*(1.-smoothstep(.018,.092,dt));
		slope=1.04*s*sin(1.57+abs(s)*.31)*exp(-.59*s*s)*envelope*smoothstep(.04,.52,pool);
		shade=.17*abs(slope);
	}
	// A subdued inverted reflection of the retreating column. Project
	// onto the eye axis, then warp by the moving slope of the puddle.
	if(age>.026 && age<.122 && to_eye.y>.06){
		vec2 away=to_eye.xz/max(.01,length(to_eye.xz));
		float h=.0216*smoothstep(.026,.071,age)*(1.-smoothstep(.062,.122,age));
		float u=dot(q,away)*to_eye.y/max(.01,length(to_eye.xz))/max(.001,h);
		float v=dot(q-drop_lean(hit.x)*u*h+train*.006,vec2(away.y,-away.x));
		float radius=.0021+.012*pow(clamp(1.-u,.0,1.),6.);
		float visible=smoothstep(.0,.14,u)*(1.-smoothstep(.78,1.,u))*smoothstep(.001,.011,h);
		shade+=visible*(.29+.71*pool)*(.23*exp(-abs(v-radius*.45)*950.)-.11*exp(-abs(v+radius*.43)*540.));
	}
	return vec3(q/max(d,.001)*slope+train,shade)*(1.-smoothstep(.036,.049,d));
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
	float pixel=length(fwidth(p))*.45;
	float aa = clamp(pixel,.001,.32);
	float fine = 1.-smoothstep(.033,.14,aa);
	float close = 1.-smoothstep(27.,79.,length(VERTEX));
	bool paving = world.y > .01;
	bool plaza = code.a < .68;
	vec2 address = origin_m+p;
	bool avenue=!ns || mod(floor(address.x/192.+.5),2.)>.5;
	float taper=ns || paving ? 0. : approach_taper(address);
	float divider=avenue ? mix(3.725,bridge_lines.x,taper) : 4.91;
	float sideline=avenue ? mix(7.17,bridge_lines.y,taper) : 7.21;
	float centre_line=avenue ? (x<divider ? 1.90 : 5.55) : 2.75;
	centre_line=mix(centre_line,.5*(bridge_lines.x+(x<divider?.144:bridge_lines.y)),taper);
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
	float berth_shadow=0.;
	vec3 glow = vec3(0.);
	// Actual recesses of the civic garden. Defer illumination until
	// crevices, porosity and the free-water film are known.
	vec3 planted_wash=vec3(.0);
	if(!paving) {
		float off = .033*sin(run*.45)+.068*sin(run*.127);
		float wheel = abs(x-centre_line+off)-.786;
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
		float bay_pos=20.;
		if(close>0. && x>4.92 && z>24. && z<49.){
			ivec2 block=ivec2(floor(p/192.)-map_cell)+ivec2(1);
			if(min(block.x,block.y)>=0 && max(block.x,block.y)<3){
				int side=ns?(q.x>0.?0:2):(q.y<0.?1:3);
				vec4 bay_row=berths[block.y*3+block.x];
				float bay=ns?(q.x>0.?bay_row.x:bay_row.z):(q.y<0.?bay_row.y:bay_row.w);
				bay_pos=mod(side>=2?-axis:axis,192.)-bay;
			}
		}
		float yellow = ribbon(x-.144,.047,aa)*step(15.,z);
		float nick = fine*(pitting-.7)*.026;
		float white = ribbon(x-divider,.064+nick,aa)*step(16.,z)*step(3.4,mod(z,6.));
		white += ribbon(x-sideline,.076+nick,aa)*step(13.5,z);
		white += ribbon(z-14.3,.21,aa)*step(x,7.2);
		white += ribbon(z-11.,1.69,aa)*ribbon(x,6.8,aa)*(1.-hatch(x,.83,.135,aa));
		// Direction chevrons always point along the flow of their own lane.
		float fwd = sign(cross_pos)*(ns ? -1. : 1.);
		vec2 a = vec2(x-centre_line,tile(axis-21.*fwd,48.)*fwd);
		float tip = ribbon(a.y+abs(a.x)*1.42-1.73,.17,aa*1.7)*ribbon(a.x,.73,aa);
		float tail = ribbon(a.x,.115,aa)*ribbon(a.y,1.63,aa);
		white += max(tip,tail)*step(16.,z)*step(x,7.1);
		white*=1.-ribbon(bay_pos-.32,3.48,aa)*ribbon(x-6.7,1.32,aa);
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
		if(abs(bay_pos)<3.9){
			berth_shadow=induction(vec2(x-6.7,bay_pos),aa,wear,grit_r,weather,pitting,
					base,glow,bed,cover,rough,finish);
		}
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
				float overhang = canopy_distance(delta,octant,int(round(code.a*255.)));
				roof_cover = 1.-smoothstep(.2,1.6,overhang);
				vec2 marker = (octant-vec2(45.7,73.))*vec2(.83,1.);
				vec2 bed_edge = max(abs(octant-vec2(37.,68.))-vec2(6.38,1.45),vec2(0.));
				// Grazing spill on wet slabs from the pylon fins, under-seat
				// rails and warm task lights. Keep the aggregate visible.
				float stand=.19/(1.+.42*dot(marker,marker));
				float sill=.26*exp(-length(bed_edge)*2.19);
				float overhead=.106*exp(-.13*overhang*overhang);
				planted_wash=code.rgb*(stand+sill)+vec3(1.,.66,.34)*overhead;
				base*=1.-.63*exp(-4.12*length(bed_edge));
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
	vec4 channel = vec4(0.);
	vec2 current = vec2(0.);
	vec2 suspended = vec2(0.);
	if(rain_detail>0 && !paving && x>7.2 && z>14. && length(VERTEX)<21. && aa<.046) {
		channel = channel_flow(x,z,cross_pos,ns?q.y:q.x,aa,pitting,current,suspended);
		float near = (1.-smoothstep(12.,21.,length(VERTEX)))*(1.-smoothstep(.019,.046,aa));
		channel *= near;
		current *= near;
		suspended *= near;
		// Only the rims move. Deep mirrors and high, dry aggregate keep
		// their original masks even when the nearest gutter runs full.
		bed += channel.z*(1.-metal)*smoothstep(.34,.49,bed);
	}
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
	if(plaza && paving && code.a<.37){
		// Diffuse return follows the stone, including dark grout. A
		// sharper reflection survives in the rain between raised slabs.
		vec3 scatter=clamp(base*4.7,vec3(.046),vec3(.81));
		float optical=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
		float film=.019+.086*damp+(.17+.54*optical)*pool;
		glow+=planted_wash*(scatter*(1.-.68*wet)*cavity_ao+film*(.53+.57*cloudy));
	}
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
	perturb += (ns ? channel.xy : channel.yx)*wet;
	base *= 1.-.38*suspended.y*wet;
	glow += wet*(vec3(.23,.31,.33)*channel.w+vec3(.115,.066,.03)*suspended.x);
	if(rain_detail>0 && length(VERTEX)<23. && wet>.04 && cover<.94 && aa<.036) {
		// A larger drop strikes at the same point and instant as the
		// ballistic spray in drizzle. The finer shower interleaves with it.
		vec2 drift = ns?current:current.yx;
		vec3 rings = rain_wave_flow(p,TIME,aa,pool,drift);
		vec2 drops = rings.xy;
		if(rain_detail>1 && aa<.004 && length(VERTEX)<2.64){
			float close_up=(1.-smoothstep(1.96,2.64,length(VERTEX)))*(1.-smoothstep(.001,.004,aa));
			vec3 cavity=rain_crater(p,TIME,pool,normalize(CAMERA_POSITION_WORLD-world),drift,pixel)*close_up;
			drops+=cavity.xy;
			rings.z*=1.-.84*close_up;
			base*=1.+wet*min(.0,cavity.z);
			glow+=wet*vec3(.26,.36,.43)*max(.0,cavity.z);
		}
		if(rain_detail>1) drops += .63*fine_rain(p,TIME,aa,pool,drift);
		drops *= inversesqrt(1.+.53*dot(drops,drops));
		// The wave train breaks at exposed aggregate and under tyres.
		// Preserve the impact coordinates shared with airborne splashes.
		float continuous=smoothstep(.14,.81,pool+.12*(cloudy-.5));
		float gaps=smoothstep(.08,.69,.33*shell+.43*cloudy+.36*grit_r+.16*height_delta);
		float weight=wet*(1.-cover)*(1.-smoothstep(10.,21.,length(VERTEX)));
		weight*=mix(.063,1.,continuous)*mix(.24,1.,gaps);
		perturb+=(.105+.086*pool)*drops*weight;
		// A raised lip catches the light most strongly on the lamp side.
		vec2 lamp_ray = vec2((6.97-x)*sign(cross_pos),((z<32.?20.:(z<58.?44.:72.))-z)*sign(ns?q.y:q.x));
		if(!ns) lamp_ray = lamp_ray.yx;
		vec2 direction = lamp_ray+vec2(.8,.32);
		vec2 slope = drops + pressure.xy*1.5;
		float shine = max(0.,dot(slope,direction)/max(.001,length(direction)));
		float lamp_fade = exp(-.08*dot(lamp_ray,lamp_ray))*float(!plaza);
		vec3 tint = mix(vec3(.15,.21,.26),vec3(.37,.29,.22),lamp_fade);
		// Signs and lamps light opposite sides of a capillary wave.
		// A trough turns the reflected lobe away. Intersecting trains
		// combine before this response so they can cancel or flash.
		float street_glint=dot(slope,vec2(.81,-.586));
		float grazing=1.-clamp(abs(dot(VIEW,NORMAL)),.0,1.);
		float highlight=shine*(.38+.89*shine)+.27*max(0.,street_glint);
		float resolved=(1.-smoothstep(.001,.006,pixel))*float(rain_detail>1);
		// Illuminate just the slope facing a source. A crest alone
		// does not emit light all the way around the impact.
		vec3 broad=tint*(highlight+.18*rings.z*shine)*(.23+.52*lamp_fade)
			+vec3(.027,.077,.108)*max(0.,-street_glint)*(.21+.68*pool)*grazing;
		if(resolved>.0){
			// The thin reflecting strip changes sides as the wave rolls.
			// Compensate for the pixel footprint at ordinary playing distance.
			vec3 incident=normalize(world-CAMERA_POSITION_WORLD);
			// Pool reflections track the free surface. Preserve only a
			// small amount of substrate roughness above the threshold.
			vec2 free_slope=mix(perturb,.226*slope,.86+.13*pool);
			vec3 surface=normalize(vec3(free_slope.x,1.,free_slope.y));
			vec3 ray=reflect(incident,surface);
			float width=.014+pixel*14.;
			float shop=exp(-abs(ray.y-.297)/width);
			float band=exp(-abs(ray.y-.547)/(.74*width));
			float facing=clamp(.5+.5*ray.x,.0,1.);
			float activity=smoothstep(.018,.43,length(slope));
			vec3 hot=mix(vec3(.22,.52,.68),tint*1.92,facing)*shop;
			hot+=vec3(.61,.52,.42)*band*lamp_fade;
			float ridge=pow(clamp(shine,.0,1.),4.);
			vec3 spec=(hot*activity*min(1.,.036/width)+tint*ridge)*(.66+.34*pool);
			broad=mix(broad,.29*broad+spec,.94*resolved);
			base*=1.-.27*weight*activity*resolved;
		}
		glow+=weight*broad;
		base*=1.-weight*.32*max(0.,-street_glint);
	}
	perturb+=pressure.xy;
	// Individual pinned beads on damp, unpooled aggregate. A submerged
	// grain ceases to act as a lens. Keep the existing pools, wake,
	// canopy and gutter masks, and their reflected signs, intact.
	float dew=0.;
	if(rain_detail>0 && aa<.0065 && pool<.31 && cover<.98){
		vec2 patch=mod(p+96.,192.)-96.;
		float outer=(1.-smoothstep(.0,.31,pool))*(1.-cover)*(1.-pressure.z);
		float hold=clamp(.23+.74*damp+.19*metal-.23*voids,.0,.98);
		vec4 beads=pinned_rain(patch,aa,TIME,.021,3.1);
		dew=outer*hold*beads.z;
		perturb+=beads.xy*dew*.81;
	}
	vec3 view_at = vec3(cross_pos,0.,axis);
	vec3 eye = view_at + (ns ? CAMERA_POSITION_WORLD-world : (CAMERA_POSITION_WORLD-world).zyx);
	// The sign lives in the street grid, outside the camera if necessary.
	// Let a wet road keep its virtual image when it is still resolvable.
	float reflection_reach=max(close,(1.-smoothstep(.095,.54,pixel))*(1.-smoothstep(225.,373.,length(VERTEX))));
	if(x<13.8 && z>9. && reflection_reach>.0) {
		float clarity=pool*(1.-.69*pressure.z)*(1.-smoothstep(.05,.23,pixel));
		vec2 ripple=bump*vec2(.138,.091)+vec2(cloudy-.5,grit_r-.6)*.24;
		ripple=ripple*(1.-.69*clarity)+perturb*(.93-.24*clarity);
		vec3 mirror=window_light(eye,view_at,ripple,ns,grit_r,clarity,pixel);
		// Grazing film catches more light. Use the existing aggregate
		// and exposed stones to interrupt highlights outside deep pools.
		float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),4.);
		float breakup=mix(.69+.42*shell+.15*grit_r,1.,pool);
		float film=(.011+.154*damp+.448*pool)*(.75+.62*fresnel);
		float junction=smoothstep(9.,13.5,z)*smoothstep(.0,2.7,z-x);
		glow+=mirror*reflection_reach*film*breakup*(.26+.76*cloudy)*(1.-.84*cover)*junction;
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
	ALBEDO*=1.-.26*dew;
	ROUGHNESS=mix(ROUGHNESS,.106,dew);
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
	visibility*=1.-.83*berth_shadow;
	ALBEDO*=1.-.69*berth_shadow;
	EMISSION*=1.-.86*berth_shadow;
	SPECULAR*=1.-.76*berth_shadow;
	AO=clamp(visibility,.1,1.);
	AO_LIGHT_AFFECT=.43;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX*vec4(perturb.x,0.,perturb.y,0.)).xyz);
}
