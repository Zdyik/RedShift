// Shared metric fillet on kerbs, wall plinths and the small stone shoes
// under pilasters. Heights remain relative to the pavement of this block.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "workshop_sheet.gdshaderinc"
uniform sampler2D freestone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;

uniform sampler2D ashlar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D worn_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool minster = false;
varying vec3 local;
varying vec3 local_n;
varying vec3 view_n;
varying flat vec3 span;
varying flat float shift;
varying flat float dressing;
varying flat float datum;

void vertex(){
	span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	shift = INSTANCE_CUSTOM.z;
	// Instance colour can be clamped. Keep tall pier heights in the
	// metric instance stream, including the street datum after rebasing.
	datum = minster ? INSTANCE_CUSTOM.w : COLOR.a;
	dressing = 0.;
	if (INSTANCE_CUSTOM.y>2.5) {
		// The oriel has actual bevels, sockets and cut beds. Preserve its
		// metric profile and vary only the exposed depth per opening.
		dressing = min(1.34,UV2.x);
		VERTEX.z *= .925+.15*shift;
		if (abs(UV2.y)>.01) {
			float knock = smoothstep(.68,1.,hash13(vec3(VERTEX.x,sign(UV2.y),shift)*31.));
			VERTEX.z -= knock*abs(UV2.y)*.023;
			VERTEX.y -= knock*UV2.y*.014;
		}
		local = VERTEX*span;
	} else {
		vec3 corner = sign(VERTEX);
		float radius = mix(.006,.014,hash13(corner+shift*34.));
		local = corner*(span*.5-(1.-abs(NORMAL))*radius);
		VERTEX = local/span;
	}
	local_n = NORMAL;
	view_n = mat3(MODELVIEW_MATRIX)*(NORMAL/span);
}

void fragment(){
	vec3 n = normalize(local_n);
	vec2 p = local_chart(local,n);
	bool kerb = datum<.1;
	float height = max(0.,local.y+datum-(kerb ? 0. : .12));
	float detail = 1.-smoothstep(13.,47.,-VERTEX.z);
	vec2 uv = p*vec2(.59,.72)+shift*3.72;
	vec3 grain = texture(ashlar,uv).rgb;
	float pores = texture(ashlar_r,uv).r;
	float chalk = texture(grime,p*.83+shift).g;
	float speck = texture(silt,p*1.31+shift).r;
	vec2 slope = texture(ashlar_n,uv).rg;
	// Each kerbstone has a fine butt joint that wraps over the rounded lip.
	// Tall jambs use horizontal beds, including their short returns.
	bool jamb = !kerb && span.y>1.3 && max(span.x,span.z)<.85;
	float axis = jamb ? local.y : (kerb ? (span.x>span.z ? local.x : local.z) : p.x);
	float course = (axis+shift*.59)/(jamb ? .618 : (kerb ? 1.061 : 1.39));
	float lengthwise = jamb ? span.y : max(span.x,span.z);
	bool curb_block = kerb && !minster && lengthwise>8.;
	// Move each quarry cut a little, using the same offset on both
	// sides of the lip. Keep the joint coordinate monotonic.
	if(curb_block) course+=.266*(vnoise2(vec2(course*.77,shift*12.))-.5);
	float edge = abs(fract(course+.5)-.5);
	float px = max(.001,fwidth(course)*.45);
	float joint = (1.-smoothstep(.001,.005+px,edge))*detail*step(1.,lengthwise);
	if (dressing>0. || (minster && span.y>1.7 && !jamb)) joint=0.;
	if(kerb){
		// The top tread is worn and oiled. The rougher vertical face
		// retains its chisel marks. Do not run brick courses over the lip.
		float tread = smoothstep(.35,.88,abs(n.y));
		vec2 lot = hash22(vec2(floor(course),shift));
		if(curb_block){
			float visible=1.-smoothstep(.12,.47,px);
			lot=mix(vec2(.5),lot,visible);
			float cut=.009+.012*speck+.012*chalk;
			joint=(1.-smoothstep(.0,cut+px,edge))*cut/(cut+px)*visible;
		}
		// Derivatives remain continuous where the next block starts.
		vec2 chart = p*.94;
		vec2 dx = dFdx(chart);
		vec2 dy = dFdy(chart);
		chart += lot;
		vec3 flecks = textureGrad(grime,chart,dx,dy).rgb;
		vec2 flint = textureGrad(worn_n,chart,dx,dy).rg;
		grain = mix(grain,vec3(.17,.161,.144)+flecks*.97,.55+.45*tread);
		grain *= .77+.42*lot.x;
		slope = mix(slope,flint,.48+.52*tread);
		pores = mix(pores,.46+lot.y*.23,.82*tread);
	}
	float lit = smoothstep(.01,.12,1.-max(abs(n.y),max(abs(n.x),abs(n.z))));
	float dry = clamp(.59+.71*pores+.22*chalk,0.,1.);
	vec3 stone = COLOR.rgb*clamp(.45+grain*1.12+.37*chalk,vec3(.47),vec3(1.31));
	// Split rock beneath a sawn top. Sandstone beds are strongest on
	// the exposed risers and the pilaster shoes, smoother on the tread.
	vec3 bed=workshop_sheet(freestone,p*vec2(.63,-.79),vec2(shift*59.,shift*17.));
	float relief=detail*(kerb ? .60-.35*abs(n.y) : (minster ? .56 : .89));
	stone*=mix(vec3(1.),bed,relief);
	dry=clamp(dry+.129*(bed.g-1.)*relief,.39,.96);
	// Two nearby planes identify an actual arris, even where the projection
	// changes axis. Sand breaks out first at the head of a mortar joint.
	vec3 inset=max(span*.5-abs(local),vec3(0.));
	float to_edge=min(max(inset.x,inset.y),max(min(inset.x,inset.y),inset.z));
	float exposed=(1.-smoothstep(.004,.023+.046*chalk,to_edge))*detail;
	float shelter=0.;
	if (dressing>0.) {
		// Runoff and recesses follow the actual moulding, not the unit
		// bounding box. Broad chisel cuts pick up a narrow worn highlight.
		shelter=1.-smoothstep(.02,.23,local.z);
		exposed=detail*lit;
		stone*=dressing*(1.-.29*shelter-.19*max(0.,-n.y));
	}
	float chip=exposed*smoothstep(.20,.47,1.27*chalk+speck*.35+.16*joint);
	float cut=chip*(.47+.53*pores);
	stone *= 1.-.41*joint+.087*lit+.26*cut-.12*exposed*speck;
	dry=clamp(dry+.09*cut,.39,.97);
	// Wicking changes the diffuse colour over a wider band than the
	// surface liquid. Deposits collect at the irregular drying front.
	float tide = (kerb ? .066 : .134)*(.51+.63*chalk+.46*speck+.73*vnoise2(p*2.54));
	float saturated = 1.-smoothstep(.002,tide,height);
	float rim = 1.-smoothstep(.0,.021,abs(height-.78*tide));
	float wet = saturated*smoothstep(.21,.72,.39*speck+.51*chalk+.33*saturated);
	stone *= mix(vec3(1.),vec3(.51,.55,.57),saturated);
	stone += vec3(.023,.02,.014)*rim*speck*detail;
	float recess = 1.-smoothstep(.0,kerb ? .044 : .071,height);
	float weathering=0.;
	if(!kerb && !minster && dressing==0. && lengthwise>1.){
		// Stone shoes and pilasters abut the projecting plinth. Hand
		// dressing leaves a shallow bevel that breaks off at the joint.
		vec2 lot=hash22(vec2(floor(course),shift));
		float ragged=.038*chalk+.016*speck;
		float fracture=(1.-smoothstep(.006,.009+ragged+px,edge))*detail;
		float cut_edge=fracture*smoothstep(.136,.43,chalk+.36*speck);
		float base=1.-smoothstep(.087,.41+.23*speck,height);
		float stain=base*smoothstep(.12,.74,.49*speck+.81*chalk+.21*joint);
		float lime=smoothstep(.25,.56,.85*chalk+.43*speck)*base;
		float wetness=pore_wetness(.54*speck+.31*chalk+.15*base);
		stone*=mix(vec3(1.),vec3(.744+.598*lot.y),detail);
		stone*=mix(vec3(1.),vec3(.34,.48,.37),stain);
		stone*=1.-.24*cut_edge-.23*wetness*detail;
		stone+=vec3(.075,.077,.044)*lime*detail*(1.-joint);
		weathering=detail*(.0031*(lot.x-.5)-.006*cut_edge+.003*chalk);
		wet=max(wet,detail*wetness*(.22+.52*lot.x)*(1.-fracture));
		joint=max(joint,.83*fracture);
		if(abs(span.y-.46)<.002 && abs(datum-.27)<.005){
			// Damp rubblestone exposed between the chamfered weathering
			// and the small edging stones. Follow the actual two joints.
			float toe=1.-smoothstep(.034,.061+.046*speck,height);
			float hood=smoothstep(.225,.312+.041*speck,height);
			float splash=1.-smoothstep(.041,.156+.109*lot.x+.086*chalk,height);
			float crystal=smoothstep(.24,.49,chalk+.27*speck+.051*bed.g);
			float line=1.-smoothstep(.006,.021,abs(height-.063-.106*speck));
			stone*=1.24-.36*hood-.286*toe;
			stone+=vec3(.119,.112,.082)*crystal*(.26+.47*splash+.41*line)*detail*(1.-joint);
			weathering+=detail*(.0027*bed.g+.003*crystal-.0031*line);
			shelter=max(shelter,.72*toe+.53*hood);
			wet=max(wet,wetness*splash*.75);
		}
	}
	if(curb_block){
		float tread=smoothstep(.65,.96,n.y);
		float stain=smoothstep(.017,.41,.71*speck+.59*chalk+.38*joint);
		float film=pore_wetness(stain)*tread;
		float wash=film*(.33+.67*stain);
		// Follow the exposed nose around the change of chart. Use the
		// same knock on the road face, the rounded fillet, and the tread.
		float to_lip=max(inset.y,min(inset.x,inset.z));
		float strike=vnoise2(vec2(axis*14.26,shift*31.7));
		float reach=.019+.024*strike+.023*chalk;
		float lip=(1.-smoothstep(.004,reach,to_lip))*detail*step(.0,local.y);
		float bruised=(1.-smoothstep(.003,.064+px,edge))*lip;
		float damage=smoothstep(.34,.82,.82*strike+.27*speck+.39*chalk+.52*bruised);
		float foot=1.-smoothstep(.013,.047+.097*speck,height);
		float roll=lip*(1.-damage);
		weathering=-lip*(.008+.012*damage)-.017*bruised-.004*joint;
		stone*=mix(vec3(.93,.981,1.),vec3(.48,.51,.49),.42*stain+.48*wash);
		stone*=1.-.39*joint-.33*bruised-.17*damage*lip;
		stone*=mix(vec3(1.),vec3(.47,.585,.414),foot*stain);
		stone+=vec3(.064,.063,.055)*(chip*detail+.84*damage*lip);
		dry=mix(dry,.147+.143*pores,max(wash,roll*pore_wetness(stain)));
		wet=max(wet,.41*wash);
	}
	if (minster) {
		// The broad cathedral faces share the same datum for ashlar courses.
		// Let water streak across several blocks, independent of their joints.
		vec2 wall = vec2(p.x,height);
		float run = texture(silt,wall*vec2(.34,.049)+shift).r;
		float soot = texture(grime,wall*vec2(.44,.12)+shift).g;
		float wash = smoothstep(.08,.69,.74*run+.76*soot+.26*speck);
		float splash = 1.-smoothstep(.1,1.34+.93*wash,height);
		float face = 1.-abs(n.y);
		float fall = texture(silt,wall*vec2(1.085,.113)+vec2(.217,shift)).g;
		float trail = smoothstep(.14,.66,fall+.29*wash+.22*pores);
		// Overhung beds trap soot. Below the four drip courses on a
		// buttress, water from the sloping stones washes narrow tracks
		// through this crust. Measure the pendants in local metres.
		float down = max(.0,span.y*.5-local.y);
		if(span.y>9. && max(span.x,span.z)<2.1 && min(span.x,span.z)>.76){
			vec4 gap = span.y*vec4(.058,.435,.838,.987)-vec4(local.y+span.y*.5+.179);
			vec4 dist = mix(vec4(90.),gap,step(vec4(-.02),gap));
			down = min(down,min(min(dist.x,dist.y),min(dist.z,dist.w)));
		}
		float eaves = (1.-smoothstep(.035,.32+.81*trail,down))*step(.82,span.y);
		float cove = min(1.,max(-n.y,.0)+face*eaves);
		shelter = clamp(.76*cove+.16*face*trail,.0,1.);
		float crust = smoothstep(.22,.87,.48*trail+.53*cove+.58*wash);
		float bloom = smoothstep(.42,.73,fall+.31*soot)*(1.-crust);
		// The broad granite scan has its own bed joints. Keep its grit
		// without layering a second wall grid over the larger ashlar.
		// Never print two different sets of bed joints on the same
		// buttress. Use the quarry grain, with the coursing below.
		vec3 split=COLOR.rgb*bed*(.535+1.01*chalk+.096*speck);
		stone=mix(stone,split,(span.y>1.7 && !jamb ? .94 : .49)*face);
		stone *= mix(vec3(.978,.98,1.),vec3(.493,.528,.539),wash*face);
		stone *= 1.-.38*crust-.26*cove;
		stone += vec3(.046,.041,.031)*bloom*face;
		stone *= mix(vec3(1.),vec3(.51,.59,.48),splash*(.58+.42*run));
		dry = clamp(dry-.106*wash-.095*splash,.37,.97);
		// Patches of rain remain on the shallow, slightly cupped treads.
		// The vertical risers keep their diffuse chipped edges.
		float rain=clamp(.29+.78*planet_weather.y+.24*planet_weather.x,.0,1.);
		float horizontal=smoothstep(.77,.98,n.y);
		float water=horizontal*smoothstep(.23,.68,.33*speck+.52*run+.48*rain);
		if(span.y<.24 && span.x>10. && span.z<.51 && height<2.1){
			// Years of boots polish the stair noses more than the risers.
			float nose=1.-smoothstep(.008,.115+.08*soot,local.z+.5*span.z);
			float wear=horizontal*smoothstep(.15,.63,.49*speck+.54*chalk+.58*nose);
			float shade=1.-smoothstep(.016,.126,down);
			float toe=1.-smoothstep(.006,.052+.051*speck,height);
			float chisel=detail*smoothstep(.24,.51,.59*speck+.78*chalk+.32*joint+.076*bed.g);
			float broken=chisel*(1.-smoothstep(.003,.022+.031*chisel,to_edge));
			weathering+=.0022*chisel-.007*broken-.004*joint;
			stone+=vec3(.106,.098,.087)*(.64*broken+.24*chisel*face);
			stone*=mix(vec3(1.),vec3(.53,.62,.47),toe*(.47+.53*chisel));
			shelter=max(shelter,max(.57*toe,.53*face*shade));
			stone*=1.-.29*face*shade-.19*rain;
			water=max(water,horizontal*rain*(.52+.48*wear));
			stone+=vec3(.096,.091,.084)*wear*speck;
		}
		stone*=1.-.44*water;
		dry=mix(dry,.121+.116*pores,water);
		wet=max(wet,.35*water);
		if (span.y>1.7 && !jamb) {
			vec2 grid = wall/vec2(.923,.386);
			vec2 fw = max(vec2(.001),fwidth(grid));
			// A layer was dressed to one height, with occasional
			// replacement blocks of another length and quarry.
			// Displace the course *before* assigning its row, so the
			// vertical returns run right into the irregular bed below.
			grid.y+=((speck-.26)*.026+(bed.g-1.)*.013)*detail;
			vec2 row = hash22(vec2(floor(grid.y),shift));
			grid.x = grid.x*(.817+.343*row.y)+.47*mod(floor(grid.y),2.)+.23*row.x;
			grid.x+=((chalk-.15)*.046+.014*(speck-.26))*detail;
			vec2 batch = hash22(floor(grid)+shift);
			vec2 dist = abs(fract(grid+.5)-.5);
			vec2 mortar = 1.-smoothstep(vec2(.001),vec2(.011,.021)+fw*.54,dist);
			float line = max(mortar.x,mortar.y)*(1.-smoothstep(.09,.31,fw.y))*(1.-abs(n.y));
			float resolve = 1.-smoothstep(.1,.56,max(fw.x,fw.y));
			float bleach = smoothstep(.79,.97,batch.x)*resolve;
			stone *= mix(vec3(1.),vec3(.61+.665*batch.y),resolve*face);
			stone *= mix(vec3(1.),vec3(1.23,1.246,1.248),bleach*face)*(1.-line*.64);
			float metres=min(dist.x*.923,dist.y*.386);
			float worn=(1.-smoothstep(.005,.012+.022*speck+.037*chalk,metres))*detail*face;
			float notch=smoothstep(.13,.62,.69*speck+.81*chalk)*worn;
			float weep=smoothstep(.13,.72,.41*trail+.31*crust+.42*run)*face;
			float salt=smoothstep(.34,.72,.55*speck+.72*chalk+.24*worn)*detail;
			float moss=smoothstep(.41,.79,.24*splash+.31*crust+.33*worn+chalk+.26*speck);
			stone*=mix(vec3(1.),vec3(.39,.531,.327),moss*detail*face);
			stone*=1.-.37*weep-.19*notch;
			stone+=mix(vec3(.137,.139,.136),vec3(.112,.124,.056),moss)*salt*face*(1.-line);
			weathering=detail*face*(.007*(batch.y-.5)-.006*worn-.008*notch-.002*line);
			wet=max(wet,pore_wetness(weep)*weep*(.47+.37*batch.x)*(1.-line)*detail);
			slope=mix(slope,texture(worn_n,uv*1.48).rg,.921*face);
			joint = max(joint,line);
		}
	}
	vec3 vn = normalize(view_n);
	NORMAL = relief_normal(VERTEX,vn,uv,slope,detail*.68*(1.-.68*wet));
	NORMAL = bump_dd(VERTEX,NORMAL,bed.g*.0022*relief*(1.-.73*wet)-.004*cut-.003*joint+weathering,1.);
	ALBEDO = stone;
	ROUGHNESS = filtered_roughness(mix(dry,.26,wet),NORMAL);
	AO = (1.-.33*joint)*(1.-.29*recess)*(1.-.32*shelter);
	AO_LIGHT_AFFECT = .16;
}
