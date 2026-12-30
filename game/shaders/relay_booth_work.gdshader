shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_bar_wear.gdshaderinc"
uniform sampler2D grain_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D hide_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hide_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D hide_r : repeat_enable, filter_linear_mipmap;
varying flat vec2 cut;
varying vec3 point;
varying vec3 pigment;
void vertex(){
	point=VERTEX;
	cut=CUSTOM0.xy;
	pigment=COLOR.rgb;
}
void fragment(){
	float seed=cut.y;
	vec3 c=pow(pigment,vec3(2.2));
	float px=max(.0001,length(fwidth(UV)));
	float fine=1.-smoothstep(.004,.023,px);
	vec2 chart=UV;
	vec2 xy=vec2(.5);
	float height=0.;
	float rough=.5;
	float ao=1.;
	float detail=.6;
	if(cut.x>.5){
		// Seam allowance and edge cord. A pull button compresses the
		// stuffing and gathers the grain into short radial folds.
		chart=UV*vec2(2.11,-2.11)+seed;
		float pebble=clamp((texture(hide_d,chart).g-.089)*3.3,-.4,.62);
		xy=texture(hide_n,chart).rg;
		float texture_r=texture(hide_r,chart).r-.646;
		float side=UV2.x-abs(UV.x);
		float edge=min(side,UV2.y-abs(UV.y));
		float fold=1.-smoothstep(.003,.036,edge);
		float welt=1.-smoothstep(.001,.004+px,abs(side-.009));
		float thread=1.-smoothstep(.0006,.002+px,abs(side-.018));
		float stitch=(1.-smoothstep(.23,.38,abs(fract(UV.y*81.+seed)-.5)))*fine*thread;
		float radius=length(UV);
		float gather=sin(atan(UV.y,UV.x+.000001)*9.+12.*seed+43.*radius)*exp(-radius*27.);
		float sat=smoothstep(.015,.082,edge)*(1.-smoothstep(.07,.241,abs(UV.y+.066)));
		float polish=sat*(.47+.46*seed+.41*pebble);
		c*=.71+.28*polish+.22*gather+.59*pebble+.3*welt-.3*fold;
		c=mix(c,vec3(.372,.179,.073),.56*stitch);
		rough=.578+.36*texture_r+.13*fold-.247*polish;
		ao=(1.-.42*fold)*(.51+.49*smoothstep(.011,.058,radius));
		height=.003*welt-.003*fold+.0042*gather+.0008*stitch;
		detail=.94;
		SPECULAR=.386;
	}else{
		vec2 p=point.xz-vec2(point.x<14.?10.:19.,point.z<0.?-16.:10.);
		float width=.265;
		float plank=floor(p.y/width+.5);
		float margin=1.1925-max(abs(p.x),abs(p.y));
		bool endpiece=UV2.x<.1;
		chart=(endpiece?vec2(p.y,-p.x):vec2(p.x,-p.y))*vec2(.623,1.02);
		vec2 at=chart+hash22(vec2(seed,endpiece?14.7:plank));
		vec2 dx=dFdx(chart),dy=dFdy(chart);
		float wood=clamp((textureGrad(grain_d,at,dx,dy).r-.087)*10.6,-.57,.86);
		xy=textureGrad(grain_n,at,dx,dy).rg;
		float pores=textureGrad(grain_r,at,dx,dy).r-.722;
		float seam=endpiece?0.:1.-smoothstep(.0006,.0021+px,width*.5-abs(p.y-plank*width));
		seam*=.011/(.011+px);
		float haze=vnoise2(p*vec2(4.1,7.5)+seed*4.);
		float edge=1.-smoothstep(.0,.019+.099*haze,margin);
		float arm=(1.-smoothstep(.065,.59,1.1925-abs(p.y)))*(.41+.59*haze);
		float lamp=1.-smoothstep(.071,.218,length(p));
		float contact=1.-smoothstep(.015,.18,length(vec2(abs(p.x)-.65,abs(p.y)-.83)));
		float mark=rubbed_ring(p-vec2(.463+.062*seed,.669),.047,px)+rubbed_ring(p+vec2(.513,.693-.127*seed),.051,px);
		float scratch=(rub_lines(p+seed,px)+rub_lines(mat2(vec2(.819,.574),vec2(-.574,.819))*p,px))*(.16+arm+contact*.38)*fine;
		float expose=edge*smoothstep(.16,.63,haze+.49*wood);
		float joint=abs(abs(p.x)-1.062);
		float band=(1.-smoothstep(.001,.003+px,joint))*.013/(.013+px);
		c*=.502*(1.+wood*.88)*(.862+.234*hash11(plank+seed))*(.92+.183*haze);
		c*=1.-.48*seam-.13*arm-.18*mark-.46*lamp;
		c=mix(c,vec3(.286,.137,.048),clamp(.54*expose+.54*scratch,0.,.78));
		c=mix(c,vec3(.285,.134,.046),band*.87);
		rough=.462+pores-.14*arm-.073*contact+.21*mark+.19*scratch+.15*seam+.078*expose;
		ao=1.-.29*seam-.41*lamp;
		height=.00048*wood-.0009*seam-.00064*scratch-.00034*mark;
		detail=1.18;
		SPECULAR=.43;
	}
	NORMAL=bump_dd(VERTEX,NORMAL,height,fine);
	NORMAL=relief_normal(VERTEX,NORMAL,chart,xy,detail*fine);
	ALBEDO=c;
	EMISSION=c*.056*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.51;
	ROUGHNESS=filtered_roughness(clamp(rough,.17,.87),NORMAL);
}
