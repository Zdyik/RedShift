shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
#include "workshop.gdshaderinc"
uniform sampler2D tufa : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D noise_map : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D mould : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D paving : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform int hour=0;
varying vec3 p;
varying vec3 facing;
varying flat int kind;

void vertex(){
	p=VERTEX;
	facing=abs(NORMAL);
	kind=int(round(CUSTOM0.w*32.));
}

void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec2 st=facing.y>.69?p.xz:(facing.z>facing.x?p.xy:p.zy);
	float day=hour==2?.084:(hour==1?.47:(hour==3?.63:1.));
	vec3 color=pow(COLOR.rgb,vec3(2.2));
	float metal=.02;
	float rough=.76;
	float relief=0.;
	vec3 emit=vec3(0.);
	float close=1.-smoothstep(42.,181.,length(VERTEX));
	vec3 grit=texture(rock,st*.267).rgb;
	float freckles=texture(noise_map,st*1.37).g;
	float flow=TIME;
	if(kind==0){
		vec3 cut=texture(paving,st*.326).rgb;
		color=(cut*.94+.174*grit)*(.74+.42*freckles);
		relief=.019*cut.r+.012*grit.g;
	}else if(kind==1){
		rough=.33;
		metal=.81;
		bronze_skin(st*.89,.57,.96,color,rough,metal,relief);
		color*=.68+.36*freckles+.38*grit.r;
		emit=color*(.073+.18*(1.-day));
	}else if(kind==2){
		vec3 calcium=texture(tufa,st*.41).rgb;
		float film=1.-smoothstep(.015,.26,abs(UV.y-.951));
		float strata=sin(97.*p.y+calcium.g*14.+freckles*4.);
		float ribs=texture(noise_map,vec2(p.x+.38*p.z,p.y)*vec2(1.58,.118)).r;
		float wet=smoothstep(.35,.72,ribs+.3*grit.r);
		color=mix(vec3(.445,.316,.19),vec3(.673,.61,.51),.37+.64*freckles);
		color*=.26+calcium*.98+grit*.42+.19*ribs+.051*strata*close;
		float lobe=vnoise3(p*vec3(5.,1.,5.));
		float ridge=vnoise3(p*vec3(14.,1.6,14.));
		float stain=vnoise3(p*vec3(1.41,.86,1.18));
		float seep=smoothstep(.32,.71,.49*ribs+.52*lobe+.23*stain);
		color*=.39+.26*lobe+.24*ridge+.33*stain;
		color=mix(color,vec3(.079,.093,.037)*(.21+.61*ribs),seep*(.53-.46*film));
		color*=1.-.29*wet;
		relief=.063*lobe+.031*ridge;
		rough=.83-.41*wet-.14*film;
		relief+=.056*calcium.g+.033*ribs+.0027*strata*close;
	}else if(kind==3){
		// A shallow, opaque-bottomed spring. Both normal layers travel in
		// world metres. The moving caustic mask is locked to the stone bed.
		vec2 v=p.xz;
		float a=texture(noise_map,v*.216-vec2(.016,.039)*flow).r;
		float b=texture(noise_map,v*vec2(.53,.82)+vec2(.023,-.044)*flow).g;
		float rip=vnoise2(v*2.2+vec2(.52*a,.6*b-flow*.31));
		float scroll=vnoise2(v*vec2(3.1,4.1)-vec2(.16,.33)*flow+vec2(.57*a,.57*b));
		float w=.0074*a+.0028*b+.018*rip+.017*scroll;
		NORMAL=bump_dd(VERTEX,NORMAL,w,.83);
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float rim=1.-smoothstep(.0,.26,.952-UV.y+.026*rip);
		float light=1.-smoothstep(.0,.069,abs(.46-rip+.12*b));
		float depth=smoothstep(.18,.91,UV.y);
		vec3 bed=texture(tufa,v*.37+.036*ray.xz).rgb;
		vec3 water=mix(vec3(.002,.063,.047),vec3(.046,.117,.066),depth);
		float shade=vnoise3(p*.32+vec3(0.,.12*rip,0.));
		color=mix(water,bed*.73,.38*rim)*(.41+bed*.41+grit*.29+.41*shade);
		color=mix(color,vec3(.025,.092,.13),smoothstep(.51,.92,shade)*.61);
		metal=.29;
		float fres=.032+.36*pow(1.-max(0.,dot(VIEW,NORMAL)),3.);
		float cloud=smoothstep(.28,.66,vnoise3(ray*5.+flow*.014));
		emit=mix(vec3(.095,.217,.29),vec3(.69,.75,.82),cloud)*fres*(.15+day)*smoothstep(-.24,.32,ray.y);
		emit+=color*(.086+.167*day+.36*close*light*day);
		float caustic=abs(vnoise2((v+.137*ray.xz)*4.+a-flow*.15)-.49+.22*(b-.5));
		emit+=vec3(.034,.096,.081)*day*close*(1.-smoothstep(.007,.056,caustic));
		emit+=vec3(.003,.112,.095)*day*(1.-depth)*smoothstep(.12,.87,rip);
		float rim_light=smoothstep(.905,.937,UV.y)*smoothstep(.48,.72,rip+.25*a);
		emit+=rim_light*vec3(.27,.37,.23)*day;
		metal=.54;
		rough=.088+.11*b;
	}else if(kind==4){
		float t=UV.y;
		float slide=.721*t-flow*.94;
		float sheet=vnoise2(vec2(UV.x*91.,slide*2.6));
		float strand=vnoise2(vec2(UV.x*395.,slide*6.));
		float r=texture(noise_map,vec2(UV.x*7.4,slide*.187)).g;
		float spill=COLOR.r;
		float wet=spill+.34*sheet+.55*strand+.25*r-.29*t;
		if(wet<.953)discard;
		float white=smoothstep(.53,.91,.37*strand+.53*sheet+.29*r+.15*t);
		color=mix(vec3(.029,.102,.087),vec3(.47,.538,.494),white);
		relief=.014*strand+.061*sheet+.006*r;
		emit=(.048+.35*white)*day*vec3(.586,.86,.93);
		rough=.13+.18*r;
	}else if(kind==6){
		emit=color*(1.93+2.85*(1.-day)+.22*sin(TIME*2.7+p.x));
		rough=.19;
	}else{
		// The broken bi carries a single unwrapped band around its hole.
		vec2 surface=vec2(UV.x,UV.y);
		vec4 relief_map=texture(mould,abs(fract(surface*.5)*2.-1.));
		float crest=relief_map.a;
		float cut=max(.0,.54-relief_map.b);
		float gilt=smoothstep(.68,.87,crest+.21*grit.r);
		float face=smoothstep(.36,.92,facing.z);
		vec3 cast=texture(tufa,st*.157).rgb;
		color=mix(grit*.6+cast*.41,vec3(.113,.167,.195),.39);
		color*=.21+.46*freckles+face*(.78*crest-1.12*cut);
		color=mix(color,vec3(.42,.29,.14)*(.39+freckles),face*gilt*.46);
		rough=.8-.21*gilt;
		relief=.042*grit.g+.024*freckles+face*(.17*crest-.34*cut);
		emit=face*color*(.11+.18*(1.-day))*(.51+crest);
	}
	NORMAL=bump_dd(VERTEX,NORMAL,relief,close*.84);
	ALBEDO=max(vec3(.0),color);
	ROUGHNESS=clamp(rough,.088,.94);
	METALLIC=metal;
	EMISSION=emit;
}
