shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/vesper/street_air.gdshaderinc"

uniform sampler2D bark : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bark_r : repeat_enable,filter_linear_mipmap;
uniform sampler2D pine_bark : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pine_n : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pine_arm : repeat_enable,filter_linear_mipmap;
uniform sampler2D single : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D single_n : hint_normal,repeat_disable,filter_linear_mipmap;
uniform sampler2D single_a : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D needles : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D needles_n : hint_normal,repeat_disable,filter_linear_mipmap;
uniform sampler2D needles_a : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D leaflet : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D leaflet_n : hint_normal,repeat_disable,filter_linear_mipmap;
uniform sampler2D leaflet_a : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D tufts : filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 dye;
varying vec3 p;
varying vec3 sky;
varying flat vec4 climate;
varying float layer;
varying flat vec3 eye_in_pass;

void vertex() {
	eye_in_pass=IN_SHADOW_PASS ? (VIEW_MATRIX*MAIN_CAM_INV_VIEW_MATRIX[3]).xyz : vec3(0.);
	p=VERTEX;
	climate=INSTANCE_CUSTOM;
	dye=pow(COLOR.rgb,vec3(2.2))*mix(vec3(.84,.93,1.),vec3(1.05,1.08,.88),climate.a);
	float height=smoothstep(.4,7.1,p.y);
	layer=clamp(.32+.23*height+.31*smoothstep(.3,2.2,length(p.xz))+.28*UV2.y,.3,1.);
	// Everything above a fork inherits its delayed sway. The extra twist
	// is zero at a leaf's attachment and grows towards the free edge.
	vec2 world=(MODEL_MATRIX*vec4(p,1.)).xz;
	vec2 cell=street_phase(world);
	vec3 flow=air_wind(MODEL_MATRIX[3].xz,TIME-.32-.17*height,3.);
	float fork=sin(dot(cell,vec2(37.,21.))-TIME*2.58+climate.a*TAU+.37*p.y);
	float tip=clamp(UV2.y,0.,1.);
	float flutter=sin(dot(cell,vec2(71.,103.))-TIME*7.29+climate.a*24.+p.y*1.48);
	float twist=tip*(.26+.74*flow.z)*(.28*fork+.72*flutter);
	vec2 drift=flow.xy*(.083*height*height+.023*fork*height);
	vec2 crosswind=vec2(-flow.y,flow.x);
	VERTEX.xz+=street_plane(MODEL_MATRIX,drift+.032*crosswind*twist);
	VERTEX.y+=.013*twist;
	vec2 tilt=street_plane(MODEL_MATRIX,crosswind)*(.21*twist);
	NORMAL=normalize(NORMAL+vec3(tilt.x*NORMAL.y,-dot(tilt,NORMAL.xz),tilt.y*NORMAL.y));
	sky=MODELVIEW_NORMAL_MATRIX*NORMAL;
}

void fragment() {
	float mode=UV2.x;
	float d=distance(VERTEX,eye_in_pass);
	vec3 n=normalize(sky);
	vec3 c=dye;
	float ao=layer, scatter=0., gloss=.63;
	float fill=.11;
	float wet=(.34+.34*climate.a)*(.21+.79*planet_weather.y);
	float fine=1.-smoothstep(13.,58.,d);
	if(mode<.5){
		bool pine=mode<-.5;
		vec2 q=UV+vec2(climate.a,.27);
		vec3 skin=pine?texture(pine_bark,q).rgb:texture(bark,q).rgb;
		vec2 relief=pine?texture(pine_n,q).rg:texture(bark_n,q).rg;
		float ridge=pine?texture(pine_arm,q).g:texture(bark_r,q).r;
		float damp=1.-smoothstep(.06,1.42,p.y+skin.r*1.1);
		float furrow=smoothstep(.19,.79,.84-ridge+.44*wet+.41*damp);
		float moss=damp*smoothstep(.17,.64,.43*ridge+.42*vnoise2(q*4.13));
		c=mix(skin*vec3(1.76,1.38,1.19),skin*vec3(.62,1.24,.59),moss);
		c=mix(c,dye,smoothstep(61.,171.,d)*.77)*(.99-.36*furrow);
		n=relief_normal(VERTEX,n,q,relief,.94*fine);
		ao=.94-.45*damp;
		gloss=clamp(.58+.42*(ridge-.58)-.24*furrow,.23,.84);
	}else if(mode<3.5){
		// The mid- and far-field meshes keep a curved spine and forks.
		// Recover unassociated tint after mip filtering the coverage.
		// Let the anisotropic footprint absorb subpixel twigs in motion.
		vec4 leaf=texture(tufts,UV,-.28);
		vec2 edge=abs(fract(UV*4.)-.5)*2.;
		float coarse=smoothstep(.001,.041,max(fwidth(UV.x),fwidth(UV.y)));
		if(leaf.a<mix(.55,.29,coarse)+.43*coarse*smoothstep(.68,.97,max(edge.x,edge.y))) discard;
		vec3 rgb=leaf.rgb/max(leaf.a,.001);
		float tips=clamp(.95*rgb.r+.31*rgb.g,.08,1.);
		c*=layer*mix(vec3(.76,1.,1.12),vec3(1.27,1.09,.76),rgb.b)*(.36+1.3*tips);
		ao*=.64+.45*tips;
		scatter=.39;
		fill=.31;
		gloss=.49;
	}else if(mode>13.5){
		if(mode>15.5){
			// Persistent brown fibres at the base of old palm fronds.
			vec2 q=UV*vec2(.57,.31)+p.y*.18;
			c*=.56+texture(pine_bark,q).g*4.;
			n=relief_normal(VERTEX,n,q,texture(pine_n,q).rg,.72*fine);
			gloss=.61-.19*wet;
		}else{
			bool fan=mode>14.5;
			// Ginkgo venation splits towards the fan margin. Each segment
			// of a palm frond has a separate folded, parallel vein field.
			float s=fan?(UV.x-.5)/max(.048,UV.y):UV.x-.5;
			float x=s*(fan?17.:8.);
			float f=fract(x);
			float rib=(1.-smoothstep(.0,.15,abs(f-.5)))*(1.-smoothstep(.07,.7,fwidth(x)));
			float bundle=sin(x*14.8+UV.y*1.7)*(1.-smoothstep(.01,.23,fwidth(x)));
			float dry=smoothstep(.83,1.07,UV.y+.08*sin(p.x*39.)-.13*climate.a);
			vec2 grain=UV*vec2(.084,.17)+vec2(.058,.13);
			vec3 veins=texture(single,grain).rgb;
			c*=.62+.37*UV.y+.23*rib+.052*bundle+.24*veins.r;
			if(fan){
				float patina=smoothstep(.074,.18,veins.g)+.47*sin(11.*s+1.48*UV.y);
				c*=mix(vec3(.71,.84,.83),vec3(1.04,.97,.77),clamp(patina,.0,1.));
			}
			c=mix(c,vec3(.49,.259,.06),dry*.44);
			n=relief_normal(VERTEX,n,grain,texture(single_n,grain).rg,.57*fine);
			gloss=.47-.24*wet+.16*dry;
			scatter=fan?.66:.42;
			fill=fan?.39:.44;
			ao*=.68+.32*UV.y;
		}
	}else if(mode<5.5 || mode>9.5){
		bool pine=mode<4.5;
		bool broad=mode>9.5;
		float mask=broad?texture(single_a,UV,-.32).r:(pine?texture(needles_a,UV,-.35).r:texture(leaflet_a,UV,-.3).r);
		if(mask<mix(.45,pine?.23:.31,smoothstep(9.,49.,d))) discard;
		vec3 leaf=broad?texture(single,UV).rgb:(pine?texture(needles,UV).rgb:texture(leaflet,UV).rgb);
		vec2 relief=broad?texture(single_n,UV).rg:(pine?texture(needles_n,UV).rg:texture(leaflet_n,UV).rg);
		float veins=dot(leaf,vec3(.27,.65,.08));
		c=mix(c*clamp(.39+veins*(broad?6.:9.),.4,2.2),leaf,pine?.52:.24);
		c*=.69+.39*layer;
		n=relief_normal(VERTEX,n,UV,relief,.99*fine);
		float ridge=smoothstep(.29,.54,abs(relief.x-.5)+abs(relief.y-.5));
		c*=1.+.21*ridge*fine;
		gloss=.49-.28*wet;
		scatter=.37+.3*smoothstep(.04,.15,veins);
		fill=.33;
	}else if(mode<6.5){
		c=texture(needles,UV).rgb;
	}else if(mode<7.5){
		c=vec3(.25,.137,.071)*(.72+.19*sin(length(UV)*59.+vnoise2(UV*4.)*3.4));
	}else{
		if(mode<8.5) c=mix(vec3(.52,.163,.045),c,smoothstep(.03,.74,UV.y));
		c*=mix(.62,1.18,UV.y);
		gloss=.37-.18*wet;
		scatter=.56;
		fill=.28;
	}
	float rim=pow(1.-abs(clamp(dot(n,VIEW),-1.,1.)),3.);
	vec3 reflected=mix(vec3(.62,.78,1.),climate.rgb,.47);
	ALBEDO=c;
	NORMAL=n;
	ROUGHNESS=filtered_roughness(gloss,n);
	SPECULAR=.29;
	AO=ao;
	AO_LIGHT_AFFECT=.59;
	BACKLIGHT=c*scatter;
	EMISSION=(c*fill*vec3(.64,.91,1.13)+reflected*rim*wet*.044)*ao;
}
