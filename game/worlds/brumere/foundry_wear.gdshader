// Exposed street fittings. The shelf goods stay on the indoor lamp material.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
uniform sampler2D foundry_stock : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D corrosion : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pitting : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D patina_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibres : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D linen : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D touch : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// x = model family, y = persistent lot seed. Neither follows a rebase.
instance uniform vec2 casting = vec2(0.);
varying vec3 local;
varying vec3 face;
varying flat vec3 stock;
varying flat int job;

void vertex() {
	if(casting.x<.5 && VERTEX.x>.21 && VERTEX.x<.974 && VERTEX.z>.318 && VERTEX.y>1.59 && VERTEX.y<2.077){
		// Only the hanging sign pivots. The fixed hook stays on the sash.
		vec2 hook = vec2(.595,2.08);
		float a = (casting.y-.51)*.155;
		mat2 swivel = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xy = hook+swivel*(VERTEX.xy-hook);
		NORMAL.xy = swivel*NORMAL.xy;
	}
	local = VERTEX;
	face = NORMAL;
	stock = CUSTOM0.xyz;
	job = int(CUSTOM0.w*32.+.5);
}

void fragment() {
	bool entry = casting.x<.5;
	bool post = casting.x>.5 && casting.x<1.5;
	bool seat = casting.x>1.5 && casting.x<2.5;
	float lot = casting.y;
	vec3 n = normalize(face);
	vec3 p = local;
	vec2 plane = local_chart(p,n);
	float pixel = max(length(fwidth(p)),.0001);
	float fine = 1.-smoothstep(.006,.039,pixel);
	float grain = 1.-smoothstep(.002,.012,pixel);
	vec3 c = pow(max(COLOR.rgb,vec3(0.)),vec3(2.2));
	float rough = stock.x;
	float metal = stock.y;
	float height = 0.;
	float ao = 1.;
	vec2 chart = plane;
	vec2 nm = vec2(.5);
	float strength = 0.;
	bool type = UV2.x>998.8 && UV2.x<999.2 && UV2.y>998.9;
	bool fabric = abs(UV2.y-996.)<.12;
	bool paper = metal<.035 && job==0 && !fabric && !type;
	vec2 gap = UV2-abs(UV);
	float edge = max(.0,min(gap.x,gap.y));
	float edge_wear = (1.-smoothstep(.001,.015+pixel,edge))*fine;
	// Paint burns away at repeated contact, not across the whole casting.
	float grip = 0.;
	if(entry){
		grip = 1.-smoothstep(.064,.204,length(vec2(abs(p.x)-.132,p.y-1.17)));
		grip += .74*(1.-smoothstep(.23,.394,p.y));
	}else if(post){
		float lip = abs(p.y-1.159)+max(0.,abs(p.x)-.144);
		float lock = length(p.xy-vec2(.0,.476));
		grip = (1.-smoothstep(.042,.147,min(lip,lock)))*step(.26,p.z);
	}else if(seat){
		grip = smoothstep(.56,.65,p.y)*smoothstep(.87,.947,abs(p.x));
	}
	float low = 1.-smoothstep(.09,.49,p.y);
	float fleck = vnoise3(p*vec3(33.,29.,35.)+lot*51.);
	float drip = vnoise2(vec2(p.x-p.z*.71,p.y)*vec2(26.,2.86)+lot*73.);
	float dirt = clamp(.34*low+.16*drip+.13*(1.-fleck),0.,.68);
	float score = texture(scratches,plane*1.17+lot*5.06).r;
	float line = smoothstep(.16,.58,score)*(.12+.41*edge_wear+.31*grip+.18*low)*fine;
	if(type){
		// Paper ink takes up the tooth of the card. Raised numerals and
		// cast legends share the same running dirt and scratches as the hood.
		if(metal<.035){
			float tooth = texture(linen,plane*vec2(1.42,2.13)+lot).r;
			c *= (.81+.55*tooth)*(1.-.21*drip);
			rough = .68+.16*tooth;
		}else{
			chart = plane*1.17+lot*5.06;
			nm = texture(pitting,chart).rg;
			strength = .22*fine;
			c = mix(c,vec3(.206,.109,.036),smoothstep(.19,.54,score)*.67);
			c *= (.76+.36*fleck)*(1.-.27*drip);
			rough += .16*drip-.17*line;
		}
	}else if(fabric || paper){
		vec2 uv = (fabric ? UV : plane)*vec2(1.42,2.13)+lot;
		float tooth = texture(linen,uv).r;
		c *= .83+clamp(tooth,.035,.81)*.44;
		c *= 1.-.21*drip-.14*edge_wear;
		if(fabric){
			c *= mix(vec3(.51,.72,.69),vec3(1.19,1.,.91),lot);
			// The two leaves share a bolt. Cut it from the stitched UVs so
			// each flower follows its fold rather than the surrounding trim.
			float page = 3.+floor(fract(lot)*3.);
			float warp_scale = page==5. ? 1.67 : 3.26;
			vec2 warp = vec2(UV.x,-UV.y)*warp_scale+vec2(lot,.52);
			vec3 dyed = patina_repeat(foundry_stock,page,warp,pixel*warp_scale);
			float fold = clamp(c.r*2.16,.22,1.);
			float curtain = smoothstep(.071,.084,UV.y);
			c = mix(c,dyed*fold,.79*curtain);
			// Woven trailing vine between narrow bars on the scalloped hem.
			// V measures the height above the seam, not the world floor.
			float u = UV.x*75.3982;
			float v = UV.y-.039;
			float vine = abs(v-.014*sin(u));
			float bar = abs(abs(v)-.027);
			float ink = 1.-smoothstep(.0015,.003+pixel,min(vine,bar));
			float bud = length(vec2(.013*sin(u-.72),v-.012*cos(u-.72)));
			float bead = 1.-smoothstep(.005,.007+pixel,bud);
			c *= 1.-fine*max(.71*ink,.62*bead);
			c *= 1.+.24*(1.-smoothstep(.064,.071,abs(v)));
			height += (.00053*ink+.00077*bead)*grain;
		}
		rough = .72+.19*tooth;
		height += .00025*tooth*grain;
	}else if(job==32){
		chart = (UV2.x>UV2.y ? UV.yx : UV)*vec2(1.45,.67)+vec2(lot,.19*p.y+.33*p.z);
		if(seat && UV2.x>1. && UV2.x<1.16){
			// Each slat is a different cut. Keep the grain continuous over
			// its rolled edges while separating neighbours in the atlas.
			float board = p.y>.498 ? floor((p.y-.464)/.122)+4. : floor((p.z+.248)/.124);
			chart += vec2(.293,.427)*board;
		}
		vec3 wood = texture(timber,chart).rgb;
		nm = texture(fibres,chart).rg;
		float knots = clamp((wood.r-.051)*10.2,-.41,.66);
		float polish = seat ? (1.-smoothstep(.55,.92,abs(p.x)))*max(.0,n.y) : grip;
		float damage = clamp(edge_wear*.86+grip*.36+.32*polish,0.,1.);
		float raw = clamp(smoothstep(.46,.74,fleck+.24*knots)*damage+line,0.,1.);
		c *= (1.+knots)*(1.-dirt*.84);
		c = mix(c,vec3(.274,.178,.094)*(.73+wood.r),raw*.73);
		rough = clamp(.58-.21*polish+.16*knots+.27*raw,.29,.88);
		strength = fine*(.91+raw*.7);
		height = fine*(.00093*knots-.00134*raw);
	}else{
		// Face-space drips continue across the bevel. Break up dense oxide
		// into separate scabs with a polished margin on exposed brass.
		chart = plane*1.96+vec2(p.z*.13,lot*4.17);
		vec3 scale = texture(corrosion,chart).rgb;
		nm = texture(pitting,chart).rg;
		float bloom = texture(patina_r,chart).r;
		float chip = 1.-texture(flaking,chart*.63+lot).r;
		float oil = texture(touch,plane*2.7+lot).r*grip*fine;
		float copper = step(.12,COLOR.r-COLOR.b)*step(.49,metal);
		float rub = clamp(.69*grip+.56*edge_wear,0.,1.)*fine;
		// The pillar box carries red enamel above its black plinth.
		// Wrap its round shell in one turn, separate from the lock and flap.
		bool red = post && COLOR.r>2.4*COLOR.g && metal<.49;
		vec2 work = plane*2.11;
		if(red && UV2.x>999.9 && abs(UV2.y-.517)<.001){
			// Forge.rod UV.x measures arc length. Two complete mirrored
			// repeats close the seam on the 580 mm diameter casting.
			work = UV*vec2(4./(.58*PI),-2.19);
		}
		float page = red ? 7. : (copper>.5 ? 8. : 6.);
		vec3 finish = patina_repeat(foundry_stock,page,work+vec2(lot,.32),pixel*2.19);
		float loss = red ? smoothstep(.14,.56,finish.g/max(.02,finish.r)) :
			(copper>.5 ? smoothstep(.02,.125,finish.g-finish.r) : smoothstep(.08,.22,finish.r));
		float bond = (1.-.82*rub)*(red ? .68 : (copper>.5 ? .41 : .53));
		c = mix(c,finish,bond);
		float mask = .26*scale.r+.38*chip+.23*fleck+.095*drip+.087*low;
		float split = clamp(smoothstep(.51,.625,mask+.113*rub)*fine+line,0.,1.);
		float pits = smoothstep(.68,.83,mask+.17*rub)*grain;
		vec3 exposed = mix(vec3(.13,.121,.096),vec3(.487,.273,.095),copper);
		vec3 oxide = mix(vec3(.111,.046,.021),vec3(.048,.102,.089),copper);
		c *= (1.-.86*dirt)*(.71+.55*fleck+.39*scale.g);
		c = mix(c,exposed*(.65+.38*fleck),split*.75);
		c = mix(c,oxide,pits*.86);
		metal = mix(smoothstep(.33,.73,metal)*.82,.69,split)*(1.-pits*.76)*(1.-copper*loss*.62);
		rough = clamp(rough+.29*(bloom-.42)+dirt*.35-.22*rub+pits*.34+.39*oil+.29*loss*bond,.16,.93);
		strength = fine*(.37+split*.47+pits*.58);
		height = fine*(.00082*scale.g-.00074*split-.00067*pits-.00081*loss*bond);
	}
	ao *= 1.-.41*low;
	if(post)ao *= .66+.34*smoothstep(.0,.129,abs(p.y-1.355));
	if(entry)ao *= .64+.36*smoothstep(.0,.14,abs(p.y-1.026));
	NORMAL = relief_normal(VERTEX,bump_dd(VERTEX,NORMAL,height,1.),chart,nm,strength);
	ALBEDO = c;
	METALLIC = metal;
	ROUGHNESS = filtered_roughness(rough,NORMAL);
	AO = ao;
	AO_LIGHT_AFFECT = .49;
	SPECULAR = .416;
	// Street-facing reflection from the shop's warm overhead light.
	if(entry){
		vec3 l = vec3(.27,2.21,.85)-p;
		float fall = 1./(.47+dot(l,l));
		vec3 eye = normalize(VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
		float scatter = max(.0,dot(n,normalize(l)));
		float spec = pow(max(.0,dot(reflect(-normalize(l),n),eye)),mix(73.,7.,rough));
		EMISSION = vec3(1.,.71,.43)*fall*ao*(c*(.056+.32*scatter)*(1.-metal*.42)+.046*spec*metal);
	}
}
