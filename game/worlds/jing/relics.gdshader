shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/lantern_light.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D glyphs : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 title_code = vec4(0.);
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mould : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D crust_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float cast_seed=0.;
varying vec4 stuff;
uniform bool photo = false;
uniform float court_night = 0.;
uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D crevice : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D loam : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_bed : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_arm : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 loc;
varying vec3 facing;
varying flat float wick_seed;
void vertex(){
	stuff = CUSTOM0;
	loc = VERTEX;
	facing = NORMAL;
	wick_seed = 0.;
	if (photo && CUSTOM0.w > .46 && CUSTOM0.w < .60)
		wick_seed = hash12(mod(round(MODEL_MATRIX[3].xz*4.),2048.))*TAU;
	if (CUSTOM0.w > .46 && CUSTOM0.w < .56) {
		float seed = photo ? wick_seed : MODEL_MATRIX[3].x*.28+MODEL_MATRIX[3].z*.46;
		VERTEX.x += 3.*sin(TIME*.21+seed);
		VERTEX.y += 4.7*sin(TIME*.17+seed);
	}
}
void fragment(){
	vec3 tint=pow(COLOR.rgb,vec3(2.2));
	float metallic = stuff.y;
	float rough = stuff.x;
	int court=int(round(stuff.w*32.));
	if(court==18 || court==19){
		vec2 st=local_chart(loc,facing)*3.77;
		float fine=1.-smoothstep(.002,.018,length(fwidth(loc)));
		float veins=texture(rock,st).g;
		float dust=texture(rock,st*3.6).r;
		float flake=vnoise3(loc*61.+veins*2.6);
		float red=vnoise3(vec3(loc.xz*8.5,TIME*.87+wick_seed));
		float crust=smoothstep(.37,.74,flake+veins*.83);
		float cracks=1.-smoothstep(.012,.116,abs(flake-.54));
		float heat=clamp(stuff.z*12.*(.52+.73*red)*(1.-.58*crust)+fine*.29*cracks*red,.0,1.);
		if(court==19)heat=.49+.46*red;
		heat*=1.-.69*smoothstep(.38,.55,length(loc.xz));
		vec3 ash=mix(vec3(.013,.008,.007),vec3(.092,.074,.06),crust*smoothstep(.03,.28,dust));
		ALBEDO=ash*(1.-heat);
		ROUGHNESS=.86+.12*crust;
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(rock_n,st).rg,.74*fine);
		EMISSION=vec3(2.87,.177,.009)*heat*heat+vec3(1.93,.91,.052)*pow(heat,6.);
	} else if(court==26 || court==27){
		// The weathering maps are sampled in the casting's own coordinates.
		// A broken patina grows in the cut lines and survives on the belly.
		vec3 pos=loc+vec3(cast_seed*.73,.39*cast_seed,-.23*cast_seed);
		vec3 w=pow(abs(facing),vec3(4.));
		w/=max(.001,w.x+w.y+w.z);
		vec3 st=pos*1.69;
		float pits=texture(crust_map,st.zy).g*w.x+
				texture(crust_map,st.xz).g*w.y+texture(crust_map,st.xy).g*w.z;
		vec2 chart=local_chart(pos,facing);
		float grain=texture(crust_map,chart*3.74).r;
		float grain2=texture(rock,chart*2.84).g;
		float damage=fbm3(pos*9.6,3);
		float run=vnoise3(pos*vec3(53.,3.7,53.));
		float ridge=0.,raise=0.;
		float fine=1.-smoothstep(.002,.016,length(fwidth(loc)));
		if(court==27){
			vec4 seal=texture(mould,UV2+vec2(pits-.33,grain-.53)*vec2(.0042,.006));
			ridge=seal.b*2.-1.;
			raise=seal.a;
			NORMAL=relief_normal(VERTEX,NORMAL,UV2,seal.rg,.87);
		}
		float cavity=clamp(.93-COLOR.g-.44*ridge+.08*(1.-raise),0.,1.);
		float edge=clamp(COLOR.r+.62*raise+.43*ridge-.16*damage,.0,1.);
		float rub=smoothstep(.15,.82,edge);
		float stain=.55*damage+.56*pits+.25*grain+.18*run+.125*cavity-.281*rub-.35*grain2;
		float scale=smoothstep(.483,.727,stain);
		float salt=smoothstep(.644,.933,stain);
		float ash=smoothstep(1.018,1.17,loc.y+.12*(grain-.49)+.082*(run-.42))
			*(1.-smoothstep(.526,.645,length(loc.xz)+.036*(run-.45)));
		float toe=1.-smoothstep(.105,.224,loc.y-.041*damage);
		vec3 metal=mix(vec3(.119,.078,.045),vec3(.331,.203,.106),rub);
		metal*=clamp(.13+.87*pits+.72*grain+.93*grain2,.37,1.26);
		vec3 oxide=mix(vec3(.029,.042,.032),vec3(.043,.113,.085),salt);
		oxide*=clamp(.21+.64*grain+.74*grain2+.24*run,.36,1.18);
		vec3 base=mix(metal,oxide,scale);
		float residue=smoothstep(.18,.465,grain2)*(.55+.45*cavity);
		base=mix(base,vec3(.122,.151,.098),residue*.76);
		base=mix(base,vec3(.014,.011,.008),ash*.91);
		ALBEDO=base*(1.-.48*cavity)*(1.-.43*toe);
		METALLIC=mix(.716+.18*rub,.131,scale)*(1.-.83*ash);
		vec2 pin=texture(cast_n,chart*1.06).rg;
		vec2 scratch=texture(cast_n,chart*vec2(2.27,5.17)).rg;
		NORMAL=relief_normal(VERTEX,NORMAL,chart,mix(pin,scratch,.27),(.36+.52*scale-.165*rub)*fine);
		ROUGHNESS=filtered_roughness(clamp(.427+.21*grain+.18*scale-.164*rub+.102*ash,.257,.92),NORMAL);
		AO=clamp(.98-.64*cavity-.37*toe,.19,1.);
		// Only the inward roll of the lip catches radiation from the bed.
		float heat=smoothstep(1.06,1.14,loc.y)*(1.-smoothstep(.517,.592,length(loc.xz)));
		EMISSION=vec3(.28,.059,.009)*heat*(.77+.23*sin(TIME*6.7+loc.z*11.));
	} else if(court==28){
		vec2 st=local_chart(loc,facing)*1.59;
		vec3 slate=texture(rock,st).rgb;
		float stain=0.;
		for(int j=0;j<3;j++){
			float a=float(j)*TAU/3.;
			float radius=length(loc.xz-.506*vec2(sin(a),cos(a)));
			stain+=1.-smoothstep(.103,.246,radius+.16*slate.g);
		}
		ALBEDO=mix(vec3(.049,.046,.041)+slate*.46,vec3(.021,.026,.018),stain)*(.38+.62*smoothstep(.0,.061,loc.y));
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(rock_n,st).rg,.8);
		ROUGHNESS=.84;
		AO=.53+.44*smoothstep(.0,.08,loc.y);
	} else if(court==24){
		// Each of the eight frosted screens projects the same concealed
		// wick. Trace the view to its axis instead of moving the source
		// with the camera or painting a bright spot on every facet.
		vec3 centre=vec3(sign(loc.x)*3.84,1.49,round(loc.z));
		vec3 offset=loc-centre;
		vec3 v=normalize(VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
		float run=clamp(dot(offset.xz,v.xz)/max(.01,dot(v.xz,v.xz)),0.,.34);
		vec3 d=offset-run*v;
		float flame=exp(-dot(d.xz,d.xz)*213.-d.y*d.y*91.);
		float hem=smoothstep(.0,.064,.212-abs(loc.y-1.518));
		float side=smoothstep(.0,.058,.118-abs(UV.x));
		float window=.21+.79*hem*side;
		float facing_eye=sqrt(clamp(dot(VIEW,NORMAL),.0,1.));
		float phase=dot(centre,vec3(2.61,.0,3.73));
		vec4 body=jing_paper(vec2(UV.x/.231+.5,UV.y/.428+.5),phase/TAU,6.,2.);
		float transmittance=(.38+.62*facing_eye)*window*exp2(-body.w*.86)*(1.-.28*body.x-.14*body.y);
		vec3 shaded=vec3(.933,.396,.103)*(.33+.85*exp(-37.*offset.y*offset.y));
		EMISSION=(shaded+flame*vec3(2.03,1.44,.62))*transmittance*jing_wick(phase)*(1.32-.4*court_night);
		ALBEDO=mix(vec3(.21,.093,.028),vec3(.54,.325,.117),window)*(.86+.34*body.w);
		SPECULAR=.31;
		ROUGHNESS=.51;
		METALLIC=.0;
		AO=.53+.47*window;
	} else if (court==22 || court==23 || court==25){
		vec2 cut=local_chart(loc,facing);
		float stone=float(court!=23);
		vec2 st=cut*mix(2.73,.66,stone);
		float grain=texture(rock,st).g;
		float shade=texture(rock,cut*vec2(3.83,.61)).r;
		float damp=1.-smoothstep(.063,.41,loc.y+.26*(shade-.16));
		float detail=1.-smoothstep(.028,.082,length(fwidth(st)));
		float oxide=smoothstep(.07,.33,grain+.3*shade);
		float aged=mix(.17,.61,oxide);
		vec3 paint=tint*clamp(.55+grain*2.67+.31*shade,.51,1.39);
		if (court==23) {
			paint=mix(paint,vec3(.037,.09,.063),aged*.39);
			metallic*=.99-.37*oxide;
			rough=.328+.23*aged;
			// Dark patinated inner faces spread the reflected screen
			// into a broad return. Keep the crown and outer trim polished.
			float lining=(1.-smoothstep(.256,.349,abs(loc.y-1.515)))
				*smoothstep(.12,.65,abs(facing.y));
			metallic*=1.-.84*lining;
			rough=mix(rough,.73+.12*oxide,lining);
			paint*=1.-.29*lining;
		} else {
			paint*=1.-.35*damp;
			if(court==25){
				vec3 silt=texture(rock,loc.xz*.178).rgb;
				float margin=smoothstep(1.76,3.34,abs(loc.x)+silt.r*1.8);
				float seam=1.-smoothstep(.006,.069,min(.59-abs(UV.x),.49-abs(UV.y)));
				paint*=clamp(.51+2.7*silt,vec3(.45),vec3(1.35))*(1.-.24*seam);
				paint=mix(paint,vec3(.035,.049,.018),margin*smoothstep(.109,.32,grain)*.78);
			}
			rough=.79-.18*damp+.09*grain;
		}
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(rock_n,st).rg,mix(.18,.68,stone)*detail);
		float shelter=1.-smoothstep(.06,.37,abs(loc.y-1.49));
		ALBEDO=paint;
		ROUGHNESS=filtered_roughness(rough,NORMAL);
		METALLIC=metallic;
		EMISSION=paint*vec3(.68,.32,.071)*shelter*(.42+.26*court_night);
		AO=.71+.29*smoothstep(.0,.144,loc.y);
	} else {
	if(stuff.w>.398 && stuff.w<.448) {
		// The chisel cuts and the fill share the stone's local coordinates,
		// porosity, shadow and fog. The bevels and plinth carry no letters.
		vec2 stone = local_chart(loc,facing)*vec2(.63,-.71)+vec2(.23,.18);
		vec2 faults = texture(rock_n,stone).xy;
		vec3 mineral = texture(rock,stone).rgb;
		float pore = texture(rock,stone*2.87).g;
		float grain = dot(mineral,vec3(.31,.49,.2));
		float exposed = smoothstep(.05,.24,grain+.5*pore);
		float lift = 0.;
		if(stuff.w>.42) {
			// The cap and keys gather dark oxides where water runs down.
			metallic *= .73+.27*exposed;
			tint *= .41+.45*exposed+.37*grain;
			tint = mix(tint,vec3(.051,.112,.084),.32*(1.-exposed));
			rough += .15*(1.-exposed);
		} else {
			float drip = texture(rock,stone*vec2(1.7,.29)).r;
			float rising = 1.-smoothstep(.29,.7,loc.y+.23*drip);
			tint = mix(vec3(.035,.037,.036),mineral*vec3(.79,.71,.73),.65)*(.81+.63*drip);
			tint *= 1.-.34*rising;
			rough = .69+.14*grain-.22*rising;
			if(facing.z>.99 && loc.z<.26 && title_code.w>0.) {
				vec2 p = vec2(loc.x,1.397-loc.y);
				float size = title_code.w>2.5 ? .577 : .637;
				vec2 run = p/size+vec2(.5,title_code.w*.5);
				int index = int(clamp(floor(run.y),0.,title_code.w-1.));
				float number = title_code[index];
				vec2 grid = vec2(8.,10.);
				vec2 slot = vec2(mod(number,grid.x),floor(number/grid.x));
				vec2 glyph = vec2(run.x,run.y-float(index));
				vec2 st = (slot+clamp(glyph,vec2(.028),vec2(.972)))/grid;
				vec2 dx = dFdx(run)/grid, dy = dFdy(run)/grid;
				float fine = 1.-smoothstep(.002,.019,length(fwidth(p)));
				float coverage = textureGrad(glyphs,st,dx,dy).r;
				float fade = 1.-smoothstep(.03,.074,length(fwidth(p)));
				float cut = coverage*fade;
				// A wider chamfer than the leaf bed lets a raking sun catch
				// one lip while the opposite wall remains in the recess.
				vec2 d = vec2(.0042/size)/grid;
				vec4 lap = vec4(textureGrad(glyphs,st+vec2(d.x,0.),dx,dy).r,
					textureGrad(glyphs,st-vec2(d.x,0.),dx,dy).r,
					textureGrad(glyphs,st+vec2(0.,d.y),dx,dy).r,
					textureGrad(glyphs,st-vec2(0.,d.y),dx,dy).r);
				float slope = dot(lap,vec4(.25));
				float bed = mix(cut,slope,.68*fine);
				float chip = (1.-smoothstep(.021,.086,pore+.26*grain))*fine;
				// The leaf is at the bottom of an 11 mm incision. At a
				// grazing angle the near stone lip hides part of the gold.
				// Clamp both tests to the current letter, never its neighbour.
				vec3 sight=normalize(VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
				vec2 ray=vec2(-sight.x,sight.y)*(.011*fine/(max(.31,sight.z)*size));
				vec2 mid=(slot+clamp(glyph+.5*ray,vec2(.028),vec2(.972)))/grid;
				vec2 floor_uv=(slot+clamp(glyph+ray,vec2(.028),vec2(.972)))/grid;
				float inside=min(textureGrad(glyphs,mid,dx,dy).r,textureGrad(glyphs,floor_uv,dx,dy).r);
				float exposed_wall=cut*(1.-smoothstep(.09,.82,inside))*fine;
				float tarnish=smoothstep(.22,.47,drip+.12*pore)*smoothstep(.13,.68,p.y);
				float leaf = max(0.,cut-exposed_wall)*(1.-.84*chip-.14*tarnish);
				vec3 ochre = vec3(.77,.472,.155)*(.72+.38*exposed+.66*pore);
				tint = mix(tint,vec3(.031,.018,.011)+mineral*.18,exposed_wall);
				tint = mix(tint,ochre,leaf);
				metallic = mix(metallic,.58,leaf);
				rough = mix(rough,.39+.13*(1.-exposed),leaf);
				lift = fine*(-.0086*bed+.00037*leaf*(pore-.12));
				float rim = abs(slope-coverage)*fine;
				float frame = min(.414-abs(p.x),.973-abs(p.y));
				AO = (1.-.52*rim)*(1.-.47*exposed_wall)*(.59+.41*smoothstep(.035,.17,frame));
				tint *= 1.-.28*rim;
			}
		}
		NORMAL = relief_normal(VERTEX,NORMAL,stone,faults,stuff.w>.42 ? .16 : .42);
		NORMAL = bump_dd(VERTEX,NORMAL,lift,.85);
		rough = filtered_roughness(rough,NORMAL);
	} else if (photo && stuff.w>.60 && stuff.w<.68) {
		bool petal = stuff.w>.64;
		float edge = abs(UV.x);
		float vein = 1.-smoothstep(.016,.091,edge);
		float fibres = sin(edge*56.-UV.y*13.)*sin(edge*23.-UV.y*4.);
		tint *= .89+.14*vein+.12*fibres+.11*edge;
		if (petal) tint = mix(tint,vec3(.055,.226,.29),.55*sin(UV.y*3.14159));
		BACKLIGHT = tint*(.31+.61*edge)*(petal?1.18:.69);
		AO = .62+.38*UV.y;
	} else if (stuff.w > .21 && stuff.w < .28) {
		tint *= .57+texture(rock,loc.xz*.225).rgb*1.85;
		if (photo) {
			// Measure in world metres so the satellite halls share the same
			// needle scale. Model rotation must not turn the worn path.
			vec2 at=(mat3(MODEL_MATRIX)*loc).xz;
			// Invariant under origin rebasing. Distinct orientations supply
			// independent samples without swimming when the world shifts.
			vec2 side=at+MODEL_MATRIX[0].xz*9.71;
			vec2 st=mat2(vec2(.6,.8),vec2(-.8,.6))*side*.42;
			vec3 litter=texture(moss_bed,st).rgb;
			vec3 bed=texture(moss_arm,st).rgb;
			vec3 soil=texture(loam,side*.38).rgb;
			float island=.63*texture(moss_bed,side*.037).g+.37*texture(rock,side*.222).r;
			float border=smoothstep(16.1,21.3,length(loc.xz)+2.*island);
			float trail=1.-smoothstep(2.,5.1,abs(at.x)+1.24*island);
			float wear=max(trail*smoothstep(8.,19.,at.y),1.-smoothstep(1.,3.1,abs(at.y)));
			float mass=smoothstep(.047,.218,.81*island+.36*soil.r)*(1.-.89*wear);
			float deposit=smoothstep(.16,.69,bed.b+.44*border+.18*island);
			vec3 bedrock=mix(soil*.78,litter*vec3(.69,.74,.55),mass);
			tint=mix(bedrock,soil*.61,.63*deposit);
			tint*=mix(.71,1.05,smoothstep(.09,.89,bed.r))*(1.-.25*border);
			vec2 grit=texture(moss_relief,st).xy*2.-1.;
			vec2 slope=mat2(vec2(.6,-.8),vec2(.8,.6))*grit*mass;
			NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y)*.91);
			AO=mix(.97,bed.r,mass);
		}
	} else if(stuff.w > .30 && stuff.w < .43){
		vec2 chart=vec2(loc.x+loc.z*.67,loc.y+loc.x*.12)*.17;
		tint *= .38 + texture(rock,chart).rgb*3.1;
		vec2 relief=texture(rock_n,chart).xy-.5;
		if (photo) {
			vec3 w = pow(abs(facing),vec3(4.));
			w /= max(.001,w.x+w.y+w.z);
			vec3 p = vec3(loc.x,-loc.y+.14*loc.x-.07*loc.z,loc.z)*vec3(.092,.121,.092);
			vec3 wall = texture(cliff,p.zy).rgb*w.x+texture(cliff,p.xy).rgb*w.z+texture(cliff,p.xz).rgb*w.y;
			vec3 lichen = texture(rock,chart*.42).rgb;
			float green = smoothstep(-.4,.64,facing.y)*(1.-smoothstep(1.,12.,-loc.y));
			float salt = smoothstep(.21,.73,fract(p.y*.68+lichen.r*.85));
			tint = mix(wall*vec3(.83,.89,.96)*(.69+salt*.24)+tint*.13,lichen*.6,green*.75);
			relief = texture(crevice,p.zy).xy*w.x+texture(crevice,p.xy).xy*w.z+texture(crevice,p.xz).xy*w.y-.5;
		}
		NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(relief.x,relief.y,relief.x*.6,0.)).xyz*.85);
	} else {
		tint *= .94+.06*sin((loc.y+sin(loc.x*19.)*.01)*240.);
	}
	ALBEDO = tint;
	METALLIC = metallic;
	ROUGHNESS = rough;
	EMISSION = tint * stuff.z * 12. * (.82+.18*sin(TIME*3.6+loc.y*4.));
	if(photo) EMISSION *= stuff.w>.46 ? .92 : .51;
	if (photo && stuff.w>.46 && stuff.w<.56 && stuff.z>.0) {
		vec2 st = vec2(atan(loc.z,loc.x+.00001)/TAU+.5,clamp(loc.y/.89,.0,1.));
		EMISSION = stuff.z>.28 ? vec3(5.4,1.91,.37)*jing_wick(wick_seed)
			: jing_shade(st,tint,abs(dot(VIEW,NORMAL)),1.,wick_seed/TAU,jing_paper(st,wick_seed/TAU,6.,8.));
	}
	}
}
