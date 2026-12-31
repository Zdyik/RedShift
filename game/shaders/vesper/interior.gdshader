shader_type spatial;
#include "res://shaders/vesper/lamp_return.gdshaderinc"
uniform sampler2D terrazzo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D satin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D inlays : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D cement : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scuff : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D polish : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hairlines : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D facing : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 metres;
varying vec2 half_span;
varying flat vec3 u_axis;
varying flat vec3 v_axis;
varying flat vec4 paint;
varying flat vec2 cut;

void vertex(){
	vec3 span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX*span;
	metres = abs(NORMAL.y) > .5 ? p.xz : (abs(NORMAL.x) > .5 ? p.zy : p.xy);
	half_span = .5 * (abs(NORMAL.y) > .5 ? span.xz : (abs(NORMAL.x) > .5 ? span.zy : span.xy));
	u_axis = normalize(abs(NORMAL.x)>.5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[0].xyz);
	v_axis = normalize(abs(NORMAL.y)>.5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[1].xyz);
	paint=COLOR;
	// Seed by local batch position, independent of planet origin shifts.
	cut=fract((1.+float(INSTANCE_ID))*vec2(.38196,.75488));
}
float stripe(float d,float w,float aa){ return 1.-smoothstep(w-aa,w+aa,abs(d)); }
// Factory profiles use metres along the rolling direction. The ceiling
// tags are reserved for the two suspended systems and never touch glass.
vec2 batch_hash(vec2 cell){
	vec3 q=fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.xx+q.yz)*q.zy);
}
// Four square lacquer panels. Cut each to its frame and clamp the largest
// mip footprint so even narrow side faces never pick up an adjacent print.
vec3 wall_inlay(vec2 p,vec2 half_size,float tag,float aa){
	float id=mod(round((tag-.8)*50.),4.);
	vec2 tile=vec2(mod(id,2.),floor(id*.5));
	float span=max(.01,max(half_size.x,half_size.y));
	float px=.5*float(textureSize(inlays,0).x);
	float radius=clamp(aa*px/span,1.,px*.063);
	vec2 st=vec2(.5)+p*vec2(.475,-.475)/span;
	float inset=max(.025,1.5*radius/px);
	return textureLod(inlays,(tile+clamp(st,vec2(inset),vec2(1.-inset)))*.5,log2(radius)).rgb;
}
void fragment(){
	bool wood = paint.r > paint.b*1.35 && (paint.a>.96 || (paint.a>.63 && paint.a<.69));
	bool floor_panel = paint.a < .56;
	float aa = max(.001,length(fwidth(metres))*.42);
	float near = 1.-smoothstep(.03,.125,aa);
	vec2 border = half_span-abs(metres);
	vec2 rolled = (1.-smoothstep(vec2(.0),vec2(.012+aa),border))*sign(metres)*near;
	vec2 uv = metres/vec2(1.2,1.8);
	vec2 stock_uv = uv+cut;
	float wear = texture(scuff, stock_uv*.57).r;
	vec3 tex = texture(cement,stock_uv*.38).rgb;
	vec2 n = (texture(relief,metres*.47+cut).rg-.5)*.15;
	float rough = .29+.22*wear;
	float metal = .18;
	vec3 base = paint.rgb * (.46+tex*2.2);
	if(wood){
		vec2 grain_uv = (half_span.x>half_span.y ? metres.yx : metres)*vec2(.51,.213)+cut;
		base = paint.rgb*(.37+texture(grain,grain_uv).rgb*2.42);
		n = (texture(wood_normal,grain_uv).xy-.5)*.41;
		rough = .26+.28*wear;
		metal = .09;
		uv = vec2(metres.x/.48,metres.y/3.);
		if (half_span.y>1. && half_span.x<.19) {
			// Separate grain cuts and darkened feet on the suite returns.
			vec3 old=texture(oak,grain_uv*vec2(.51,1.67)).rgb;
			float foot=1.-smoothstep(.06,.54,metres.y+half_span.y+.19*wear);
			base=mix(base,paint.rgb*(vec3(.19)+old*vec3(4.21,7.15,8.9)),.64);
			base*=.83+.21*cut.x-.35*foot;
			rough+=.07*foot;
		}
	}
	if(paint.a>.56 && paint.a<.69){
		// Long sound slots in the timber above the observational walk.
		// Elsewhere the ceiling is a series of stamped metal cassettes.
		vec2 pitch=wood ? vec2(.235,2.045) : vec2(1.35,1.02);
		uv=metres/pitch;
		vec2 key=floor(uv+.5);
		vec2 margin=abs(fract(uv+.5)-.5)*pitch;
		vec2 id=batch_hash(key+cut);
		float edge=min(margin.x,margin.y);
		float bead=stripe(edge-.018,.006,aa);
		if(wood){
			vec3 veneer=texture(oak,metres*vec2(.49,.34)+id).rgb;
			base*=vec3(.61)+veneer*vec3(5.91,11.4,19.);
			base*=.86+.34*id.y;
			// Warm spill from the concealed strips on each window head.
			float bounce=1.-smoothstep(.71,4.05,min(border.x,border.y));
			EMISSION=base*(.021+.084*bounce);
			rough=.36+.18*wear;
		} else {
			vec3 powder=texture(facing,metres*.76+id).rgb;
			base*=.35+2.11*powder+.37*id.y;
			float air=step(.73,id.x)*smoothstep(.041,.089,edge);
			float fin=fract(metres.y*13.4)-.5;
			float slit=stripe(fin,.246,aa*13.4)*air*(1.-smoothstep(.019,.038,aa));
			base*=1.-.69*slit;
			n.y+=.21*slit*sign(fin);
			float stud=stripe(length(margin-.055),.014,aa);
			base+=stud*vec3(.17,.104,.05)*near;
			rough=.54+.18*wear;
			metal=.42;
		}
		base*=1.-.51*stripe(edge,.008,aa)+.21*bead*near;
	} else if(paint.a>=.69 && paint.a<.75){
		// Rolled fascia, returned flanges, and the covers between posts.
		bool upright=half_span.y>half_span.x;
		vec2 st=upright ? metres.yx : metres;
		vec2 span=upright ? half_span.yx : half_span;
		float dist=span.y-abs(st.y);
		float folded=stripe(dist-.027,.007,aa);
		float chip=texture(hairlines,st*vec2(.41,1.35)+cut).r;
		float brushed=texture(scuff,st*vec2(.61,4.1)+cut).r;
		float lip=1.-smoothstep(.014,.098,dist);
		float screw=stripe(length(abs(st)-span+vec2(.066,.054)),.013,aa);
		base=paint.rgb*(.44+1.06*brushed)+vec3(.018,.021,.023)*wear;
		// A return duct over each window and a matching grille close to
		// floor height. Header signs are too tall to receive these cuts.
		if(span.x>1.1 && span.y>.11 && span.y<.2){
			float groove=fract(st.x*19.6)-.5;
			float cutout=stripe(st.y,.068,aa)*stripe(groove,.25,aa*19.6);
			float end=1.-smoothstep(span.x-.28,span.x-.215,abs(st.x));
			base*=1.-cutout*end*.88*(1.-smoothstep(.011,.035,aa));
		}
		base*=1.-.69*folded*near;
		base=mix(base,vec3(.36,.33,.26),near*clamp(.88*screw+chip*(.28+.63*lip),0.,1.));
		rough=.23+.31*brushed+.13*chip;
		metal=.54;
	} else if(paint.a>.77 && paint.a<.96){
		// Natural variations in the substrate under the lacquer.
		float paper=texture(facing,metres*1.12+cut).g;
		float ink=texture(oak,metres*vec2(1.4,.51)+cut).r;
		base = wall_inlay(metres,half_span,paint.a,aa)*(.57+1.31*paper+.83*ink);
		metal = .31;
		rough = .49+.17*wear;
		EMISSION = base*(.085+.27*smoothstep(-.81,.85,metres.y));
	} else if(paint.a>=.75 && paint.a<=.77){
		// The lift is folded sheet, never an array of stone tiles.
		vec2 brush_uv = metres*vec2(3.8,.37)+cut;
		float h = metres.y+half_span.y;
		float brushed = texture(scuff,brush_uv).r;
		float dings = texture(hairlines,metres*vec2(1.3,1.9)+cut).r;
		float gunk = 1.-smoothstep(.008,.19,h+.067*(wear-.5));
		float bright = clamp(1.41*dings*near+.24*smoothstep(.76,.9,brushed),0.,1.);
		vec3 steel = paint.rgb*(.49+.71*wear+.26*brushed);
		vec3 alloy = texture(satin,metres*.47+cut).rgb;
		steel *= clamp(alloy/vec3(.34,.28,.201),vec3(.33),vec3(1.83));
		base=mix(steel*(1.-.52*gunk),vec3(.62,.678,.751),bright*.66);
		rough=max(.37,.43+.15*brushed+.15*gunk-.062*bright+.26*(.28-alloy.g));
		metal=.68+.19*bright;
		n=vec2((brushed-.51)*.105,(wear-.51)*.029)*near;
	} else if(floor_panel){
		bool lobby = paint.a < .36;
		vec2 p = metres;
		vec2 at = p+vec2(0.,lobby ? -27.5 : 4.);
		float lane = lobby ? min(abs(at.x),abs(at.y)) : abs(at.x);
		// Each honed stone has a different cut and polish. Slip marks
		// and finer scratches run along the brass circulation strips.
		vec2 slab = floor(p/1.35+.5);
		vec2 shift = batch_hash(slab+cut);
		vec2 marbling = p*.19+shift;
		vec3 stone = texture(marble,marbling).rgb;
		float burnish = texture(polish,marbling).r;
		vec3 cast=texture(facing,p*.91+shift).rgb;
		vec3 chips=textureGrad(terrazzo,p*.41+shift,dFdx(p)*.41,dFdy(p)*.41).rgb;
		float grit=clamp((chips.g-.041)*3.8,-.15,.71);
		base *= (.51+stone*1.14)*(.83+.33*shift.x);
		base *= (.45+2.21*cast)*(1.+grit*.86);
		float along = lane == abs(at.x) ? at.y : at.x;
		float travel = (1.-smoothstep(.14,.94,lane))*.72;
		float score = texture(scuff,vec2(lane*2.64,along*.33)).r;
		float tracked = travel*smoothstep(.24,.84,score*.61+wear*.47);
		float runner = smoothstep(.86,.9,lane)*(1.-smoothstep(1.69,1.72,lane));
		float pattern = abs(fract((along+abs(lane-1.28))*1.83)-.5);
		metal = .064+.071*runner;
		rough = .216+.16*burnish+.101*wear-.092*tracked+.097*shift.y-.112*grit;
		float border_ink = stripe(lane-1.65,.019,aa)+stripe(lane-.94,.019,aa);
		border_ink += runner*stripe(pattern,.029,aa)*.34*near;
		if(lobby){
			float r = length(at);
			float phi = atan(at.y,at.x+.00001);
			runner = mix(runner,1.,1.-smoothstep(3.08,3.1,r));
			border_ink *= smoothstep(3.1,3.13,r);
			border_ink += stripe(r-3.1,.042,aa)+stripe(r-2.61,.023,aa)+stripe(r-1.2,.03,aa);
			float ticks = abs(fract(phi*11.459156)-.5);
			border_ink += stripe(ticks,.057,aa)*stripe(r-2.83,.114,aa);
			border_ink += stripe(r-1.54-.78*cos(phi*8.),.027,aa);
			border_ink += stripe(r-1.53+.72*cos(phi*8.),.019,aa);
		}
		base = mix(base,base*vec3(.09,.14,.24)+chips*vec3(.53,.65,.81),runner);
		float inlay = clamp(border_ink,0.,1.);
		base = mix(base*(1.-.11*tracked),vec3(.55,.326,.11)*(.64+.52*score),inlay);
		metal = mix(metal,.73,inlay);
		rough = mix(rough,.21+.17*wear,inlay);
		// Scratches break the lacquer along the circulation strips.
		float traffic=1.-smoothstep(.5,2.1,lane);
		float scratches=texture(hairlines,vec2(along*.53,lane*1.18)+shift).r;
		float damage=clamp((1.32*scratches+.29*smoothstep(.74,.92,score))*near,0.,1.);
		float flake=damage*inlay*(.6+.4*traffic);
		base=mix(base,vec3(.12,.084,.046),flake*.84);
		base*=1.-.13*traffic*smoothstep(.53,.82,wear)*score;
		rough+=damage*.21-.065*traffic+.04*flake;
		n += (texture(relief,p*.72+shift).rg-.5)*.072*(1.-tracked);
		uv = p/1.35;
		// Polish rolls off at the grout channel. Faint aggregate chips
		// follow the edges of the replaceable stone slabs.
		vec2 from_seam=fract(uv+.5)-.5;
		vec2 lip=1.-smoothstep(vec2(.0),vec2(.014+aa),abs(from_seam)*1.35);
		float rim=max(lip.x,lip.y)*near;
		n-=.24*lip*sign(from_seam)*near;
		base*=1.-rim*(.15+.29*wear);
		rough+=rim*.16;
		if(!lobby){
			// Curved falloff from the toe lights only along the glass.
			// Gaskets interrupt the light every 3.76 m at the mullions.
			vec2 q=abs(p);
			float sill=18.543-max(q.x,q.y);
			float x=abs(fract(min(q.x,q.y)/3.76+.5)-.5)*3.76;
			float gap=smoothstep(.037,.215,x);
			float bounce=gap*(1.-smoothstep(.1,.94,sill))*smoothstep(.0,.143,sill);
			EMISSION=base*vec3(.031,.112,.132)*bounce*(.62+.61*burnish);
			rough+=.086*(1.-smoothstep(.03,.286,sill))*(.65+.61*wear);
		}
	}
	vec2 lines = abs(fract(uv+.5)-.5);
	float seam = stripe(min(lines.x,lines.y),.003,aa)*near;
	if(!floor_panel && (paint.a<.96 || min(half_span.x,half_span.y)<.35)) seam=0.;
	if(paint.a>.96 && !wood && half_span.y>1.){
		vec3 plaster=texture(facing,stock_uv*.81).rgb;
		base*=.38+2.37*plaster;
		float foot=1.-smoothstep(.012,.42,metres.y+half_span.y+.18*(wear-.49));
		float joint=1.-smoothstep(.0,.043+aa,min(lines.x,lines.y));
		float grit=smoothstep(.42,.83,texture(scuff,stock_uv*vec2(.96,3.8)).r);
		float dirt=(.14+.41*grit)*foot+joint*grit*.19*near;
		base*=1.-dirt;
		rough+=.11*dirt;
	}
	ALBEDO = base*(1.-.77*seam)+(.013+.041*wear)*length(rolled);
	ROUGHNESS = clamp(rough,.13,.91);
	METALLIC = metal;
	vec2 slope = n+.32*rolled;
	NORMAL = normalize(NORMAL+u_axis*slope.x+v_axis*slope.y);
	if(abs(half_span.x-13.5)<.01 && abs(half_span.y-2.04)<.01 && paint.a>.56 && paint.a<.69){
		// The long centre rail and the cove run beyond the foreground
		// budget. Integrate their broad return on the pressed ceiling.
		float z=abs(metres.y);
		float pendant=exp(-max(.0,z-.33)*2.81);
		float lip=exp(-abs(z-1.51)*13.);
		EMISSION+=ALBEDO*(vec3(.57,.44,.32)*pendant+vec3(.11,.38,.41)*lip+.115);
	}
	EMISSION+=nearby_strips(VERTEX,VIEW,NORMAL,INV_VIEW_MATRIX,ALBEDO,ROUGHNESS,METALLIC);
}
