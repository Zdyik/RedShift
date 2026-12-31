shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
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
varying vec2 point;
varying vec2 margin;
varying flat float outside;
varying flat float horizontal;
varying flat float riser;
varying flat float offset_z;
varying flat float quarry_lot;

void vertex(){
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	outside = step(18.,size.y);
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

// Distance to the actual plinth and the projecting corner columns. The
// rainwater pipe bends outwards and discharges 383 mm beyond each corner.
void foundation(vec2 p,vec4 rect,inout float wall,inout float drain){
	if(rect.z<=.0) return;
	vec2 v = abs(p-rect.xy)-rect.zw;
	vec2 base = max(v-.13,vec2(0.));
	vec2 corner = max(abs(v+.11)-.28,vec2(0.));
	wall = min(wall,min(length(base),length(corner)));
	drain = min(drain,length(v-.383));
}

// The cosine-weighted sky aperture widens with receiver distance. These
// bounded profiles supply only the short-range part missing from SSAO.
float blocked(float gap,float reach) {
	return 1.-gap*inversesqrt(gap*gap+reach*reach);
}

void fragment(){
	vec2 p = point;
	float close = 1.-smoothstep(9.,39.,-VERTEX.z);
	vec2 brick = p / vec2(.744,.462);
	float row = floor(brick.y);
	// Select one course from the six rows of the stone scan. Preserve the
	// photographed joints and derivatives along both sides of each course.
	vec2 dx = dFdx(brick)/6.;
	vec2 dy = dFdy(brick)/6.;
	vec2 cells_px = (abs(dx)+abs(dy))*6.;
	float resolved = 1.-smoothstep(.2,.86,max(cells_px.x,cells_px.y));
	vec2 offset = hash22(vec2(row,8.137));
	brick.x += offset.x*4.47;
	vec2 uv = (brick+vec2(0.,floor(offset.y*6.)))/6.;
	float h = textureGrad(relief,uv,dx,dy).r;
	vec3 face = textureGrad(paver,uv,dx,dy).rgb;
	vec2 slope = textureGrad(facet,uv,dx,dy).rg;
	float pores = textureGrad(dry,uv,dx,dy).r;
	vec2 cell = hash22(floor(brick)+2.14);
	// The quarry assignment stays fixed. A grazing pixel spanning several
	// flags sees the mean grade and surface film, with the scan still visible.
	vec2 grade_key = mix(vec2(.5),cell,resolved);
	vec2 f = fract(brick);
	float recess = texture(grit,p*.723).r;
	float lime = textureGrad(chalk,p*.435+grade_key*.06,dFdx(p)*.435,dFdy(p)*.435).r;
	vec2 edge = min(f,1.-f)*vec2(.744,.462);
	float seam = min(edge.x,edge.y);
	float aa = max(.001,length(fwidth(p))*.46);
	float joint = (1.-smoothstep(.001,.005+recess*.009+aa,seam))*close*resolved;
	float flake = (1.-smoothstep(.0,.035,seam))*smoothstep(.22,.41,lime+.23*recess)*resolved;
	float worn = smoothstep(.122,.29,lime+.43*recess)*close;
	vec2 kerb = margin-abs(p);
	float exposed = min(kerb.x,kerb.y);
	float channel = outside*(1.-smoothstep(.4,1.06,exposed));
	float base = vnoise2(p*.544)*.66+vnoise2(p*1.814)*.29;
	float film = smoothstep(.58,.78,base+.12*grade_key.x+.22*channel-(h-.49)*.54)*mix(.4,1.,outside);
	// Broken ribbons of water in low paving. Cover the horizontal bed
	// outside the shops without glazing stairs or platform edges.
	float sheen = outside*horizontal*smoothstep(.36,.61,base+.12*channel-(h-.5)*.82);
	film = max(film,sheen*(.87+.13*worn));
	float occlusion = 0.;
	float trapped = 0.;
	float oxide = 0.;
	float direct = 0.;
	if(lot_0.z>0. && horizontal>.5 && close>0.){
		vec2 plan = p+vec2(0.,offset_z);
		vec2 a = abs(plan);
		float wall = 80.;
		float drain = 80.;
		foundation(plan,lot_0,wall,drain);
		foundation(plan,lot_1,wall,drain);
		foundation(plan,lot_2,wall,drain);
		foundation(plan,lot_3,wall,drain);
		// Lamp footings are round. The end lamps remain over both slabs
		// alongside the railway, but there is no mid-rail post.
		vec2 corner = abs(a-32.85);
		float lamp = min(length(corner),length(vec2(a.x,corner.y)));
		if(margin.y>24.) lamp = min(lamp,length(vec2(corner.x,a.y)));
		float post = length(abs(p)-vec2(32.,margin.y-.46));
		float gap = max(0.,min(lamp-.28,post-.154));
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
		float runoff = 1.-smoothstep(.032,.24+.33*wear,drain);
		float puddle = close*runoff*smoothstep(.23,.65,wear+.38*runoff);
		film = max(film,max(.87*puddle,.5*oxide));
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
		vec2 centre = p+(.5-f)*vec2(.744,.462);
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
		face *= mix(vec3(1.),grade,.66*cut_weight);
		pores = clamp(pores-.115*gain*cut_weight,.14,1.);
		grain_height = .00069*gain*cut_weight*(1.-.84*film);
	}
	vec3 stone = mix(COLOR.rgb,face*.84,.68);
	stone *= mix(.82,1.14,grade_key.y)*(.65+.86*lime+.36*recess);
	stone *= 1.-.52*joint-.16*flake;
	stone *= mix(.97,.64,film)*mix(1.,.72,channel);
	stone *= mix(.57,.86+.11*worn,horizontal);
	// Leave the direct lamp light alive. Fine deposits tint the contact
	// band, while the wider loss of diffuse sky belongs in the AO term.
	stone *= mix(vec3(1.),vec3(.48,.45,.42),trapped);
	stone *= mix(vec3(1.),vec3(.91,.72,.59),oxide);
	ALBEDO = stone;
	NORMAL = relief_normal(VERTEX,bump_dd(VERTEX,NORMAL,grain_height,1.),p,slope,(horizontal+.56*riser)*(.35+1.11*close)*(1.-.79*film));
	AO = (1.-joint*.44)*(1.-occlusion);
	AO_LIGHT_AFFECT = direct;
	ROUGHNESS = filtered_roughness(clamp(mix(pores*.88+.04,.24+.09*pores,film)+.13*joint-.1*worn-.102*sheen,.105,.98),NORMAL);
	CLEARCOAT = sheen*.61;
	CLEARCOAT_ROUGHNESS = .14+.18*joint;
}
