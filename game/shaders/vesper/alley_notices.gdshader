shader_type spatial;
#include "res://shaders/vesper/street_cast.gdshaderinc"

// First three parts carry the actual printed sheets, in the same order
// as the old paste-up rack. RGB is linear light and W the first print.
instance uniform vec4 issue;
uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D pulp : hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 p;
varying vec3 axis;
varying vec3 ink;
varying flat int part;
varying flat vec2 finish;
varying flat float seed;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	ink=pow(COLOR.rgb,vec3(2.2));
	part=int(CUSTOM0.w*32.+.5);
	finish=CUSTOM0.xy;
	seed=hash12(mod(MODEL_MATRIX[3].xz,vec2(192.))+.672);
}

vec3 print_at(float id,vec2 uv){
	vec2 layout=vec2(3.,4.);
	vec2 cell=vec2(mod(id,3.),floor(mod(id,12.)/3.));
	vec2 dx=dFdx(uv), dy=dFdy(uv);
	vec2 size=vec2(textureSize(paper,0))/layout;
	float reach=max(length(dx*size),length(dy*size));
	float limit=min(1.,.08*min(size.x,size.y)/max(reach,.001));
	vec2 pad=(1.5+1.3*reach*limit)/size;
	return textureGrad(paper,(cell+clamp(uv,pad,1.-pad))/layout,dx*limit/layout,dy*limit/layout).rgb;
}

// Return the signed clearance to the rotated, curling corner. Old glue
// remains at the edge even where the printed face has lifted off it.
float corner(vec2 d,vec2 h,vec2 dir,float reach,float a){
	d=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*d;
	vec2 gap=h-abs(d);
	float bevel=dot((h-dir*d),vec2(.66,.75))-.68*reach;
	return min(bevel,min(gap.x,gap.y));
}

void fragment(){
	vec3 n=normalize(axis);
	vec3 eye=normalize(VIEW*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX));
	vec2 st=local_chart(p,n);
	float px=max(.00001,length(fwidth(p))*.52);
	float near=1.-smoothstep(.008,.036,px);
	float macro=1.-smoothstep(.0009,.0038,px);
	vec3 tint=mix(vec3(.83,.935,1.),issue.rgb,.67);
	float drop=2.58-p.y;
	float end=max(.0,abs(p.x)-1.78);
	float spill=1./(1.+drop*drop*1.42+end*end*5.71);
	vec3 bump=vec3(.0);
	vec3 energy=vec3(.0);
	vec3 base=ink;
	float rough=finish.x;
	float metal=finish.y;
	float ao=1.;
	float sx=abs(p.x)-3.6;
	float foot=1.-smoothstep(.11,.36,p.y);
	float grain=mix(.5,vnoise2(st*472.+seed),near);
	float mottling=texture(metal_r,st*vec2(2.31,1.749)+seed).r;
	float run=texture(scale_rough,st*vec2(5.38,.51)+seed).r;
	if(part>=1 && part<=4){
		bool wall=part==4;
		vec2 fibres=texture(pulp,p.xy*2.74+seed).rg*2.-1.;
		float crease=vnoise2(p.xy*vec2(31.,6.)+seed);
		float chips=texture(enamel,st*vec2(1.12,1.43)+seed).g;
		float abrasion=texture(scrapes,p.xy*vec2(1.01,1.61)).r;
		float broken=1.-smoothstep(.026,.173,chips);
		float spread=.003*grain+.01*mottling+.008*broken;
		float left=corner(p.xy-vec2(-1.78,1.24),vec2(.58,.29),vec2(1.,-1.),.18,.028);
		float right=corner(p.xy-vec2(1.43,.88),vec2(.66,.33),vec2(-1.,1.),.236,-.022);
		float main_gap=corner(p.xy-vec2(.0,1.68),vec2(1.4,.7),vec2(-1.,1.),.201,-.009);
		float edge=max(left,right);
		float stain=smoothstep(.47,.82,.43*crease+.64*run+.21*broken);
		vec3 fibre=vec3(.51,.421,.281)*(.59+.3*mottling+.54*grain);
		if(wall){
			edge=max(edge,main_gap);
			float worn=clamp(.21*grain+.53*mottling+.49*broken+.29*stain,0.,1.);
			// Scalloped fragments of older issues remain along the
			// margins. Use a crop from the existing print run throughout.
			vec2 tile=(p.xy+vec2(.24,.19))*vec2(.823,1.267);
			tile.y+=.048*p.x+.051*seed;
			tile.x+=.35*floor(tile.y)-.083*tile.y;
			float old=hash12(floor(tile)+seed);
			vec2 q=fract(tile);
			vec2 margin=min(q,1.-q);
			float damp=vnoise2(tile*vec2(3.2,2.7)+seed);
			float rip=min(margin.x,margin.y)-.022-.096*crease-.034*broken-.178*damp;
			float mask=smoothstep(.0,.009+px,rip)*smoothstep(.59,.77,worn+.18*old+.14*damp);
			vec3 scrap=print_at(issue.w+floor(2.+old*7.),vec2(.035+.88*q.x,.976-.51*q.y));
			base=mix(vec3(.049,.055,.039),fibre,.23+.36*broken+.19*grain);
			base=mix(base,mix(fibre,scrap,.72),mask*.77);
			base*=.42+.76*run+.26*crease+.29*damp;
			base*=1.-.38*exp2(-67.*abs(rip+.005))*mask;
			base=mix(base,vec3(.082,.101,.024),.61*stain*(.28+.72*foot));
			float lip=min(2.41-abs(p.x),1.13-abs(p.y-1.33));
			ao*=.46+.54*smoothstep(0.,.086,lip);
			bump.xy+=fibres*.66;
		}else{
			vec2 size=UV2.y*vec2(1.,.5);
			vec2 inset=min(UV,1.-UV)*size;
			float border=min(inset.x,inset.y);
			float torn=1.-smoothstep(.0,.004+px,border-spread+.009);
			float trim=1.-smoothstep(.017,.022+px,border+.26*spread);
			float seam=(UV.x-.5)*size.x+.003*(crease-.5);
			float fold=exp2(-218.*abs(seam))*near;
			float damp=stain*.165+.26*exp2(-9.*border);
			base=print_at(issue.w+float(part-1)*5.,UV);
			base=mix(base,fibre,max(trim,.36*fold+.34*abrasion));
			base=mix(base,fibre*(.65+grain+.41*UV2.x),max(UV2.x,torn));
			base*=clamp(.79+.24*grain+.18*mottling-damp,.31,1.21);
			bump.xy+=fibres*.37+vec2(sign(seam)*fold*.37,.12*crease);
			rough+=.13*grain-.33*damp;
			if(part!=1)edge=-1.;
			ao*=.57+.43*max(.0,n.z);
		}
		// Contact tightens at pasted edges. The loose corners throw a
		// wider shadow down the wet paper below them.
		float curl=length((p.xy-vec2(.936,1.066))*vec2(1.,1.13));
		float flap=part==3?.0:exp2(-6.*curl);
		ao*=1.-.57*exp2(-max(.0,-edge)*mix(162.,11.,flap))-.21*flap;
		bump*=near;
		energy+=base*tint*(.046+.378*spill)*(.77+.23*max(.0,n.y));
		energy+=rain_beads(p.xy*1.34,n,px,seed,bump,rough)*.41;
	}else if(part==5){
		// One luminous tube behind a fluted, weathered polycarbonate sleeve.
		float a=atan(p.y-2.58,p.z-.528);
		float flute=cos(a*68.);
		float lip=1.78-abs(p.x);
		float heel=1.-smoothstep(.0,.24,lip);
		float seal=1.-smoothstep(.001,.054,lip);
		float crust=clamp(.23+heel*.62+.41*grain+.31*mottling-.42*run,.0,1.);
		float hot=.51+.23*max(.0,n.z*.73-n.y)+.109*flute*near;
		float dust=crust*(.26+.61*heel);
		float seam=exp2(-143.*abs(mod(p.x+.63,.932)-.466));
		base=vec3(.117,.147,.121)*(1.-.7*dust);
		energy=mix(vec3(.74,.848,.739),issue.rgb,.55)*hot*(1.36-.45*heel)*(1.-dust);
		energy*=.79+.18*mottling+.11*grain-.24*seam;
		bump=vec3(.0,n.z,-n.y)*sin(a*68.)*.17*near;
		ao*=1.-.47*seal;
	}else if(part==7){
		// Hexagonal retroreflective sheeting. Cylindrical UV is measured
		// in metres along the post rather than projected over a flat box.
		vec2 cell=vec2(1.,1.732);
		vec2 a=mod(UV*156.,cell)-cell*.5;
		vec2 b=mod(UV*156.+cell*.5,cell)-cell*.5;
		vec2 q=abs(dot(a,a)<dot(b,b)?a:b);
		float rim=max(q.x,dot(q,vec2(.5,.866)));
		float cube=1.-smoothstep(.38,.49,rim);
		float retro=pow(max(.0,dot(n,eye)),7.);
		float border=1.-smoothstep(.013,.032,abs(p.y-1.011));
		base*=mix(.74,.25+.91*cube,macro)*(.65+.52*grain);
		energy+=base*(.091+.58*retro)*border*(.44+.87*run);
		ao=.49+.51*border;
	}else if(part==10){
		float flash=pow(1.-max(.0,dot(n,eye)),2.);
		base=vec3(.011,.014,.017);
		energy+=tint*(.019+.39*flash+.276*max(.0,-n.y));
	}else{
		float lip=smoothstep(.033,.32,1.-max(abs(n.x),max(abs(n.y),abs(n.z))));
		float joint=min(abs(p.y-.296),min(abs(p.y-1.38),abs(p.y-2.51)));
		float shade=.69*foot;
		float grip=.0;
		if(part==6){
			float strike=exp2(-14.*abs(p.y-.619-.22*sx));
			float scrape=texture(scrapes,p.xy*vec2(2.21,3.42)).r;
			float chipped=smoothstep(.51,.82,.55*run+.48*grain+.44*strike+.33*foot);
			base=mix(base,vec3(.225,.194,.152)*(.46+.54*mottling),clamp(.38*chipped*chipped+scrape,.0,.91)*near);
			shade+=.37*exp2(-56.*abs(p.y-.229));
			grip=.11*strike;
		}else if(part==8){
			shade+=.71*exp2(-59.*max(.0,joint-.038));
			shade+=.48*exp2(-24.*abs(sx))*max(.0,n.z)*exp2(-8.*abs(p.y-1.38));
			energy+=base*vec3(.632,.193,.037)*exp2(-9.*abs(p.y-1.011))*max(.0,n.z);
		}else if(part==9){
			float cover=exp2(-13.*abs(p.y-2.58))*exp2(-3.*end);
			energy+=base*tint*cover*(.36+.79*max(.0,-n.y));
			shade+=.31*run;
		}else if(part==13){
			shade+=.29*exp2(-9.*abs(sx));
		}
		cast_finish(p,n,st,seed,px,lip,min(1.,shade),grip,base,rough,metal,bump);
		if(part==6 || part==8){
			float chip=texture(enamel,st*vec2(1.36,2.87)+seed).g;
			float lift=smoothstep(.69,.883,.73*chip+.28*grain+.44*run+.18*foot);
			float score=abs(p.y-.714+.38*sx+.004*(grain-.5));
			float cut=(1.-smoothstep(.001,.004+px,score))*(1.-smoothstep(.048,.119,abs(sx+.026)));
			cut*=step(.7,n.z)*step(.61,p.z);
			base=mix(base,vec3(.181,.143,.108)*(.66+.47*mottling),max(lift,cut)*near);
			base*=.62+.32*run+.19*grain;
			rough*=.73;
			vec3 ray=reflect(-eye,normalize(n+bump*.34));
			energy+=vec3(.158,.19,.21)*exp2(-15.*abs(ray.x+.6))*max(.0,ray.z)*(.25+.61*grain);
		}
		if(part==0 || part==9){
			float grime=smoothstep(.45,.86,grain*.26+run*.37+mottling*.43);
			base*=.49+.38*grime;
			energy*=.41+.38*grime;
		}
		ao*=clamp(1.-.76*shade,.16,1.);
		energy+=wet_sheen(normalize(n+bump),eye,base,metal,rough);
		energy+=rain_beads(st,n,px,seed,bump,rough);
		energy+=base*tint*spill*.36;
	}
	vec3 offset=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*bump;
	NORMAL=normalize(NORMAL+offset-NORMAL*dot(NORMAL,offset));
	ALBEDO=base*ao;
	ROUGHNESS=clamp(rough,.138,.887);
	METALLIC=metal;
	EMISSION=energy*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.78;
}
