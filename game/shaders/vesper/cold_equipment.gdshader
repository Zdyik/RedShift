shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"

// Shared by the outdoor coils and refrigerated displays. Coordinates are
// measured in the casing, before block rotation and floating-origin shifts.
uniform sampler2D juice : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool condenser=false;
varying vec3 point;
varying vec3 local_n;
varying vec3 pigment;
varying flat vec2 finish;
varying flat int stock;
varying flat float seed;

void vertex(){
	stock=int(CUSTOM0.w*32.+.5);
	seed=hash12(mod(MODEL_MATRIX[3].xz,vec2(192.))+.398);
	point=VERTEX;
	if(stock==3){
		float a=seed*13.+TIME*(1.86+seed*3.6);
		mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		vec2 hub=vec2(-.123,.706);
		VERTEX.xy=hub+turn*(VERTEX.xy-hub);
		NORMAL.xy=turn*NORMAL.xy;
	}
	local_n=NORMAL;
	pigment=pow(COLOR.rgb,vec3(2.2));
	finish=CUSTOM0.xy;
}

// Fixed beads with a narrow top return and a hanging meniscus.
vec3 wet(vec2 uv,float macro){
	vec2 cell=floor(uv);
	float t=hash12(cell+.583);
	vec2 d=fract(uv)-.5+.687*(hash22(cell)-.5);
	d.y*=.57+.31*t;
	d/=.032+.105*t*t;
	float m=length(d);
	float body=(1.-smoothstep(.72,1.,m))*smoothstep(.36,.68,hash12(cell+2.1))*macro;
	vec2 hi=d-vec2(.28,.37);
	float glint=exp2(-12.*dot(hi,hi))+.5*exp2(-21.*abs(m-.79))*max(0.,-d.y);
	return vec3(d*body,glint*body);
}

void fragment(){
	vec3 n=normalize(local_n);
	vec3 eye=normalize(VIEW*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX));
	vec3 p=point;
	vec3 w=abs(n);
	vec2 st=w.z>max(w.x,w.y)?p.xy:(w.x>w.y?p.zy:p.xz);
	float px=length(fwidth(p))*.57;
	float near=1.-smoothstep(.004,.026,px);
	float macro=1.-smoothstep(.0008,.004,px);
	float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 base=pigment;
	float rough=finish.x;
	float metal=finish.y;
	float ao=1.;
	vec3 light_return=vec3(0.);
	vec2 slope=vec2(0.);
	vec2 plate=st+vec2(seed,.491);
	float pits=texture(scale_rough,plate*3.3).r;
	float grain=mix(.5,vnoise2(st*489.),near);
	float soil=texture(enamel,plate*vec2(4.9,2.3)).g;
	float streak=texture(scale_rough,plate*vec2(13.7,.69)).r;
	vec3 drops=vec3(0.);
	if(stock==5 || stock==9){
		// Project the ray onto the single sheet of glass in front of
		// both racks. Reflections move across labels, not with each can.
		vec2 glass=p.xy+eye.xy*((1.023-p.z)/max(.08,eye.z));
		if(macro>0.)drops=wet(glass*61.,macro)+wet(glass*119.,macro)*.61;
		float h=mod(p.y-.816,.281);
		float warm=exp2(-13.*abs(.218-h));
		vec3 bounce=vec3(1.,.54,.21)*warm;
		float side=smoothstep(-.13,.92,n.z-.53*n.x);
		vec3 ray=reflect(-eye,n);
		float glint=exp2(-15.*abs(ray.x-.29))*max(0.,ray.z)*(.17+.46*warm+.18*grain);
		vec2 q=glass-vec2(-.18,1.07);
		float rim=smoothstep(.88,1.,max(abs(q.x)/.465,abs(q.y)/.298));
		float mist=texture(scale_rough,glass*vec2(2.23,.76)).r;
		float bars=exp2(-53.*abs(q.x+eye.x*.42+.24*q.y-.21));
		if(stock==5){
			base=texture(juice,UV).rgb;
			base*=.49+.36*side;
			light_return+=base*(.055+.236*side+bounce*.62)*(.7+.48*grain);
			ao=(.16+.84*smoothstep(.011,.061,h))*(.49+.51*side);
			light_return+=vec3(.53,.25,.09)*exp2(-26.*abs(ray.y-.52));
		}else{
			float trim=smoothstep(.958,1.013,p.z);
			float crease=exp2(-36.*abs(p.y-.8-.281*step(1.,p.y)));
			float label=mod(p.x+.63,.15)-.075;
			float halo=exp2(-63.*abs(label))*crease;
			light_return+=base*(.023+.061*side+bounce*.24)+vec3(.312,.132,.044)*halo;
			light_return+=vec3(.182,.125,.062)*smoothstep(.48,.95,n.y)*(.28+.72*side);
			ao=.31+.44*trim+.16*max(0.,n.y);
			base*=.42+.36*grain+.13*streak;
			slope+=texture(scale_normal,st*6.).rg*.07-.035;
		}
		light_return+=vec3(.019,.033,.053)*(.23+bars*2.2+mist*.33+rim*1.6);
		light_return+=vec3(1.,.81,.52)*(glint*.29+warm*.026+rim*.035);
		rough+=.067*(mist-.43);
	}else if(stock==12){
		float core=pow(max(.0,n.z),2.);
		float lens=exp2(-13.*distance(n.xy,vec2(-.27,.43)));
		light_return+=vec3(1.,.31,.031)*(.095+.86*core+.23*grain);
		light_return+=vec3(1.,.76,.34)*lens*1.88;
		base*=.31+.27*core;
	}else if(stock==7 || stock==6 || stock==8){
		vec2 rel=UV/max(abs(UV2),vec2(.001));
		float radius=dot(rel,rel);
		if(stock==8){
			vec2 d=(p.xy-vec2(.463,1.228))*vec2(36.,97.);
			light_return+=vec3(.021,.832,.785)*(.012+.92*exp2(-dot(d,d)))*(.56+.73*grain);
			light_return+=vec3(.08,.134,.16)*exp2(-4.*abs(d.y-.83+eye.y))*(.54+.45*pits);
			slope+=texture(scale_normal,st*3.).rg*.12-.06;
		}else if(stock==6){
			light_return+=vec3(1.,.28,.028)*(.095+1.03*exp2(-1.61*radius)+.21*grain);
			light_return+=vec3(1.,.68,.165)*exp2(-11.*distance(rel,vec2(-.23,.34)));
		}else{
			light_return+=vec3(1.,.56,.18)*2.51*(.79+.21*cos(p.x*272.));
		}
	}else if(stock==3 || stock==10){
		base*=.61+.41*grain;
		ao=stock==3?.56+.13*UV.x:.27;
		if(stock==3)ao*=.41+.59*smoothstep(.08,.35,UV.x)*(1.-.64*smoothstep(.69,1.,UV.x));
		light_return+=base*(.123+.18*max(.0,n.y)+.11*max(.0,-n.x));
		if(stock==10)base*=.62+.32*cos(p.y*316.);
	}else if(stock==4){
		float seam=fract(UV.y*22.-UV.x);
		float ridge=exp2(-13.*seam);
		float tear=smoothstep(.61,.75,vnoise2(vec2(UV.x*5.,UV.y*6.))-.14*grain);
		base=mix(base,vec3(.023,.02,.016),tear)*(.62+.54*grain-.39*ridge);
		slope.y+=ridge*.57;
		base*=.64+.21*streak+.19*soil;
		ao=.34+.48*smoothstep(-.37,.88,n.z-.46*n.x);
	}else if(stock==11){
		float glare=exp2(-12.*abs(reflect(-eye,n).y-.41));
		base*=.33+.37*grain+.31*soil;
		light_return+=vec3(.49,.292,.115)*glare;
		ao=.31+.65*smoothstep(-.31,.75,n.y+.52*n.z);
		slope+=texture(scale_normal,st*9.).rg*.19-.095;
	}else{
		if(macro>0.)drops=wet(plate*43.,macro);
		float lip=smoothstep(.05,.34,1.-max(w.z,max(w.x,w.y)));
		float hand=smoothstep(.964,1.02,p.z)*(1.-smoothstep(.28,.331,abs(p.y-1.072)));
		if(stock!=2){
			float grime=.35+.48*(1.-smoothstep(.13,.46,p.y));
			if(stock==1){
				// Rain collects on the lower return, below the cover
				// seam, around the cage mounts and at the two flare nuts.
				vec2 d=p.xy-vec2(-.123,.706);
				float edge=abs(length(d)-.446);
				float line=abs(abs(d.x)-.328+.008*(grain-.5));
				float toe=exp2(-47.*abs(p.y-.221));
				float bolt=exp2(-48.*line-6.*abs(d.y+.383))*step(d.y,-.31);
				float drain=exp2(-45.*abs(p.z-.554))*step(p.y,.335)*w.x;
				float tarnish=clamp(.38*toe+.62*bolt+.59*drain+.81*exp2(-67.*edge),0.,1.);
				float stain=clamp((1.47-streak)*tarnish+.17*grain,0.,.92);
				base=mix(base,vec3(.114,.051,.026),stain);
				ao*=1.-.5*exp2(-43.*edge)*w.z;
				grime+=.49*tarnish;
				base*=.66+.28*streak+.17*soil;
				hand=0.;
			}
			worn_coat(plate,grime,near,lip,1.-streak,hand,.74,base,slope,rough,metal);
		}else{
			slope+=vec2(grain-.5,pits-.5)*.172;
		}
		base*=.32+.35*pits+.31*grain+.24*soil+.21*streak;
		if(condenser){
			float wall=smoothstep(.02,.93,p.z);
			float underneath=smoothstep(.09,.41,p.y);
			float facing=smoothstep(-.74,.91,n.y+.59*n.z-.26*n.x);
			ao*=(.31+.53*wall)*(.61+.39*underneath)*(.47+.53*facing);
			float stain=exp2(-36.*abs(abs(p.x+.123)-.319))*step(p.y,.391);
			base=mix(base,vec3(.163,.052,.012),stain*(1.-streak));
			light_return+=base*vec3(.07,.346,.455)*exp2(-5.7*abs(p.y-.063))*wall;
			if(stock==1)base*=.83+.19*grain-.26*exp2(-36.*abs(p.y-1.191));
		}else{
			float facing=smoothstep(-.74,.91,n.y+.28*n.z-.59*n.x);
			ao*=.42+.32*facing;
			ao*=.47+.53*smoothstep(.87,1.035,p.z);
			vec2 d=(p.xy-vec2(.417,1.061))*vec2(17.,19.);
			light_return+=vec3(.124,.047,.009)*exp2(-dot(d,d));
		}
		slope+=near*.084*(texture(scale_normal,st*5.26).rg-.5);
	}
	slope+=drops.xy*.86;
	vec3 perturb=w.z>max(w.x,w.y)?vec3(slope,0.):(w.x>w.y?vec3(0.,slope.yx):vec3(slope.x,0.,slope.y));
	vec3 bump=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*perturb;
	NORMAL=normalize(NORMAL+bump-NORMAL*dot(NORMAL,bump));
	vec3 reflected=reflect(-eye,normalize(n+perturb));
	float sky=.47+.53*smoothstep(-.43,.82,n.y+.51*n.z-.39*n.x);
	float ribbon=exp2(-13.*abs(reflected.y-.28))*smoothstep(-.51,.48,reflected.z);
	light_return+=base*vec3(.147,.177,.219)*sky;
	light_return+=vec3(.19,.245,.31)*(ribbon*metal*(1.-rough)+fres*.19+drops.z*2.12);
	light_return+=vec3(.357,.208,.098)*exp2(-24.*abs(reflected.x+.56))*metal*max(.0,reflected.z);
	ALBEDO=base*ao;
	ROUGHNESS=clamp(rough+.146*(pits-.52)-length(drops.xy)*.3,.14,.88);
	METALLIC=metal;
	EMISSION=light_return*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.73;
}
