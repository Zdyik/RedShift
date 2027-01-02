shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform bool photo=true;
instance uniform bool flight_batch=false;
uniform sampler2D denticles : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gloss : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 rest;
varying flat int layer;
varying flat float animal;

float fin_angle(float x,float phase,float power){
	float u=clamp(x*.77,0.,1.);
	float beat=phase-u*(.83+.74*u);
	return smoothstep(0.,.43,u)*(.016+.133*u+
		(.076+.77*power)*(.44+.56*u)*(sin(beat)-.107*sin(beat*2.)));
}

void vertex(){
	rest=VERTEX;
	layer=int(round(UV2.x));
	vec4 state=flight_batch?INSTANCE_CUSTOM:vec4(0.,0.,.47,1.);
	animal=state.z;
	float beat=state.x;
	float power=state.y;
	if(layer==0 && abs(rest.x)>.41){
		float side=sign(rest.x);
		float reach=abs(rest.x)-.41;
		float phase=beat-.92*rest.z+.094*side*sin(animal*6.+beat*.37);
		// Integrate curvature along the fin instead of rotating the web
		// as a board. The tip travels last, and the trailing rim lags.
		float span=reach*.25;
		vec2 arc=vec2(.41,0.);
		for(int i=0;i<4;i++){
			float a=fin_angle((float(i)+.5)*span,phase,power);
			arc+=span*vec2(cos(a),sin(a));
		}
		float tip=fin_angle(reach,phase,power);
		vec2 tangent=vec2(cos(tip),sin(tip));
		vec2 vertical=vec2(-tangent.y,tangent.x);
		vec2 pos=arc+vertical*rest.y;
		VERTEX.xy=pos*vec2(side,1.);
		NORMAL.xy=mat2(tangent,vertical)*vec2(NORMAL.x*side,NORMAL.y)*vec2(side,1.);
		float twist=.22*power*reach*cos(phase-.78*reach);
		NORMAL.z+=twist*NORMAL.y;
		NORMAL=normalize(NORMAL);
	}else if(layer==2){
		float t=UV2.y;
		float wave=beat*.78-8.61*t+animal;
		vec2 bend=vec2(.186*sin(wave),.124*cos(wave));
		VERTEX.xy+=bend*t*t;
		vec2 slope=2.*bend*t+t*t*vec2(-1.601*cos(wave),1.068*sin(wave));
		NORMAL.z-=dot(NORMAL.xy,slope)/1.89;
		NORMAL=normalize(NORMAL);
	}else if(layer==1){
		float t=UV2.y;
		VERTEX.xy+=vec2(sign(rest.x)*.018,.024)*sin(beat*.71-t*.82+animal)*t*t;
	}
	if(state.w<.5) VERTEX=vec3(0.);
}

// A sparse, staggered constellation of ventral pigment. Each specimen
// keeps the same spot distribution through every camera rebase.
float freckles(vec2 p,float seed){
	vec2 cell=floor(p);
	vec2 q=hash22(cell+seed);
	vec2 f=fract(p)-(.224+.552*q);
	float speck=hash12(cell+vec2(seed,73.3));
	float size=.052+.173*speck;
	float aa=clamp(length(fwidth(p))*.48,.045,.22);
	return smoothstep(.28,.69,q.x+q.y*.36)*(1.-smoothstep(size-aa,size+aa,length(f*vec2(1.,.91))));
}

void fragment(){
	vec2 uv=rest.xz+vec2(.16,.42)*rest.y;
	vec2 st=uv*vec2(4.7,4.1)+vec2(.026,.063)*sin(11.*uv.yx+animal);
	float skin=texture(gloss,st).r;
	float footprint=length(fwidth(uv));
	float fine=1.-smoothstep(.007,.063,footprint);
	vec2 seed=vec2(8.3,4.63)*animal;
	float wide=fbm2(uv*vec2(4.6,6.2)+seed,3);
	float scuff=vnoise2(uv*vec2(29.,48.)+seed.yx);
	float grit=.5;
	if(photo && footprint<.019){
		grit=mix(.5,vnoise2(uv*146.+seed),1.-smoothstep(.002,.019,footprint));
	}
	float patina=.56*wide+.29*scuff+.15*grit;
	float wear=.53*scuff+.32*grit+.15*skin;
	vec3 blue=mix(vec3(.011,.013,.022),vec3(.051,.068,.097),smoothstep(.22,.78,patina));
	vec3 cream=mix(vec3(.44,.397,.325),vec3(.851,.801,.686),patina);
	vec3 coat=blue;
	float rough=.553+.159*(wide-.51)+.142*(skin-.58);
	float micro=photo?.15:.09;
	float skin_light=.0;
	float a=abs(rest.x);
	if(layer==0){
		float flank=smoothstep(.19,1.54,a);
		float margin=max(.053,.059+.059*flank+.184*(wear-.51)+.089*(wide-.42));
		float pale=smoothstep(-.04,.042,-UV.y-margin);
		float hem=1.-smoothstep(.866,.941,UV.x+.14*(wear-.5));
		pale*=mix(1.,hem,smoothstep(.22,.92,a));
		// Broken shoulders, not mirrored decals. A minute lilac bloom
		// follows oblique views along the upper leading edge.
		float cap=.132*(1.-smoothstep(.31,.68,a));
		float drape=abs(rest.z+.46-(a-.27)*.51+.086*(patina-.5));
		float shoulder=(1.-smoothstep(cap*.36,cap+.017,drape))*
				smoothstep(.102,.25,a)*smoothstep(.18,.47,UV.y)*(1.-smoothstep(.42,.68,a));
		float scratch=smoothstep(.65,.83,wear-.08*scuff)*smoothstep(.44,.73,wide);
		coat=mix(blue,vec3(.422,.46,.476),shoulder*(.16+.34*patina)+scratch*.52);
		coat+=vec3(.025,.044,.049)*pow(1.-abs(dot(NORMAL,VIEW)),3.);
		float fleck=freckles(uv*11.+.23*scuff,animal*41.);
		float small=photo?freckles(uv*42.+.34*grit,animal*11.):0.;
		float spread=.34+.66*smoothstep(.1,.49,a+rest.z*.31+scuff*.13);
		float ink=(.53*fleck*(1.-smoothstep(.018,.078,footprint))+.39*small*fine+.44*smoothstep(.57,.71,patina))*spread;
		float pool=.681*smoothstep(.64,.807,patina+.123*flank)*flank;
		vec3 underside=mix(cream,blue,smoothstep(.161,.72,ink+pool));
		float socket=length(vec2((a-.362)*1.33,rest.y));
		pale*=mix(1.,smoothstep(.03,.08,socket),1.-smoothstep(-.673,-.55,rest.z));
		coat=mix(coat,underside,pale);
		float aperture=pow(a/.252,3.6)+UV.x/.051;
		float cavity=1.-smoothstep(.734,1.04,aperture);
		// The rolled lower lip faces the sun at grazing angles. Carry a
		// broken band of dark pigment over the rim, into the pale belly.
		float chin=1.-smoothstep(1.1,1.76,aperture+.19*(scuff-.5));
		coat=mix(coat,blue*vec3(1.14,.89,.81),chin*.97);
		rough+=chin*.17;
		// A slit behind the eye continues the dark shoulder marking.
		vec2 slot=vec2(a-.429,rest.z+.531);
		float slit=length(vec2(slot.x*19.,(slot.y-.96*slot.x)*63.));
		coat*=1.-.83*(1.-smoothstep(.63,1.18,slit))*smoothstep(.12,.31,UV.y);
		coat=mix(coat,vec3(.012,.009,.008)*(.18+patina),cavity);
		rough+=.11*cavity;
		skin_light=.058*flank;
	}else if(layer==1){
		// A local skin chart across the rolled surface prevents pigment
		// stretching near the rounded end where the body chart runs edge on.
		vec2 strip=vec2(rest.z,UV.y*.43);
		float fine_mottling=vnoise2(strip*166.+animal);
		float stipple=.39*vnoise2(strip*34.+seed)+.38*fine_mottling+.23*scuff;
		float white=smoothstep(.409,.831,UV.x+.226*(stipple-.5));
		float dapple=freckles(strip*67.+.29*stipple,animal*31.);
		coat=mix(blue,cream,white*(.786+.175*stipple-.31*dapple*fine));
		coat*=.87+.26*stipple;
		coat*=1.-.54*smoothstep(-.844,-.65,rest.z)*smoothstep(.5,.78,UV.y);
	}else if(layer==2 || layer==6){
		coat=mix(blue,cream,smoothstep(.21,.65,-UV.y));
	}else if(layer==4){
		float crease=1.-smoothstep(.097,.339,abs(UV.x+.16));
		coat=mix(cream,vec3(.014,.007,.005),crease*smoothstep(.0,.18,min(UV.y,1.-UV.y)));
	}else if(layer==3){
		float edge=smoothstep(.018,.021,UV.x);
		float cornea=smoothstep(.013,.017,UV.x);
		float gold=.48+.46*vnoise2(vec2(UV.y*15.,animal*33.));
		vec3 iris=mix(vec3(.002,.003,.004),vec3(.052,.031,.012)*gold,cornea);
		vec3 lid=mix(blue,cream,.57*smoothstep(.023,.05,-rest.y));
		float roll=.65+.22*cos(601.*UV.x+.26*sin(7.*UV.y));
		coat=mix(iris,lid*mix(roll,1.,smoothstep(.03,.06,UV.x)),edge);
		rough=mix(.119,.53,edge);
		micro*=edge;
	}
	NORMAL=relief_normal(VERTEX,NORMAL,st,texture(denticles,st).rg,micro*fine);
	ALBEDO=coat*(.92+.18*wear);
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	SPECULAR=micro==0.?.5:.267;
	BACKLIGHT=skin_light*coat;
}
