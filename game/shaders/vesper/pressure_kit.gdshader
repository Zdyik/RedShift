shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"

// The casting crosses all three projection axes. Blend the photographs
// in object space so a chipped spot on a spoke runs round the back.
uniform bool cold=false;
uniform sampler2D iron : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 point;
varying vec3 normal_local;
varying vec3 tint;
varying flat vec2 finish;
varying flat int stock;
varying flat float batch_seed;
void vertex(){
	point=VERTEX;
	normal_local=NORMAL;
	tint=pow(COLOR.rgb,vec3(2.2));
	finish=CUSTOM0.xy;
	stock=int(CUSTOM0.w*32.+.5);
	batch_seed=hash12(mod(MODEL_MATRIX[3].xz,vec2(192.))+.74);
}

vec3 sample_plate(sampler2D plate,vec3 p,vec3 w){
	return texture(plate,p.zy).rgb*w.x+texture(plate,p.xz).rgb*w.y+texture(plate,p.xy).rgb*w.z;
}

float line_mask(float dist,float width,float px){
	return 1.-smoothstep(max(.0,width-px),width+px,abs(dist));
}

// Glazed instruments. Analytic fine and coarse scales sit under the
// rolled bezel; the shaded paper is separate from the moving reflection.
vec3 dial(vec2 uv,float px,bool second,float tooth,float fog){
	float r=length(uv);
	float a=atan(uv.x,uv.y);
	float sweep=2.24;
	float pitch=sweep*.02;
	float aa=max(.001,px);
	float angle_aa=aa/max(.22,r);
	float valid=1.-smoothstep(sweep,sweep+angle_aa,abs(a));
	vec3 paper=mix(vec3(.59,.507,.319),vec3(.78,.69,.477),tooth);
	paper*=1.-.57*smoothstep(.64,.9,r+.092*fog);
	paper*=1.-.37*smoothstep(.27,.86,fog);
	float band=valid*line_mask(r-.688,.005,aa);
	float warning=line_mask(a-1.636,.418,angle_aa)*line_mask(r-.741,.049,aa);
	paper=mix(paper,vec3(.308,.031,.014),.79*warning);
	float small=abs(mod(a+pitch*.5,pitch)-pitch*.5);
	float big=abs(mod(a+pitch*2.5,pitch*5.)-pitch*2.5);
	float m=line_mask(small,.004,angle_aa)*line_mask(r-.735,.046,aa);
	float major=line_mask(big,.006,angle_aa)*line_mask(r-.753,.068,aa);
	float inside=line_mask(abs(mod(a+pitch,2.*pitch)-pitch),.005,angle_aa)*line_mask(r-.632,.032,aa);
	float sharp=1.-smoothstep(.012,.045,aa);
	paper=mix(paper,vec3(.022,.014,.008),.89*max(band,valid*sharp*max(major,max(m,inside))));
	float reading=second?(cold?.48:1.16):(cold?-.89:.883);
	vec2 dir=vec2(sin(reading),cos(reading));
	float h=dot(dir,uv);
	float offset=dot(vec2(-dir.y,dir.x),uv);
	float needle=line_mask(offset,.022-.017*clamp(h/.672,.0,1.),aa)*line_mask(h-.145,.473,aa);
	float weight=1.-smoothstep(.054-aa,.056+aa,length(uv+.312*dir));
	paper*=1.-.32*line_mask(offset-.019,.026,aa)*line_mask(h-.145,.46,aa);
	paper=mix(paper,vec3(.013,.011,.009),max(weight,needle));
	return paper;
}

void fragment(){
	vec3 p=point;
	vec3 n=normalize(normal_local);
	vec3 weights=tri_w(n,4.);
	float px=max(.00002,length(fwidth(p))*.61);
	float near=1.-smoothstep(.0035,.025,px);
	float macro=1.-smoothstep(.0008,.0034,px);
	float fres=pow(1.-max(.0,dot(VIEW,NORMAL)),3.);
	float foot=1.-smoothstep(.134,.55,p.y);
	float shadow=clamp(UV2.x,.0,1.);
	float ambient=pow(shadow,.79);
	float shade=mix(.293,1.,shadow);
	vec3 base=tint;
	float rough=finish.x;
	float metal=finish.y;
	vec3 energy=vec3(.0);
	vec3 perturb=vec3(.0);
	vec3 q=p*vec3(2.67,2.36,2.71)+vec3(.39,.17,.88)+batch_seed;
	if(stock==13)q.z+=p.y*1.38;
	vec3 plate=sample_plate(enamel,q,weights);
	vec2 st=(weights.z>.46?p.xy:(weights.x>weights.y?p.zy:p.xz));
	vec3 grit=texture(iron,st*vec2(1.19,1.37)+vec2(batch_seed,.33)).rgb;
	float scale=dot(vec3(texture(scale_rough,q.zy).r,texture(scale_rough,q.xz).r,texture(scale_rough,q.xy).r),weights);
	float crust=1.-smoothstep(.021,.186,plate.g);
	float pits=clamp(.42+1.74*(scale-.61),.0,1.);
	float cast=.5;
	float grain=.5;
	float water=.0;
	vec3 local_eye=VIEW*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	if(near>.0){
		cast=vnoise3(q*4.1);
		grain=vnoise3(p*267.);
		vec3 scab=texture(scale_normal,q.zy).rgb*weights.x+texture(scale_normal,q.xz).rgb*weights.y+texture(scale_normal,q.xy).rgb*weights.z;
		vec2 slope=(scab.rg-.5)*2.;
		perturb=weights.x*vec3(0.,slope.y,slope.x)+weights.y*vec3(slope.x,0.,slope.y)+weights.z*vec3(slope,.0);
		// Sparse beads sit on the upper and forward faces. A steep,
		// narrow return round their rims picks up the street light.
		if(macro>.0 && stock!=11){
			vec2 uv=st*42.+batch_seed;
			vec2 cell=floor(uv);
			vec2 d=fract(uv)-.5-.593*(hash22(cell)-.5);
			float seed=hash12(cell+3.581);
			d.y*=.61+.36*seed;
			d.x+=d.y*d.y*.39;
			d/=.037+.097*seed;
			float distance=length(d);
			water=(1.-smoothstep(.75,1.05,distance))*smoothstep(.46,.842,hash12(cell+.431))*macro;
			vec2 tilted=d*water*1.3;
			perturb+=weights.z*vec3(tilted,.0)+weights.x*vec3(.0,tilted.yx)+weights.y*vec3(tilted.x,.0,tilted.y);
			float glint=exp2(-22.*dot(d-vec2(.31,.46),d-vec2(.31,.46)));
			energy+=vec3(.39,.437,.46)*water*(glint+.2*line_mask(distance,.76,.12)*max(.0,-d.y));
		}
	}
	if(stock==16){
		vec3 reflected=reflect(-local_eye,n);
		float ribbon=exp2(-17.*abs(reflected.y-.26));
		energy=vec3(.03,.048,.059)+vec3(.165,.249,.33)*fres+vec3(.93,.78,.59)*ribbon;
		energy+=vec3(.36,.41,.42)*smoothstep(.54,.94,-n.y);
		perturb*=.023;
		base=vec3(.006);
	}else if(stock==9 || stock==10){
		bool second=stock==10;
		vec2 xy=(p.xy-(second?vec2(-.214,2.462):vec2(-.611,2.487)))/(second?.135:.164);
		base=dial(xy,px/(second?.135:.164),second,grain,crust*cast)*.43;
		vec2 glass=xy+local_eye.xy*.9;
		float pane=line_mask(glass.y+.24*glass.x-.485,.124,.036)*line_mask(glass.x+.23,.37,.037);
		float bar=line_mask(mod(glass.x,.196)-.098,.009,.014);
		energy+=vec3(.35,.488,.58)*pane*(1.-.73*bar)*(.48+.35*scale);
		energy+=base*.052;
		rough=.258+.137*crust;
		metal=.026;
		perturb*=.087;
	}else if(stock==11){
		vec3 rel=p-vec3(.0,3.02,.523);
		float a=atan(rel.x,rel.z);
		float flute=.5+.5*cos(a*64.);
		float core=exp2(-length(vec2(1.-max(.0,dot(NORMAL,VIEW)),rel.y-.037)*vec2(14.,23.)));
		float rim=pow(max(.0,dot(VIEW,NORMAL)),1.56);
		float wave=1.-smoothstep(.001,.006,px);
		float glow=(.182+.40*rim+1.35*core)*(.56+.52*wave*flute)*(.79+.34*grain-.24*crust);
		glow*=1.-.57*smoothstep(.117,.17,rel.y);
		vec3 hot=cold?vec3(.114,.745,1.12):vec3(1.22,.428,.085);
		energy=hot*glow+vec3(.75,.58,.27)*core;
		base=vec3(.0001);
		rough=.74;
		perturb*=.014;
		shade=1.;
	}else{
		// Worn through the paint at the convex hand grip. Rust grows in
		// deep chips, where the adjacent polished areas no longer oxidise.
		float polish=.0;
		float age=.12+.49*cast+.29*foot+.31*(1.-ambient);
		if(stock==8){
			vec3 h=p-vec3(-1.185,1.482,.742);
			float grasp=smoothstep(.178,.228,length(h.xy));
			polish=grasp*(.32+.68*cast);
			float edge=smoothstep(.192,.233,length(h.xy))+.66*smoothstep(.027,.036,h.z);
			float loss=.407*crust+.233*cast+.076*pits+.124*grain+.184*edge+.064*(1.-shadow);
			float bare=smoothstep(.688,.767,loss)*near;
			vec3 exposed=mix(vec3(.109,.048,.024),vec3(.405,.37,.291),smoothstep(.248,.67,polish));
			base=mix(base*vec3(.72,1.51,1.44)+.009,exposed,bare);
			base*=.75+.38*grain+.19*scale;
			metal=mix(.136,.778,bare);
			rough=.344-.084*polish+.038*bare;
			age*=.58;
		}else if(stock==12){
			// Pipe shadows fall onto the enamel return. Thin rust trails
			// start at screw holes, spreading as they descend.
			float pipe=min(abs(p.x+1.185),1.46*min(abs(p.x+.813),abs(p.x-1.197)));
			float halo=.63*exp2(-25.*pipe*pipe);
			float duct=length(max(abs(vec2(p.x-.18,min(abs(p.y-1.31),abs(p.y-4.17))))-vec2(.51,.53),vec2(0.)));
			shade*=1.-max(halo,.74*exp2(-14.*duct));
			float anchor=abs(p.x)-1.519+.009*(cast-.5);
			float marks=0.;
			for(int i=0;i<4;i++){
				float dy=(i==0?.262:(i==1?1.772:(i==2?2.825:4.703)))-p.y;
				marks+=exp2(-5.2*abs(dy)-93.*abs(anchor))*smoothstep(-.021,.025,dy);
			}
			base=mix(base,vec3(.166,.057,.014)*(.58+.55*scale),marks*.77);
			base*=.71+.36*cast;
			age*=.61;
		}else if(stock==13){
			shade*=smoothstep(.267,.355,p.z)*.73+.26;
			age*=.61;
		}else if(stock==7){
			base*=.54+.61*scale;
			age*=.07;
		}else if(stock==15){
			float thread=sin(UV.y*1750.-UV.x*52.);
			base*=.685+.33*thread*macro;
			rough+=.07*thread;
		}
		float oxidation=smoothstep(.678,.911,.535*crust+.59*age+.12*grain+.091*pits)*near;
		vec3 oxide=vec3(.058,.027,.014)+plate*vec3(.36,.195,.082)+grit*.158;
		if(stock==3 || stock==5){
			float salt=smoothstep(.46,.75,cast+.34*foot-.16*grain);
			oxide=mix(oxide,vec3(.047,.155,.132)*(.61+.86*scale),salt);
		}
		base=mix(base,oxide,oxidation);
		metal*=1.-.71*oxidation;
		rough+=.171*oxidation+.18*(pits-.5);
		perturb*=near*(.326+.34*oxidation+.127*crust);
		base*=.42+.431*scale+.321*grain+min(.279,1.68*grit.g);
		base*=1.-.65*foot*(.49+.51*cast);
		energy+=vec3(.032,.055,.067)*fres*(.33+metal);
		// Broad return from the opposite refrigerated loading bay. Keep
		// cast metal visible on the dark side without clipping the lamp.
		vec3 reflected=reflect(-local_eye,normalize(n+perturb));
		float rake=smoothstep(-.44,.52,reflected.z-.32*reflected.x);
		float shine=exp2(-13.*abs(reflected.y-.19))*rake;
		float lightwell=.4+.6*smoothstep(-.66,.23,n.z+n.y*.46);
		float sky=.26+.74*smoothstep(-.39,.81,n.y+.366*n.z-.492*n.x);
		float form=mix(.312,1.,rake)*lightwell*sky*ambient*(.57+.29*grain+.48*scale);
		energy+=(base*vec3(.136,.156,.195)+vec3(.015,.018,.024)*metal)*form;
		energy+=vec3(.154,.198,.232)*shine*clamp(.59-rough,.0,1.)*(.26+metal+water);
		float source=length(p-vec3(0.,3.02,.67));
		float mask=mix(.008,1.,smoothstep(.2,.87,source));
		base*=mask;
		metal*=smoothstep(.1,.33,source);
	}
	// The local photometric lamp is an unshadowed point light. Block its
	// direct component at joints with the precomputed finite-source term.
	float lit=stock==11?1.:mix(.328,.891,UV2.y);
	rough=mix(rough,.14,water);
	vec3 bump=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*perturb;
	NORMAL=normalize(NORMAL+bump-NORMAL*dot(NORMAL,bump));
	ALBEDO=base*shade;
	ROUGHNESS=clamp(rough,.132,.86);
	METALLIC=metal;
	SPECULAR=stock==11?.0:.36*smoothstep(.15,.44,length(p-vec3(.0,3.02,.67)));
	AO=shade*lit;
	AO_LIGHT_AFFECT=.81;
	EMISSION=energy*shade;
}
