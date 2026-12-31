// Mode 0 combines bent branches, scan-masked leaves, pinnae and solid buds.
// Modes 1 and 2 cover turf, with a planted-root field on the park deck.
// COLOR is the leaf's own tone; UV2 is a seed and how freely it moves.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_draft.gdshaderinc"
uniform int mode = 0;
uniform sampler2D branch_atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D blade_d : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D blade_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D blade_a : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D needle_d : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D needle_a : filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 crown_n;
varying float cavity;
varying flat float species;
// Mode 2 is reserved for the curved park. Other decks don't bind a root map.
uniform sampler2D roots : hint_default_black, repeat_disable, filter_linear;
uniform vec3 tint : source_color = vec3(1.);
uniform float wind = 1.;
uniform bool understory = false;
uniform float herb_range = 0.;
uniform float petals = 0.;               // share of the cards that are blossom
uniform vec3 petal : source_color = vec3(.95,.62,.70);
uniform vec3 fill : source_color = vec3(0.);   // light that is everywhere, where no sun reaches
varying vec3 tone;
varying float seed;
varying float up_;
void vertex(){
	species=floor(UV2.x*.5);
	crown_n=MODELVIEW_NORMAL_MATRIX*NORMAL;
	cavity=.54+.36*smoothstep(.32,2.51,length(VERTEX.xz))+.10*clamp(UV2.y,.0,1.);
	// A clustered MultiMesh can survive culling well beyond its last blade.
	// Once the entire tuft has folded into the ground, skip wind and soil
	// sampling and submit degenerate triangles, including in the depth pass.
	float reach=COLOR.a>.30?84.:(COLOR.a<.12?9.8:mix(18.,26.,smoothstep(.17,.24,COLOR.a)));
	vec3 eye=MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	if(mode==2 && distance(MODEL_MATRIX[3].xyz,eye)>reach+1.96){
		VERTEX=vec3(0.);
		seed=0.;
		up_=0.;
		tone=vec3(0.);
	}else{
		vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 foot=w-MODEL_MATRIX[1].xyz*max(.0,VERTEX.y);
		float phase=mode==0?fract(UV2.x):UV2.x;
		float flex=max(.0,UV2.y);
		float range_factor=1.;
		if(herb_range>0.) {
			range_factor=1.-smoothstep(.68*herb_range,herb_range,distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,MODEL_MATRIX[3].xyz));
			VERTEX=VERTEX*range_factor-vec3(0.,.034*(1.-range_factor),0.);
		}
		// Sample the root map below in rest coordinates. Otherwise each
		// gust also moves the roots and makes the whole sward change height.
		vec2 rest=VERTEX.xz;
		if(mode!=0){
			float d=distance(w,eye);
			// Collapse only the tips into the turf before the cell retires.
			range_factor*=1.-smoothstep(.58*reach,reach,d);
			VERTEX.y-=max(VERTEX.y+.018,0.)*(1.-range_factor);
		}
		tone=pow(COLOR.rgb,vec3(2.2))*tint;
		float age=mode==0?fract(sin(dot(MODEL_MATRIX[3].xz,vec2(.233,8.347)))*3451.):.53+.32*sin(w.x*1.39+w.z*.75)+.15*sin(w.z*4.+w.x*3.);
		tone*=mix(vec3(.59,.69,.91),vec3(1.26,1.05,.86),age);
		if(mode==2){
			vec2 axis=INSTANCE_CUSTOM.zw;
			vec2 patch_pos=INSTANCE_CUSTOM.xy+mat2(vec2(axis.y,axis.x),vec2(-axis.x,axis.y))*rest;
			float root=textureLod(roots,(patch_pos-vec2(-512.,366.))/vec2(1024.,128.),0.).r;
			float tuft=vnoise2(patch_pos*.68);
			float vigour=smoothstep(.21,.82,tuft+.16*sin(dot(patch_pos,vec2(.64,-.41))));
			float old=smoothstep(.49,.85,UV2.x*.52+tuft*.48);
			// Taller pale seed heads grow in small colonies. The shaded crowns
			// thin out continuously down to the soil at each tree.
			VERTEX.y+=max(VERTEX.y+.014,0.)*(mix(.51,1.48,vigour)*(1.-.94*root)-1.);
			tone*=mix(vec3(.58,.81,.88),vec3(1.18,1.03,.86),vigour)*(1.-root*.61);
			tone=mix(tone,vec3(.212,.156,.054),old*.48*UV.y);
		}
		if(flex>.0 && range_factor>.0){
			// Every secondary shoot carries its petiole with it. Only the
			// free blade above the joint gets independently phased flutter.
			bool tree=mode==0 && !understory;
			float tip=mode==0?smoothstep(.24,.97,flex):min(flex,1.);
			float reach_m=mode==2?clamp(COLOR.a,.037,1.):.37;
			float lag=tree?.29+.17*tip:.067+.14*tip;
			vec3 flow=air_wind(w.xz,TIME-lag,2.);
			vec2 local=deck_plane(MODEL_MATRIX,vec3(flow.x,0.,flow.y));
			float ripple=sin(TIME*3.79-dot(w.xz,vec2(.97,1.27))+.73*w.y);
			float tremor=sin(TIME*(6.81+phase*2.44)+phase*16.4+VERTEX.y*.93);
			float flutter=(.34+.66*flow.z)*(.66*tremor+.34*ripple)*tip;
			float amount=(tree?.103:(understory?.014:reach_m*.096))*range_factor*wind;
			vec2 bend=local*flex*(.81+.32*ripple)+vec2(-local.y,local.x)*.46*flutter;
			vec2 travel=bend*amount;
			if(!tree && distance(w,eye)<18.){
				vec2 push=deck_plane(MODEL_MATRIX,air_wake3(foot,TIME));
				float h=min(reach_m,max(.0,VERTEX.y+.014));
				travel+=push*(understory?.22:.56)*h*tip;
				VERTEX.y-=min(1.,dot(push,push))*h*tip*(understory?.10:.34);
			}
			VERTEX.xz+=travel;
			VERTEX.y+=amount*(.19*flutter-.12*dot(bend,bend));
			// The shader runs for the colour, velocity and shadow passes.
			// A rigid twig must not acquire its leaf's independent twist.
			if(tree && species!=9.){
				vec2 tilt=.13*flutter*vec2(-local.y,local.x);
				NORMAL=normalize(NORMAL+vec3(tilt.x*NORMAL.y,-dot(tilt,NORMAL.xz),tilt.y*NORMAL.y));
				crown_n=MODELVIEW_NORMAL_MATRIX*NORMAL;
			}
		}
		seed=UV2.x;
		up_=UV.y;
	}
}
void fragment(){
	vec3 c=tone;
	float transmission=.29;
	float ao=mix(.54,1.,up_);
	float rough=.62;
	if(mode==0 && species>=4.){
		vec3 n=normalize(crown_n);
		float weight=clamp(.48+UV2.y*.57,.26,1.);
		ao=cavity*weight;
		transmission=.47;
		if(species>9.5){
			// Curved, split ginkgo fans and the solid seed heads have no
			// externally cut edge. The veins follow the blade coordinates.
			float far=smoothstep(3.,18.,length(VERTEX));
			if(species<10.5){
				float ridge=sin(91.*UV.x+5.*UV.y)*sin(57.*UV.x);
				float fleck=texture(blade_d,vec2(.083,.394)+vec2((UV.x-.5)*.106,-.311*UV.y)).g;
				c*=.86+clamp(fleck*2.6,0.,.53)+.092*ridge*(1.-far);
				c=mix(c,c*vec3(1.22,1.09,.74),smoothstep(.76,.93,UV.y));
				ao=cavity*(.65+.31*UV.y);
				transmission=.64;
			}else{
				float midrib=1.-smoothstep(.0,.071+fwidth(UV.x),abs(UV.x-.5));
				float ribble=cos(UV.x*42.+.49*sin(UV.y*5.))*(1.-smoothstep(.02,.13,fwidth(UV.x)));
				c*=.89+(.29*midrib+.079*ribble)*(1.-far)+.14*UV.y;
				ao=mix(.56,.98,UV.y);
				transmission=species<11.5?.58:.34;
				rough=species<11.5?.56:.76;
				n=normalize(n+.62*normalize((VIEW_MATRIX*MODEL_MATRIX)[1].xyz));
			}
		}else if(species>8.5){
			// The first and last rings of each twig meet the branch scan.
			transmission=0.;
			c=vec3(.088,.044,.023)*(.61+.77*up_);
			rough=.86;
		}else if(species>7.5){
			c=mix(tone,petal,.38);
			transmission=.63;
			rough=.58;
		}else{
			bool pine=species>4.5 && species<6.5;
			float alpha=pine?texture(needle_a,UV,-.41).r:texture(blade_a,UV,-.32).r;
			float far=smoothstep(6.,35.,length(VERTEX));
			if(alpha<mix(.48,pine?.26:.39,far))discard;
			vec3 albedo=pine?texture(needle_d,UV).rgb:texture(blade_d,UV).rgb;
			float light=dot(albedo,vec3(.29,.61,.10));
			c=mix(tone*clamp(.25+light*7.4,.24,1.76),albedo,pine?.52:.24);
			if(species>5.5 && species<6.5){
				float snow=smoothstep(.21,.61,light+.35*up_);
				c=mix(c,vec3(.46,.54,.63)*(.62+light),snow);
				transmission=.17;
			}
			if(!pine){
				// Read the scan in its own cotangent frame. The old fixed
				// world X/Z frame lit every leaf vein in the same direction.
				vec2 slope=texture(blade_n,UV).rg;
				n=relief_normal(VERTEX,n,UV,slope,.93-.78*far);
				float thickness=clamp(1.-light*3.4,.23,.94);
				transmission=mix(.76,.29,thickness);
				c*=mix(vec3(.94,1.01,.92),vec3(1.12,1.08,.83),smoothstep(.031,.171,light));
			}
			c*=.62+.38*weight;
			if(understory){
				float brown=smoothstep(.85,1.24,tone.r/max(.001,tone.g));
				c=mix(c,tone*(.58+light*3.9),.74*brown);
				c*=.74+.32*weight;
				transmission*=1.-.81*brown;
			}
			rough=filtered_roughness(.50+.18*(1.-weight),n);
		}
		NORMAL=n;
	}else if(mode==0){
		// The lower-left cell holds a blossom spray. Interleave it with
		// leafy wood in the same crown and shade thinner shoots from behind.
		float bloom=step(hash11(seed*13.+.35),petals);
		float tile=bloom>.5?2.:(species==2.?1.:species);
		vec2 corner=vec2(mod(tile,2.),floor(tile*.5));
		vec2 ux=dFdx(UV)*.5,uy=dFdy(UV)*.5;
		vec2 extent=clamp(fwidth(UV),vec2(.004),vec2(.070));
		vec2 coord=(corner+clamp(UV,extent,1.-extent))*.5;
		vec4 scan=textureGrad(branch_atlas,coord,clamp(ux,vec2(-.04),vec2(.04)),clamp(uy,vec2(-.04),vec2(.04)));
		float distant=smoothstep(.012,.114,length(extent));
		if(scan.a<.46-.135*distant)discard;
		float tip=1.-UV.y;
		float depth=clamp(dot(tone,vec3(.46,5.7,.32)),.22,1.24);
		float cherry=smoothstep(.06,.29,scan.r-scan.g)*bloom;
		vec3 green=mix(scan.rgb*vec3(.72,.87,.69),scan.rgb*vec3(.86,.99,.92),tip);
		vec3 pigment=mix(green,scan.rgb*mix(vec3(1.),petal,.33),cherry);
		c=pigment*(.39+.63*depth)*mix(.71,1.07,tip)*mix(vec3(1.),tint,.56);
		vec3 up=normalize((VIEW_MATRIX*MODEL_MATRIX)[1].xyz);
		// The two-sided leaf cluster uses the branch normal on both sides.
		vec3 contour=vec3(dFdx(scan.g),dFdy(scan.g),0.);
		NORMAL=normalize(crown_n+.32*up-.66*contour*(1.-distant));
		float area=smoothstep(.18,.82,scan.g+tip*.53);
		transmission=mix(.32,.65,area);
		ao=mix(.95,.68,up_)*cavity;
		c*=mix(vec3(.71,.78,.73),vec3(1.11,1.06,.93),area)*(.61+.41*cavity);
	} else {
		c*=mix(.29,1.47,up_)*(.78+.47*seed);
		if(mode==2){
			c*=vec3(.78,.79,.89)*(.78+.22*up_);
			c+=vec3(.018,.027,.009)*up_*up_;
		}else c+=vec3(.034,.059,.015)*up_*up_;
		// Preserve the upward bent normal on both sides of a grass blade.
		vec3 up=normalize((VIEW_MATRIX*MODEL_MATRIX)[1].xyz);
		NORMAL=normalize(up+(mode==2?.67:.23)*normalize(crown_n));
		if(mode==2){
			float crisp=1.-smoothstep(.018,.29,fwidth(UV.x));
			float vein=1.-smoothstep(.012,.11,abs(UV.x-.5));
			float rib=sin(32.*UV.x+.49*cos(UV.y*7.))*sin(12.*UV.x);
			c*=1.+crisp*(.22*vein+.11*rib);
			if(length(VERTEX)<5.){
				// Registered detail from a real folded culm. The dry scan
				// controls longitudinal fibres while local growth controls hue.
				vec2 chart=vec2(.756+.014*(UV.x-.5)-.008*UV.y,.192+.331*UV.y);
				float fibre=texture(blade_d,chart).r;
				c*=mix(.78,1.24,smoothstep(.015,.29,fibre))*(1.-smoothstep(3.,5.,length(VERTEX)))+smoothstep(3.,5.,length(VERTEX));
				NORMAL=relief_normal(VERTEX,NORMAL,chart,texture(blade_n,chart).rg,.47*crisp);
			}
			transmission=.41+.19*up_;
			rough=.74-.18*crisp;
		}
	}
	ALBEDO=c;
	ROUGHNESS=rough;
	SPECULAR=.22;
	BACKLIGHT=c*vec3(1.,.88,.51)*transmission;
	EMISSION=c*(fill*2.2+(mode==0?.0:.081));
	AO=ao;
	AO_LIGHT_AFFECT=.6;
}
