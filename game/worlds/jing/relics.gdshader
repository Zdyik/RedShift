shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/lantern_light.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D glyphs : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 title_code = vec4(0.);
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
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
	} else if (photo && CUSTOM0.w > .56 && CUSTOM0.w < .58) {
		float phase = wick_seed+UV2.x*2.31;
		float lift = UV.y*UV.y;
		VERTEX.xz += lift*vec2(.035*sin(TIME*5.9+phase-UV.y*3.),.028*cos(TIME*7.31-phase));
		VERTEX.y += lift*(.029*sin(TIME*8.3+phase)+.017*cos(TIME*14.26-phase));
	}
}
void fragment(){
	vec3 tint=pow(COLOR.rgb,vec3(2.2));
	float metallic = stuff.y;
	float rough = stuff.x;
	int court=int(round(stuff.w*32.));
	if(court==24){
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
		vec3 shaded=vec3(.073,.515,.412)*(.26+.81*exp(-37.*offset.y*offset.y));
		EMISSION=(shaded+flame*vec3(1.76,1.68,.97))*transmittance*jing_wick(phase)*(1.38-.49*court_night);
		ALBEDO=mix(vec3(.041,.148,.112),vec3(.143,.294,.208),window)*(.86+.34*body.w);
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
			paint=mix(paint,vec3(.032,.113,.09),aged*.57);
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
			rough=.79-.18*damp+.09*grain;
		}
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(rock_n,st).rg,mix(.18,.68,stone)*detail);
		float shelter=1.-smoothstep(.06,.37,abs(loc.y-1.49));
		ALBEDO=paint;
		ROUGHNESS=filtered_roughness(rough,NORMAL);
		METALLIC=metallic;
		EMISSION=paint*vec3(.08,.56,.44)*shelter*(.66+.43*court_night);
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
	if (photo && stuff.w>.56 && stuff.w<.58) {
		float core = abs(dot(VIEW,NORMAL));
		float tip = smoothstep(.02,1.,UV.y+.17*(1.-core));
		EMISSION = mix(vec3(5.7,2.28,.39),vec3(1.56,.135,.005),tip)
			*(.52+.54*core)*jing_wick(wick_seed+UV2.x);
		ALBEDO = tint*.09;
	} else if (photo && stuff.w>=.58 && stuff.w<.60) {
		float heat = vnoise2(loc.xz*15.)+.35*vnoise2(loc.xz*34.);
		float detail = 1.-smoothstep(.022,.086,length(fwidth(loc.xz)));
		float hot = mix(.45,smoothstep(.39,.99,heat),detail);
		EMISSION = mix(vec3(.29,.021,.006),vec3(3.61,.76,.09),hot)*jing_wick(wick_seed);
		ALBEDO = vec3(.064,.028,.016);
		METALLIC = 0.;
	} else if (photo && stuff.w>.46 && stuff.w<.56 && stuff.z>.0) {
		vec2 st = vec2(atan(loc.z,loc.x+.00001)/TAU+.5,clamp(loc.y/.89,.0,1.));
		EMISSION = stuff.z>.28 ? vec3(5.4,1.91,.37)*jing_wick(wick_seed)
			: jing_shade(st,tint,abs(dot(VIEW,NORMAL)),1.,wick_seed/TAU,jing_paper(st,wick_seed/TAU,6.,8.));
	}
	}
}
