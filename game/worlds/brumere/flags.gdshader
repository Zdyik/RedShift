shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/rain_shelter.gdshaderinc"
#include "res://shaders/pavement_flow.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"

uniform sampler2D stone_beds : source_color, filter_linear_mipmap, repeat_disable;
// Measured linear brightness, one column per row of the quarry sheet.
// Retain the mineral colour without turning a course into a checkerboard.
const mat3 QUARRY = mat3(vec3(.244,.196,.230),vec3(.200,.087,.320),vec3(.130,.114,.215));
uniform sampler2D paver : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D facet : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dry : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chalk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// One GeometryInstance3D per city block, with up to four disjoint lots.
// Each entry is the centre and half-size of the building in local metres.
// The station platform and distant blocks leave these entries at zero.
instance uniform vec4 lot_0 = vec4(0.);
instance uniform vec4 lot_1 = vec4(0.);
instance uniform vec4 lot_2 = vec4(0.);
instance uniform vec4 lot_3 = vec4(0.);
// XY is the signed shop setback. Z is the four actual downpipe bits.
instance uniform vec4 outlets_0 = vec4(0.);
instance uniform vec4 outlets_1 = vec4(0.);
instance uniform vec4 outlets_2 = vec4(0.);
instance uniform vec4 outlets_3 = vec4(0.);
instance uniform bool close_plan = false;
instance uniform vec4 lamp_offsets = vec4(0.);
varying vec2 point;
varying vec2 margin;
varying flat float outside;
varying flat float horizontal;
varying flat float riser;
varying flat float offset_z;
varying flat float quarry_lot;
uniform vec2 origin;
varying vec3 survey;

void vertex(){
	survey = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz+vec3(origin.x,0.,origin.y);
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	// Railway-side footways are 16 m deep. Only the sheltered 7.2 m
	// boarding platforms should miss the street's surface water.
	outside = step(12.,size.y);
	horizontal = step(.7,NORMAL.y);
	riser = 1.-step(.5,abs(NORMAL.y));
	// Tile-local coordinates avoid sub-pixel crawl after a world origin shift.
	point = VERTEX.xz * size;
	if(riser>.5){
		// The platform has a 200 mm vertical return. Give the exposed
		// course real height and carry the top row's joints round it.
		float height = length(MODEL_MATRIX[1].xyz);
		point = vec2(abs(NORMAL.z)>.5 ? point.x : point.y, .212+(VERTEX.y-.5)*height);
	}
	margin = size*.5;
	offset_z = INSTANCE_CUSTOM.x;
	// Local plot dimensions and the railway side identify the order of
	// deliveries. Adjacent blocks do not inherit an identical flag layout.
	quarry_lot = hash12(lot_0.xy+lot_0.zw*vec2(1.73,2.29)+INSTANCE_CUSTOM.xz);
}

// A setback moves the plinth. The columns and downpipes stay aligned
// with the upper storey. Their grate centre is 258 mm along its diagonal.
void foundation(vec2 p,vec4 rect,vec4 outlets,inout float wall,inout float drain){
	if(rect.z<=.0) return;
	vec2 base = max(abs(p-rect.xy)-rect.zw-.13,vec2(0.));
	vec2 delta = p-rect.xy-.5*outlets.xy;
	vec2 v = abs(delta)-rect.zw-.5*abs(outlets.xy);
	vec2 corner = max(abs(v+.11)-.28,vec2(0.));
	wall = min(wall,min(length(base),length(corner)));
	int bit = (delta.x>0. ? 1 : 0)+(delta.y>0. ? 2 : 0);
	if((int(outlets.z) & (1<<bit))!=0){
		vec2 grate=vec2(v.x-v.y,v.x+v.y-.488)*.70710678-vec2(0.,.258);
		vec2 lip=max(abs(grate)-vec2(.178,.21),vec2(0.));
		drain=min(drain,length(lip));
	}
}

// The cosine-weighted sky aperture widens with receiver distance. These
// bounded profiles supply only the short-range part missing from SSAO.
float blocked(float gap,float reach) {
	return 1.-gap*inversesqrt(gap*gap+reach*reach);
}

void fragment(){
	vec2 p = point;
	float close = 1.-smoothstep(12.,53.,length(VERTEX));
	vec2 order=floor((survey.xz-point+40.)/80.);
	// Bed the footway independently of the platform nosing. Drift runs
	// through several courses, with smaller faults along the dressed edge.
	float street = outside*horizontal;
	vec2 warp = vec2(vnoise2(p*vec2(.87,1.52)+order),vnoise2(p*vec2(1.29,.85)-order));
	vec2 peck = texture(facet,p*1.32).rg-.5;
	vec2 block = p+street*(vec2(.064,.039)*(warp-.5)+.028*peck);
	vec2 brick = block / vec2(.744,.462);
	float row = floor(brick.y);
	// Select one course from the six rows of the stone scan. Preserve the
	// photographed joints and derivatives along both sides of each course.
	vec2 offset = hash22(vec2(row,8.137)+order);
	vec2 size = vec2(.744*(1.+.385*street*(offset.y-.5)),.462);
	brick.x = block.x/size.x+offset.x*4.47;
	vec2 dx = dFdx(p)/(size*6.);
	vec2 dy = dFdy(p)/(size*6.);
	vec2 cells_px = (abs(dx)+abs(dy))*6.;
	float resolved = 1.-smoothstep(.2,.86,max(cells_px.x,cells_px.y));
	// Course offsets vary between streets, independently of which
	// building detail tier is loaded. The absolute grid survives a rebase.
	vec2 uv = (brick+vec2(0.,floor(offset.y*6.)))/6.;
	float h = textureGrad(relief,uv,dx,dy).r;
	vec3 face = textureGrad(paver,uv,dx,dy).rgb;
	vec2 slope = textureGrad(facet,uv,dx,dy).rg;
	float pores = textureGrad(dry,uv,dx,dy).r;
	vec2 cell = hash22(floor(brick)+2.14+order);
	// The quarry assignment stays fixed. A grazing pixel spanning several
	// flags sees the mean grade and surface film, with the scan still visible.
	vec2 grade_key = mix(vec2(.5),cell,resolved);
	vec2 f = fract(brick);
	float recess = texture(grit,p*.723).r;
	float lime = textureGrad(chalk,p*.435+grade_key*.06,dFdx(p)*.435,dFdy(p)*.435).r;
	vec2 edge = min(f,1.-f)*size;
	float seam = min(edge.x,edge.y);
	float aa = max(.001,length(fwidth(p))*.46);
	// Lost corners are strongest on stones with a fractured shoulder.
	// Resolve the wear in metres and filter it before it becomes subpixel.
	float nearby = street*resolved*(1.-smoothstep(.009,.046,aa));
	float pit = vnoise2(p*22.3+order);
	float chip = smoothstep(.42,.78,pit+recess-.17+1.25*(.619-h))*nearby;
	float radius = (.008+.027*grade_key.x+.032*chip)*nearby;
	float clipped = max(.0,length(max(radius-edge,vec2(.0)))-radius+min(seam,radius));
	edge = max(vec2(.0),edge-vec2(clipped));
	seam = min(edge.x,edge.y);
	// Treat each joint separately. A long grazing footprint usually
	// averages several cross joints but still resolves their long returns.
	vec2 penumbra = max(vec2(.0005),fwidth(p)*.48);
	float mouth = .005+recess*.009+.008*chip+.003*nearby*grade_key.x;
	vec2 joints=(1.-smoothstep(vec2(.001),mouth+penumbra,edge))
		*(mouth/(mouth+penumbra));
	float joint = max(joints.x,joints.y)*close*(1.-smoothstep(.33,1.13,cells_px.y));
	float flake = (1.-smoothstep(.0,.042,seam))*smoothstep(.29,.58,lime+.29*recess+.19*chip)*resolved;
	float bevel = (1.-smoothstep(.001,mouth+.008+.013*chip+aa,seam))*nearby;
	float fracture = bevel*chip;
	float open_air = outside*horizontal*rain_exposure(survey,length(VERTEX));
	float worn = smoothstep(.122+.233*open_air,.29+.26*open_air,lime+.43*recess)*close;
	vec2 kerb = margin-abs(p);
	float exposed = min(kerb.x,kerb.y);
	float channel = outside*(1.-smoothstep(.4,1.06,exposed));
	// The distant slab has no lot metadata. Keep the broad depressions
	// fixed and fade the quarry-specific variation with the close stones.
	float path=outside*horizontal*(1.-smoothstep(.36,1.21,abs(exposed-1.84+.76*(recess-.17))));
	float base = vnoise2(p*.544+order)*.66+vnoise2(p*1.814+order)*.29;
	worn=max(worn,path*(.37+.39*base));
	base += .23*open_air*close*(vnoise2(p*.78+vec2(8.21,-4.31)*quarry_lot)-.5);
	float film = smoothstep(.58,.78,base+.12*grade_key.x+.22*channel-(h-.49)*.54)*mix(.4,1.,outside);
	float filling = planet_weather.y;
	film *= mix(.31,1.,filling);
	// The median flag height is .63 in this displacement scan. A slight
	// crossfall drains whole courses towards the inner face of the kerb.
	// Pitted faces retain drops well after the polished areas have dried.
	float runnel = 1.-smoothstep(.035,.29,abs(exposed-.58+.49*(recess-.16)));
	float depression = base+.161*(grade_key.x-.5)+1.61*(.63-h)+.26*(lime-.38)+.164*runnel+.073*path;
	depression += .114*fracture+.124*street*(warp.y-.5);
	float damp = pore_wetness(smoothstep(.14,.68,depression+.12*joint));
	float sheen = open_air*paving_water(depression+.094*joint,aa);
	float soaked = damp*mix(.34,1.,smoothstep(.1,.56,depression+.08*channel));
	film = mix(film,max(soaked,sheen),open_air);
	float occlusion = 0.;
	float trapped = 0.;
	float oxide = 0.;
	float direct = 0.;
	float caster = 0.;
	if(lot_0.z>0. && horizontal>.5 && close>0.){
		vec2 plan = p+vec2(0.,offset_z);
		vec2 a = abs(plan);
		float wall = 80.;
		float drain = 80.;
		foundation(plan,lot_0,outlets_0,wall,drain);
		foundation(plan,lot_1,outlets_1,wall,drain);
		foundation(plan,lot_2,outlets_2,wall,drain);
		foundation(plan,lot_3,outlets_3,wall,drain);
		// Lamp footings are round. The end lamps remain over both slabs
		// alongside the railway, but there is no mid-rail post.
		vec2 corner = abs(a-32.85);
		float along_x = plan.y<0. ? lamp_offsets.x : lamp_offsets.y;
		float along_z = plan.x<0. ? lamp_offsets.z : lamp_offsets.w;
		float lamp = min(length(corner),length(vec2(plan.x-along_x,corner.y)));
		if(margin.y>24.) lamp = min(lamp,length(vec2(corner.x,plan.y-along_z)));
		if(close_plan){
			// A different lamp plan, a pair of stone gateposts and broad
			// steps. Only the moving rain front can refill the low spots.
			lamp=min(length(plan-vec2(sign(p.x)*27.48,-26.19)),length(plan-vec2(sign(p.x)*26.21,26.98)));
			lamp=min(lamp,min(length(vec2(a.x-16.9,p.y+21.76)),
				length(vec2(a.x-29.87,abs(p.y-6.02)-3.72))));
			foundation(plan,vec4(sign(p.x)*5.7,-31.,.615,.615),vec4(0.),wall,drain);
			wall=min(wall,length(max(abs(plan-vec2(0.,-23.))-vec2(10.43,4.0675),vec2(0.))));
			wall=min(wall,length(max(abs(vec2(a.x-10.39,p.y+27.))-.4915,vec2(0.))));
			float worn_path=(1.-smoothstep(2.2,5.46,a.x))*(1.-smoothstep(-27.3,-24.9,p.y));
			float wet_flags=clamp(.72*filling+.44*planet_runoff.w+.53*planet_weather.x,0.,1.);
			float basin=close*open_air*worn_path*wet_flags*smoothstep(.08,.53,depression+.17*channel);
			film=max(film,basin);
			sheen=max(sheen,basin*.91);
			worn=max(worn,worn_path*close);
			// Minster gate wheel, 86 mm wide, 4.67 m from the hinge.
			// Each swing polishes the high grains, skipping the mortar.
			vec2 swing=vec2(4.99-a.x,plan.y+31.278);
			float sweep=abs(length(swing)-4.67+.012*(pit-.5));
			float finish=1.-smoothstep(.016,.051+aa,sweep);
			float end=smoothstep(2.39,2.58,swing.x)*smoothstep(-.02,.17,swing.y);
			caster=nearby*finish*end*(1.-joint)*(.31+.53*smoothstep(.13,.41,recess+.46*lime));
			worn=max(worn,caster);
			pores*=1.-.33*caster;
			face*=mix(vec3(1.),vec3(.67,.53,.43),caster);
		}
		float post = length(abs(p)-vec2(32.,margin.y-.46));
		float gap = max(0.,min(lamp-.38,post-.154));
		float edge_gap = max(0.,min(kerb.x-.39,kerb.y-.4));
		float socket = .37*blocked(gap,.044)+.22*blocked(gap,.166);
		float foot = .24*blocked(wall,.071)+.15*blocked(wall,.42);
		float lip = .22*blocked(edge_gap,.025);
		occlusion = close*max(max(foot,socket),lip);
		float wear = smoothstep(.09,.42,recess+.41*lime+.59*(.51-h));
		// The gas mantle is directly above the foot, so the flange
		// shelters the receiver from that light more than a distant wall.
		direct = close*(.11+max(.54*blocked(gap,.104),.21*blocked(wall,.039)));
		float gasket = 1.-smoothstep(.004,.019+.027*wear+aa,gap);
		float dust = 1.-smoothstep(.0,.086+.134*wear,wall);
		float fleck = .36*wear+.64*smoothstep(.14,.39,recess+lime);
		oxide = close*(1.-smoothstep(.008,.065+.141*fleck,gap))*(.28+.72*fleck);
		trapped = close*max(.72*gasket,max(.52*dust,.29*lip));
		// A damp stone is not necessarily mirror-smooth. Only surface
		// water above the pores produces the narrow specular response.
		float runoff = 1.-smoothstep(.005,.13+.21*wear+.083*joint,drain);
		float puddle = close*runoff*paving_water(.34+.26*wear+.27*runoff+.11*joint,aa);
		// Salt dries out in islands along the outer limit of the damp
		// bed. A deep mortar joint carries rust farther across the flag.
		float dist=min(drain,min(wall,gap));
		float reach=.029+.067*wear+.057*pit+.082*joint;
		float pocket=(1.-smoothstep(.003,reach,dist))*nearby;
		float silt=pocket*smoothstep(.28,.68,.38*pit+.46*fleck+.29*joint);
		float salt=(1.-smoothstep(.003,.017+aa,abs(.78*reach-dist)))*silt;
		oxide=max(oxide,runoff*silt);
		face=face*mix(vec3(1.),vec3(.51,.56,.39),silt)+vec3(.17,.145,.09)*salt;
		trapped=max(trapped,.53*silt);
		film=max(film,pocket*damp*.79);
		sheen = max(sheen,puddle*open_air);
		film = max(film,max(.87*puddle*open_air,.5*oxide));
		trapped = max(trapped,.54*puddle);
	}
	float grain_height = 0.;
	if(riser>.5){
		// Sawn coping over a recessed bed. Water and brake dust settle
		// below the drip lip and along the bottom course.
		float cut = 1.-smoothstep(.004,.013+aa,abs(p.y-.154));
		float soot = 1.-smoothstep(.024,.118+.044*lime,p.y);
		trapped = .51*soot+.39*cut;
		occlusion = .37*soot+.42*cut;
		grain_height = .004*recess-.006*cut-.005*joint;
		face *= .88+.41*smoothstep(.155,.175,p.y);
		film = max(film,.57*soot);
	}
	if(horizontal>.5 && close>.0){
		// One photographic cut per whole flag, even at the kerb. Fossils
		// are occasional; moss survives only in the wet outer courses.
		vec2 centre = p+(.5-f)*size;
		vec2 rim = margin-abs(centre);
		float page = floor(fract(cell.x+quarry_lot)*9.);
		if(page==1. && cell.y<.76) page = 0.;
		if(page==7. && (outside<.5 || min(rim.x,rim.y)>1.15)) page = 6.;
		vec2 cut = (f-.5)*vec2(.94,.584);
		if(cell.y>.5) cut.x = -cut.x;
		if(offset.y>.5) cut.y = -cut.y;
		cut += vec2(.5,.33+.34*cell.y);
		vec3 mineral = patina_face(stone_beds,page,cut,5.64*max(length(dx),length(dy)));
		int bed = int(page);
		float reference = QUARRY[bed/3][bed%3];
		vec3 grade = clamp((mineral+.037)/(reference+.037),vec3(.35),vec3(1.92));
		float gain = dot(grade,vec3(.3,.6,.1))-1.;
		float cut_weight = close*resolved*smoothstep(.004,.018+aa,seam);
		face *= mix(vec3(1.),grade,(.66+.151*street)*cut_weight);
		pores = clamp(pores-.115*gain*cut_weight,.14,1.);
		grain_height = .00078*gain*cut_weight*(1.-.46*film);
		// The scan's central 80% is just .083 in the relief channel.
		// Drop the broken shoulders below the face, even on a damp flag.
		grain_height += (.012*(h-.63)*nearby-.0057*bevel-.0042*fracture)*(1.-.90*sheen);
	}
	vec3 stone = mix(COLOR.rgb,face*.84,.68);
	grain_height-=.0027*caster;
	stone *= mix(.82,1.14,grade_key.y)*(.65+.86*lime+.36*recess);
	stone *= 1.-.46*joint-.14*flake-.105*fracture;
	stone *= mix(vec3(1.),vec3(.88,.955,1.03),street*(.52+.48*film));
	stone *= mix(.97,.64-.082*open_air,film)*mix(1.,.72,channel)*(1.-.16*sheen);
	stone *= mix(.57,.86+.11*worn,horizontal);
	stone *= 1.-.16*runnel*outside*horizontal*(.47+.76*recess);
	// Leave the direct lamp light alive. Fine deposits tint the contact
	// band, while the wider loss of diffuse sky belongs in the AO term.
	stone *= mix(vec3(1.),vec3(.48,.45,.42),trapped);
	stone *= mix(vec3(1.),vec3(.91,.72,.59),oxide);
	ALBEDO = stone;
	// Each slab has a slight pitch. On a wet evening contiguous flags
	// catch different parts of a lamp, broken by their own mineral grain.
	float levelling = (1.-mix(.79,.417,street)*film)*(1.-.876*sheen);
	slope += (grade_key-.5)*.067*open_air+peck*(.17+.45*bevel)*nearby;
	NORMAL = relief_normal(VERTEX,bump_dd(VERTEX,NORMAL,grain_height,1.),p,slope,(horizontal+.56*riser)*(.35+1.11*close)*levelling);
	if (open_air>.001 && close>.001 && aa<.089) {
		bool side = kerb.x<kerb.y;
		vec2 fall = side ? vec2(sign(p.x),0.) : vec2(0.,sign(p.y));
		fall = (MODEL_MATRIX*vec4(fall.x,0.,fall.y,0.)).xz;
		fall /= max(.001,length(fall));
		vec2 course = vec2(-exposed,side ? p.y : p.x);
		vec2 wave = runoff_slope(course,fall,base,runnel,aa,sheen);
		vec2 current = runoff_velocity(fall,runnel,sheen);
		vec4 hit = struck_surface(survey.xz,TIME,aa,sheen,current,(mat3(INV_VIEW_MATRIX)*VIEW).xz);
		hit *= max(sheen,.58*film)*open_air;
		wave += hit.xy;
		ALBEDO = ALBEDO*(1.-.52*hit.z)+hit.w*(vec3(.076,.091,.106)+.37*ALBEDO);
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(wave.x,0.,wave.y));
	}
	AO = (1.-joint*.41-.119*fracture)*(1.-occlusion);
	AO_LIGHT_AFFECT = max(direct,.29*bevel);
	float finish = mix(pores*.88+.04,.24+.09*pores,film)+.13*joint-.1*worn;
	finish += .086*fracture+.058*street*(warp.x+grade_key.y-1.);
	finish = mix(finish,.084+.033*pores+.021*planet_weather.x+rain_blur(aa),sheen);
	ROUGHNESS = filtered_roughness(clamp(finish,.105,.98),NORMAL);
	// Only exposed flagstones near the kerb see the open avenue.
	// The dark returns behind them still pick up local shop lamps.
	vec3 world_n=mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
	float incidence=clamp(dot(world_n,eye),0.,1.);
	float sky=(1.-smoothstep(1.2,3.74,exposed))*open_air;
	float grazing=.022+.978*pow(1.-incidence,5.);
	float aperture=smoothstep(.0,.25,2.*incidence*world_n.y-eye.y+.073);
	EMISSION=vec3(.173,.205,.248)*sky*grazing*aperture*(.205*film+.44*sheen)*(1.-.88*joint)*(1.-trapped);
	CLEARCOAT = open_air*film*(.13+.22*sheen);
	CLEARCOAT_ROUGHNESS = .174+.18*joint+.092*planet_weather.x;
}
