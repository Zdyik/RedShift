shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"

uniform sampler2D celadon : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D washi : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D canvas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D runner : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 normal_local;
varying vec3 pigment;
varying flat vec2 finish;
varying flat int stock;
varying flat float lot;

void vertex(){
	p=VERTEX;
	normal_local=NORMAL;
	pigment=pow(COLOR.rgb,vec3(2.2));
	finish=CUSTOM0.xy;
	stock=int(CUSTOM0.w*32.+.5);
	lot=hash12(mod(MODEL_MATRIX[3].xz,vec2(192.))+vec2(1.16,4.2));
}

float thread(float d,float width,float px){
	return 1.-smoothstep(max(.0,width-px),width+px,abs(d));
}

float rect(vec2 xy,vec2 extent,float px){
	vec2 d=abs(xy)-extent;
	return 1.-smoothstep(-px,px,max(d.x,d.y));
}

void fragment(){
	vec3 n=normalize(normal_local);
	vec3 w=tri_w(n,4.);
	vec2 st=w.y>.5?p.xz:(w.x>w.z?p.zy:p.xy);
	float px=max(.00005,.57*length(fwidth(p)));
	float fine=1.-smoothstep(.001,.005,px);
	float near=1.-smoothstep(.004,.025,px);
	vec3 base=pigment;
	float rough=finish.x;
	float metal=finish.y;
	float ao=1.;
	float spec=.34;
	vec3 illumination=vec3(.0);
	vec3 perturb=vec3(.0);
	vec3 reflected=reflect(-VIEW,NORMAL)*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
	vec2 q=st*vec2(2.15,2.4)+vec2(lot,.756-.5*lot);
	vec3 mottling=texture(enamel,q).rgb;
	float pits=texture(scale_rough,q).r;
	vec2 tooth=texture(scale_normal,q).xy*2.-1.;
	float grain=texture(scrapes,q*1.76).r;
	float variation=dot(mottling,vec3(.33,.54,.13));
	float feather=clamp(.39+1.87*(pits-.54),.0,1.);
	if(stock==16 || stock==17){
		bool plate=stock==16;
		vec2 radial=p.xz-(plate?vec2(1.086,.298):vec2(.995,-.171));
		float height=plate?p.y-UV2.x:p.y;
		float r=length(radial);
		float angle=atan(radial.y,radial.x);
		float wave=plate?sin(r*377.+feather*1.37+.4*sin(5.*angle)):sin(height*324.+feather*.86);
		float cloud=vnoise3(p*84.+vec3(.0,.0,lot));
		vec3 crazing=texture(celadon,st*5.64+lot+vec2(.21,.013)*UV2.y).rgb;
		float craze=1.-smoothstep(.075,.326,crazing.g);
		float swirl=sin(206.*r+angle+variation+2.6*cloud+.47*sin(angle*3.));
		float lip=plate?.049:.22;
		float falls=plate?.0:.04*pow(max(.0,cos(angle*4.+.68)),59.);
		float rim=smoothstep(lip-.006,lip-.001,height+falls+.002*feather+.003*cloud);
		float foot=1.-smoothstep(.009,.017,height+.005*pits);
		vec2 pixel=st*(plate?340.:424.)+lot;
		float flecks=hash12(floor(pixel));
		float spots=smoothstep(.85,.96,flecks)*thread(length(fract(pixel)-.5),.22,.084)*fine;
		float drip=plate?.0:smoothstep(.75,1.,feather);
		base*=.23+.39*feather+.17*wave+.16*drip+.31*cloud+.14*variation;
		base*=vec3(.76,.93,1.13);
		if(plate){
			base=mix(base,crazing*vec3(.258,.368,.375),.62);
			base=mix(base,vec3(.062,.05,.023),.21*smoothstep(.16,.97,swirl)*smoothstep(.55,.85,n.y));
		}
		base*=1.-(.36*craze+.08*spots)*near;
		base=mix(base,vec3(.092,.031,.009)*(.13+.68*pits+.81*cloud),max(rim,foot));
		base*=1.-.92*spots;
		base+=vec3(.012,.014,.01)*smoothstep(.66,.93,cloud);
		float bounce=plate?(UV2.y>2.5?1.:mix(.19,.82,smoothstep(.028,.053,height))):smoothstep(.0,.094,height);
		ao=.23+.77*bounce;
		base*=mix(.54,1.,bounce);
		rough=.268+.34*foot+.113*feather-.033*wave+.09*craze;
		perturb=tooth.xyy*.112*near;
		illumination=base*vec3(.091,.123,.155)+vec3(.051,.033,.016)*exp2(-13.*abs(reflected.y-.54))*bounce;
		spec=.154;
		float flash=exp2(-32.*abs(reflected.y-.52))*(.1+.86*cloud);
		illumination+=vec3(.117,.084,.055)*flash*bounce;
		illumination+=vec3(.118,.177,.19)*exp2(-15.*abs(reflected.x-.44))*bounce*(.68+.32*feather);
	} else if(stock==18){
		base*=.54+.62*feather+.093*fine*cos(3292.*p.x+44.*p.y);
		base=mix(base,vec3(.29,.123,.042),.56*smoothstep(.76,.93,pits));
		base*=smoothstep(.18,.268,p.y);
		rough=.41+.2*grain;
		spec=.18;
	} else if(stock==10){
		// Paper: fibre density modulates the transmission. The seams and
		// hoops occlude the bulb rather than emitting glowing stripes.
		vec2 uv=UV*vec2(2.,.94)+vec2(.0,lot);
		vec3 sheet=texture(washi,uv).rgb;
		float theta=UV.x*6.283185;
		float pole=abs(UV.y-.5)*2.;
		float ribs=thread(fract(UV.y*14.+.5)-.5,.057,px*22.);
		float lap=thread(fract(UV.x*10.+.5)-.5,.031,px*8.);
		float crumple=sin(122.*UV.y+7.*sin(theta*3.)+4.*sin(theta*6.));
		float bulb=exp2(-15.*pow(abs(p.y+.053),1.56));
		float facing=.55+.45*cos(theta-1.27-2.*lot);
		float hot=bulb*(.35+.79*pow(facing,5.));
		float density=clamp(.052+1.47*sheet.r+sheet.g+.053*crumple,.14,1.35);
		ao=1.-.65*ribs-.5*lap;
		ao*=1.-.61*smoothstep(.79,1.,pole);
		base=sheet*.077;
		illumination=(vec3(.179,.005,.0009)+vec3(.55,.062,.004)*hot*hot)*density*ao;
		perturb=tooth.xyy*.064*near;
		spec=.032;
	} else if(stock==12){
		// Oiled canvas. Dirt gathers in the turned hem. Repairs interrupt
		// the warp, with separate thread pitch across and along the roll.
		vec2 uv=UV;
		vec3 woven=texture(canvas,uv*vec2(.93,1.34)+lot).rgb;
		float edge=min(1.481-uv.y,3.45-abs(uv.x));
		float hem=thread(edge-.024,.0028,px)+thread(edge-.036,.0021,px);
		float join=thread(fract(uv.x/1.68+.5)-.5,.003,px*.65);
		float grime=1.-smoothstep(.0,.115,max(.0,edge));
		float bite=thread(abs(fract(uv.x*91.)-.5)-.17,.14,px*85.);
		vec2 patch=uv-vec2(-3.014+.19*lot,1.361);
		patch.y+=.048*patch.x;
		float piece=rect(patch,vec2(.165,.081),px);
		float seam=piece-rect(patch,vec2(.156,.073),px);
		float stitch=thread(fract(uv.x*67.+uv.y*66.)-.5,.22,px*61.)*fine;
		base=mix(woven,woven.bgr*.27+vec3(.18,.093,.034),piece*.86);
		base*=clamp(1.-.58*hem-.3*join-.59*seam-.39*grime+.08*feather,.16,1.15);
		base+=vec3(.093,.057,.031)*(hem*bite+seam*stitch)*fine;
		float window=.04+.67*max(.0,-n.y)+.13*max(n.z,0.);
		float lamp=exp2(-2.4*length(vec2(abs(p.x)-1.664,p.z-.657)));
		illumination=base*vec3(1.,.62,.33)*window*(.61+2.16*lamp);
		rough=.83-.34*grime*feather;
		perturb=tooth.xyy*.096*near;
	} else if(stock==6){
		vec2 pile=p.xz/vec2(.614,.546)+lot;
		vec3 mat=texture(runner,pile).rgb;
		float wear=1.-smoothstep(.17,1.14,abs(p.x));
		float clay=clamp((variation-.092)*1.64,.0,.46)*wear;
		base=mat*(.47+.63*wear)+vec3(.17,.093,.048)*clay;
		base*=mix(.3,1.,smoothstep(.134,.141,p.y));
		rough=.86-.18*feather;
		perturb=tooth.xyy*.28*near;
		spec=.22;
	} else if(stock==4 || stock==8){
		// A dark pupil and a separate catchlight. The terminal has smoked
		// cover glass with a faint reflection beneath its anti-glare film.
		bool eye=stock==4;
		vec2 uv=eye?(p.xy-vec2(2.37,1.532)):vec2(p.x-.817,(p.y-.181)*.682-(p.z-.262)*.731-.036);
		float r=length(uv);
		float key=exp2(-39.*abs(reflected.y+.19*reflected.x-.32));
		float haze=exp2(-6.*abs(reflected.x+.26));
		base*=.49+.49*feather;
		float spot=eye?1.-smoothstep(.006,.009,length(uv+vec2(.012,-.009))):.0;
		if(eye){
			illumination=vec3(.014,.135,.108)*smoothstep(.062,.107,r);
			illumination+=vec3(.69,.95,1.)*spot;
			base*=smoothstep(.013,.029,r);
		} else {
			float fade=exp2(-239.*dot(uv,uv));
			illumination=vec3(.001,.052,.057)*fade*(.61+.27*haze);
			float spill=exp2(-32.*length(uv-vec2(.031,-.051)-reflected.xy*.046));
			illumination+=vec3(.012,.15,.147)*spill+vec3(.11,.042,.015)*exp2(-129.*abs(uv.x+.04+.04*reflected.x));
			illumination*=.961+.039*fine*sin(uv.y*2584.);
		}
		illumination+=vec3(.31,.45,.48)*(.36*key+.14*haze+.46*fresnel);
		rough+=.1*grain+.049*feather;
		spec=.17;
	} else if(stock==15){
		illumination=pigment*(1.04+.38*feather+.24*max(.0,n.z));
		base*=.21;
	} else if(stock==7){
		base*=.58+.08*pits;
		base*=.4+.6*smoothstep(.0,.15,UV.y);
		rough=.81;
		spec=.15;
	} else if(stock==1 || stock==2 || stock==5){
		bool guide=stock==5;
		bool brass=stock==2;
		float lip=clamp((1.-max(w.x,max(w.y,w.z)))*3.2,.0,1.);
		float button=length(p.xy-vec2(2.37,1.18));
		float hand=brass?1.-smoothstep(.035,.091,button):.0;
		float tool=sin(button*2583.+2.*pits)*fine*hand;
		vec2 slope=vec2(0.);
		worn_coat(st+lot,.42+.29*lot,near,lip*.89,guide?.29:.19,hand,guide?.39:.56,base,slope,rough,metal);
		base*=.68+.53*feather+.13*tool;
		rough=clamp(rough+.13*(.4-feather)-.06*hand+.045*tool,.2,.76);
		if(guide){
			float brush=texture(scrapes,p.xz*vec2(.44,4.71)).r;
			base*=.81+.71*brush;
			rough=.28+.23*feather;
		}
		// Contact falloff around the button, camera bezel and guide rails.
		if(p.x>2.1 && p.x<2.65 && p.y>.89){
			float seat=min(button-.107,length(p.xy-vec2(2.37,1.532))-.133);
			ao=mix(.36,1.,smoothstep(.0,.028,seat));
			ao=mix(ao,1.,smoothstep(.439,.462,p.z));
		}
		vec2 scar=(slope*.39+tooth*.048)*near;
		perturb=scar.xyy*w.z+scar.yxy*w.x+scar.xxy*w.y;
		float shine=exp2(-13.*abs(reflected.y-.26+.17*reflected.x));
		illumination=(base+vec3(.016))*(.09+.26*shine)*(.76+feather)*ao;
		spec=.27;
		if(p.x>.56 && p.x<1.08 && p.z<.53 && p.y<.4 && !guide){
			metal*=.47;
			rough=max(.54,rough);
			spec=.096;
			base*=.69;
		}
	} else {
		float helix=sin(1171.*UV.x+1973.*UV.y)*fine;
		float fibre=stock==9 || stock==14 ? .18*helix:.0;
		base*=.82+.32*feather+fibre;
		if(stock==14){base*=.47+.29*cos(684.*UV.x-270.*UV.y)*near;spec=.06;}
		if(stock==3){spec=.09;}
		perturb=tooth.xyy*.094*near;
		rough=clamp(rough+fibre,.39,.91);
		if(stock==14 || stock==11)illumination=base*vec3(.66,.31,.14);
	}
	vec3 bump=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*perturb;
	NORMAL=normalize(NORMAL+bump-NORMAL*dot(NORMAL,bump));
	ALBEDO=base;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=spec;
	AO=clamp(ao,.05,1.);
	AO_LIGHT_AFFECT=.72;
	EMISSION=max(illumination,vec3(.0));
}
