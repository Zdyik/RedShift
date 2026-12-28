shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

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

void vertex() {
	p=VERTEX;
	climate=INSTANCE_CUSTOM;
	dye=pow(COLOR.rgb,vec3(2.2))*mix(vec3(.84,.93,1.),vec3(1.05,1.08,.88),climate.a);
	float height=smoothstep(.4,7.1,p.y);
	layer=clamp(.32+.23*height+.31*smoothstep(.3,2.2,length(p.xz))+.28*UV2.y,.3,1.);
	// The town shifts its origin by multiples of 192 m.
	vec2 cell=(MODEL_MATRIX*vec4(p,1.)).xz*(TAU/192.);
	float gust=sin(.91*TIME+dot(cell,vec2(8.,3.)));
	float fast=sin(2.13*TIME+dot(cell,vec2(37.,21.))+climate.a*TAU);
	VERTEX.xz+=vec2(1.,.46)*(.051*height*height*gust+.028*fast*UV2.y*(.71+.29*gust));
	sky=MODELVIEW_NORMAL_MATRIX*NORMAL;
}

void fragment() {
	float mode=UV2.x;
	float d=length(VERTEX);
	vec3 n=normalize(sky);
	vec3 c=dye;
	float ao=layer, scatter=0., gloss=.63;
	float fill=.11;
	float wet=.34+.34*climate.a;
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
		vec4 leaf=texture(tufts,UV,-1.08);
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
		n=relief_normal(VERTEX,n,UV,relief,.83*fine);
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
