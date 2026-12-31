shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/local_air.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D moss : source_color, repeat_enable, filter_linear_mipmap;
uniform bool photo = false;
uniform sampler2D stone_bed : hint_default_white, repeat_enable, filter_linear;
uniform float colony_reach = 57.;
uniform sampler2D fern : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fern_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fern_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D broad : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D broad_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D broad_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D twig : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D twig_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D twig_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D twig_arm : filter_linear_mipmap, repeat_disable;
varying flat int finish;
varying vec3 dye;
varying vec3 local;
varying vec3 hemisphere;
varying flat float seed;
varying vec3 eye_ray;

void vertex() {
	finish = int(COLOR.a*255.+.5);
	local = VERTEX;
	bool companion = INSTANCE_CUSTOM.a<-.5;
	bool underwood = INSTANCE_CUSTOM.a< -2.5;
	seed = underwood ? -3.-INSTANCE_CUSTOM.a : (companion ? -1.-INSTANCE_CUSTOM.a : INSTANCE_CUSTOM.a);
	float age = fract(seed*11.3);
	vec3 tint = mix(vec3(.72,.86,1.03), vec3(1.16,1.04,.71),age);
	if (photo && (finish==0 || finish==2 || finish>=9)) {
		// The stand shares a moisture regime. The younger, outer leaves
		// still vary within it without alternating blue and yellow stalks.
		float dry = smoothstep(.18,.92,seed*.69+age*.31);
		tint = mix(vec3(.79,.94,.91),vec3(1.15,.93,.73),dry);
		tint *= .82+.23*age;
	}
	if (photo && underwood) {
		// Colonies share a local cool-to-dry tint across stems and leaves.
		tint *= INSTANCE_CUSTOM.rgb;
	}
	if (finish == 1 || finish == 5) tint = pow(INSTANCE_CUSTOM.rgb,vec3(2.2));
	dye = pow(COLOR.rgb,vec3(2.2))*tint;
	vec3 flow=air_wind(MODEL_MATRIX[3].xz,TIME-.12*max(0.,VERTEX.y),0.);
	float wave=sin(2.36*TIME+seed*TAU-1.8*VERTEX.y)+.24*sin(5.3*TIME+VERTEX.x+seed*4.);
	if (finish==8) {
		VERTEX += vec3(sin(TIME*.9+12.*local.y),.74*wave,cos(TIME+local.x*7.))*.144;
	} else if (finish != 3) {
		if (finish==12 || companion) {
			// Shadow passes see the light's view. Use the player's camera
			// so that a companion shrub never sheds its shadow early.
			float d = distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
			float fade = finish==12 ? smoothstep(31.+seed*6.,48.+seed*4.,d)
				: smoothstep(39.+seed*7.,54.+seed*6.,d);
			if (underwood) {
				// Keep each whole mesh, its stem and its shadow coincident.
				float height = length(MODEL_MATRIX[1].xyz);
				float stop = colony_reach*clamp(.49+.46*height+seed*.082,.48,1.);
				fade = smoothstep(stop*.64,stop,d);
			}
			VERTEX = mix(VERTEX,vec3(0.,-.12,0.),fade);
		}
		float reach = max(VERTEX.y,0.);
		vec2 movement=flow.xy*(.082+.041*wave)*reach*min(reach,1.4);
		if(underwood || companion || finish==12){
			movement+=air_wake3(MODEL_MATRIX[3].xyz,TIME).xz*.46*min(reach,.81);
		}
		vec3 wind=vec3(movement.x,0.,movement.y);
		VERTEX.xz+=vec2(dot(wind,normalize(MODEL_MATRIX[0].xyz)),dot(wind,normalize(MODEL_MATRIX[2].xyz)));
		if (finish==4 || finish==5) VERTEX.y+=.009*wave*min(1.,reach);
		// A tall shoot may come from the adjoining 64 m tile. Sample its
		// root once for the entire clump, including shadow and wind passes.
		if(photo){
			float dist = distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
			if(dist<43.){
				vec2 root_uv = MODEL_MATRIX[3].xz/256.+vec2(.5/1024.);
				float stone = 1.-smoothstep(.51,.97,textureLod(stone_bed,root_uv,0.).a);
				VERTEX = mix(VERTEX,vec3(0.,-.12,0.),stone*(1.-smoothstep(26.,43.,dist)));
			}
		}
	}
	hemisphere = MODELVIEW_NORMAL_MATRIX*NORMAL;
	eye_ray = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
}

void fragment() {
	vec3 n = normalize(hemisphere);
	vec3 c = dye;
	vec3 emission = vec3(0.);
	float transmission = .35;
	float rough = .69;
	float close = 1.-smoothstep(9.,42.,length(eye_ray));
	if (finish==12) {
		float fold = exp(-abs(UV.x)*9.);
		float strand=.064*cos(28.*UV.x+UV.y*4.)*close*(1.-smoothstep(.03,.28,fwidth(UV.x)));
		c *= .64+.31*UV.y+.17*fold+.09*seed+strand;
		transmission = .37;
		rough = .71;
	} else if (finish == 13) {
		float mask = texture(twig_a,UV,-.28).r;
		if (mask<mix(.305,.48,close)) discard;
		vec3 scan = texture(twig,UV).rgb;
		vec2 pores = texture(twig_n,UV).rg;
		vec2 response = texture(twig_arm,UV).rg;
		float luma = dot(scan,vec3(.26,.65,.09));
		c = mix(scan,vec3(luma),.135)*(.27+1.42*c)*(.68+.44*response.x);
		n = relief_normal(VERTEX,n,UV,pores,.68*close);
		rough = filtered_roughness(.43+.27*response.y,n);
		transmission = .53;
	} else if (finish==15) {
		vec3 flower=texture(broad,UV).rgb;
		c=flower*.79+vec3(.095,.038,.003);
		n=relief_normal(VERTEX,n,UV,texture(broad_n,UV).rg,.71*close);
		rough=.62;
		transmission=.58;
	} else if (finish >= 9) {
		bool frond = finish == 9;
		float mask = frond ? texture(fern_a,UV,-.32).r : texture(broad_a,UV,-.34).r;
		if (mask < mix(.32,.49,close)) discard;
		vec3 scan = frond ? texture(fern,UV).rgb : texture(broad,UV).rgb;
		vec2 slope = frond ? texture(fern_n,UV).rg : texture(broad_n,UV).rg;
		float luma = dot(scan,vec3(.28,.63,.09));
		if (finish == 11) {
			c *= .067+luma*2.6;
			rough = .82;
			transmission = .06;
		} else {
			c = c*mix(scan,vec3(luma),.19)*1.42+scan*(frond?.24:.32);
			if(finish==10 && colony_reach<32.) c+=scan*.49+vec3(.008,.014,.003);
			c*=mix(vec3(.82,.93,.97),vec3(1.21,1.09,.84),smoothstep(.035,.28,luma));
			transmission = frond?.55:.62;
			if (finish==14) {
				c *= vec3(.83,1.27,.99);
				transmission = .66;
			}
			rough = frond?.54:.46;
		}
		n = relief_normal(VERTEX,n,UV,slope,.71*close);
		rough = filtered_roughness(rough,n);
	} else if (photo && finish==1) {
		float r = length(UV);
		c *= .69+.28*r+.044*close*cos(49.*r+seed*11.);
		c = mix(vec3(.43,.209,.046),c,smoothstep(.06,.23,r));
		transmission = .32;
		rough = .66;
	} else if (photo && finish==2) {
		// The glumes are geometry. Light passes through the fine awns
		// without a second bright silhouette over the shaded side.
		c *= .72+.22*UV.y+.13*seed;
		transmission = .27;
		rough = .84;
	} else if (finish==1) {
		// Thin silk-like lobes, radial brushwork and a pollen centre.
		float r = length(UV);
		float a = atan(UV.y,UV.x+.00001);
		float lobe = cos(a*(seed>.68?7.:5.));
		if (r>.747+.134*lobe-.039*cos(a*19.)*close) discard;
		c *= .68+.34*r+.18*lobe+.12*cos(61.*a)*close;
		c = mix(vec3(.99,.48,.037),c,smoothstep(.124,.249,r));
		emission = c*.14;
	} else if (finish==2) {
		// A silver seed head with lots of fine, angled hairs on a warm stem.
		float u = abs(UV.x);
		float v = UV.y;
		float strand = fract((v-u*.28)*24.);
		float width = .24+.67*sin(v*3.12);
		float barb = hash12(vec2(floor((v-u*.28)*24.),sign(UV.x)+seed));
		if (u>width*(.59+.41*barb) || (u>.095 && strand<.57*close*u)) discard;
		c *= .69+.32*barb+.23*v+.12*strand;
		emission = c*.15;
		transmission = .71;
	} else if (finish==3) {
		vec2 uv = local.xz+vec2(.39,.72)*local.y;
		vec3 mineral = texture(moss,uv*.49+seed*8.7).rgb;
		c *= .57 + 2.42*mineral;
		n = bump_dd(VERTEX,n,mineral.g,.024*close);
		transmission = 0.;
		rough = .67+.21*seed;
	} else if (finish==4) {
		float radius = length(UV);
		float vein = pow(.5+.5*cos(14.*atan(UV.x,UV.y+.00001)),11.);
		c *= .80+radius*.28+.3*vein*close;
		c *= 1.+.19*smoothstep(.89,.97,radius);
		rough = .35;
	} else if (finish==5) {
		c = mix(vec3(.98,.76,.56),c,smoothstep(.13,.88,UV.y));
		c *= 1.+.089*close*sin((UV.x-.14*UV.y)*37.);
		emission = c*.16;
	} else if (finish==6 || finish==7 || finish==8) {
		float light = .89+.19*sin(2.09*TIME+seed*TAU);
		if (finish==7) {
			vec2 pearl = UV*5.;
			float spots = smoothstep(.81,.91,1.-length(fract(pearl)-.5));
			c *= .51+.42*length(UV);
			c += spots*vec3(.43,.86,.99)*close;
			light *= .61+spots*1.45;
		} else if (finish==8) {
			light *= 3.3;
		}
		if (photo && finish!=8) {
			// Blue orchids and the rims of the small woodland fungi.
			// Leave the moving fireflies at their original intensity.
			float edge = clamp(length(UV),0.,1.);
			c = mix(vec3(.051,.116,.145),c,.21+.54*edge);
			light *= .29;
			transmission = .36+.49*edge;
			if (finish==6) c *= .83+.17*cos(UV.x*36.+UV.y*6.);
		}
		emission = c*light;
		rough = .38;
	} else {
		float rib = 1.-smoothstep(.015,.079,abs(UV.x));
		c *= 1.+close*(rib*.21+.083*cos((UV.y-abs(UV.x)*.18)*61.));
	}
	if (photo && finish<9 && finish!=3) {
		c = mix(c,vec3(dot(c,vec3(.27,.66,.07))),.21)*.79;
		if (finish==1) c *= .67+.25*seed;
		emission *= finish<6 ? 0. : .26;
	}
	AO = photo ? mix(.33,1.,smoothstep(-.04,.31,local.y)) : 1.;
	if (photo) AO_LIGHT_AFFECT = .38;
	NORMAL = n;
	ALBEDO = c;
	SPECULAR = .19;
	ROUGHNESS = rough;
	EMISSION = emission;
	BACKLIGHT = c*vec3(1.,.82,.55)*transmission;
}
