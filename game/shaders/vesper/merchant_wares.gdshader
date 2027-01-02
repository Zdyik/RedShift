shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"

uniform sampler2D walnut : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leather : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 local_n;
varying vec3 dye;
varying flat int stock;
varying flat vec2 finish;
varying flat float seed;

void vertex(){
	p=VERTEX;
	local_n=NORMAL;
	dye=pow(COLOR.rgb,vec3(2.2));
	stock=int(CUSTOM0.w*32.+.5);
	finish=CUSTOM0.xy;
	seed=hash12(mod(MODEL_MATRIX[3].xz,vec2(192.))+.712);
}
float stroke(float x,float w,float px){
	return 1.-smoothstep(max(.0,w-px),w+px,abs(x));
}

// Shade the iris some distance behind the convex cover glass. Field
// windows are reflected on the cover and their ghost on a second surface.
vec3 objective(vec2 coord,vec3 eye,vec3 ray,float px){
	vec2 q=coord/.065+eye.xy*.24;
	float rad=length(q);
	float a=atan(q.y,q.x);
	float aa=px/.065;
	float slot=a*1.27324+rad*1.89;
	float gap=abs(fract(slot)-.5);
	float opening=.271+.012*cos(8.*a);
	float mask=smoothstep(opening-aa,opening+aa,rad);
	float vein=stroke(gap,.013,aa*2.);
	float blade=mask*(.036+.017*cos(a-1.6)+.013*fract(slot))*(1.-.79*vein);
	vec3 col=vec3(.86,1.,.9)*blade;
	col*=1.-smoothstep(.38,.83,rad);
	float radius=length(coord/.065);
	float stack=stroke(radius-.811,.01,aa)+.5*stroke(radius-.87,.014,aa);
	col+=vec3(.042,.047,.041)*stack;
	vec2 sheet=ray.xy*.84+coord*5.;
	sheet.y+=.32*sheet.x*sheet.x-.114*sheet.x;
	float panes=exp2(-36.*abs(sheet.y-.172))*smoothstep(-.6,-.17,sheet.x)*(1.-smoothstep(.08,.32,sheet.x));
	panes+=.43*stroke(sheet.y-.26,.066,.068+aa)*stroke(sheet.x+.172,.25,.06+aa);
	float frame=stroke(fract(sheet.x*10.9)-.5,.12,aa*6.);
	float ghosts=exp2(-26.*abs(length(sheet-vec2(.36,.26))-.53));
	float fill=exp2(-9.*abs(sheet.x+.49))*.087;
	col*=.46;
	col+=vec3(.029,.058,.043)*exp2(-86.*abs(rad-.33))*(.62+.36*sin(a*2.));
	col+=vec3(.013,.011,.006)*stroke(abs(fract(a*1.27324+rad*1.89)-.5),.021,aa)*mask;
	vec3 film=mix(vec3(.26,.13,.38),vec3(.09,.38,.31),.5+.48*cos(radius*4.4+eye.x));
	col+=film*(fill+.083*ghosts+.023+.043*smoothstep(.36,.74,radius));
	col+=mix(vec3(.12,.26,.39),vec3(.76,.42,.16),smoothstep(-.2,.17,sheet.x))*panes*(1.-.88*frame)*.54;
	col+=vec3(.28,.17,.06)*exp2(-64.*length(sheet+vec2(-.18,.29)));
	return col*(1.-.84*smoothstep(.89,1.,radius));
}

void fragment(){
	vec3 n=normalize(local_n);
	vec3 w=tri_w(n,3.);
	vec2 st=w.y>.5?p.xz:(w.x>.5?p.zy:p.xy);
	float px=max(.000035,.61*length(fwidth(p)));
	float detail=1.-smoothstep(.0015,.005,px);
	float close=1.-smoothstep(.006,.026,px);
	vec3 eye=normalize(VIEW*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX));
	vec3 ray=reflect(-eye,n);
	float fres=pow(1.-clamp(dot(eye,n),.0,1.),3.);
	vec2 q=st*vec2(2.34,2.71)+seed;
	float rough=finish.x;
	float metal=finish.y;
	float spec=.29;
	vec3 base=dye;
	vec3 light=vec3(0.);
	vec2 slope=vec2(0.);
	float dust=texture(scale_rough,q).r;
	vec2 grit=texture(scale_normal,q).rg*2.-1.;
	float score=texture(scrapes,q*1.62).r;
	float age=clamp(2.18*(dust-.44),.0,1.);
	float key=exp2(-17.*abs(ray.y+.27*ray.x-.38));
	float sill=fract((p.y-.709)/.641)*.641;
	float shelf=smoothstep(.007,.119,sill);
	float contact=mix(.48,1.,shelf);
	float occlusion=1.;
	if(stock==5){
		base=vec3(.003,.006,.008);
		light=objective(p.xy-UV2,eye,ray,px);
		spec=.071;
		metal=.04;
		rough=.176;
	}else if(stock==2){
		vec2 uv=st*vec2(1.46,1.29)+seed;
		bool backing=p.z<.135 && p.y>.65;
		if(backing)uv=uv.yx+vec2(.0,floor(p.x*3.9+.5)*.29);
		vec3 patina=texture(walnut,uv).rgb;
		base=mix(patina,dye,.105)*(.34+.64*dust)*(backing?.58:1.);
		rough=.49+.14*age-.069*score;
		slope=grit*.044;
		occlusion=backing?.38+.42*smoothstep(.0,.19,min(sill,.641-sill)):contact;
		if(p.y<.629)occlusion=.8;
		light+=base*vec3(.14,.095,.038)*occlusion;
	}else if(stock==3 || stock==8 || stock==15){
		vec3 grain=texture(leather,st*vec2(6.,6.2)+seed).rgb;
		float fibres=stock==8?.22*cos(UV.x*1700.+UV.y*1250.)*detail:.0;
		float folds=stock==3?.092*(grain.r*6.-.25)*detail:.0;
		base*=.18+7.68*grain.r+.4*age+fibres+folds;
		rough=clamp(rough-.82*grain.r-.11*age+folds,.28,.87);
		slope+=grit*.19+vec2(folds,.0);
		if(stock==3){base+=vec3(.019,.013,.008)*smoothstep(.06,.18,grain.r);slope+=vec2(grain.r-.061,grain.g-.036)*.7;}
		occlusion=stock==15?.67:contact;
		light+=base*(.11+.25*fres)+vec3(.009)*key;
	}else if(stock==6){
		// Woven loudspeaker cloth and cup vents. Suppress the weave before aliasing.
		vec2 wire=sin((st+vec2(.09*st.y,0.))*vec2(1467.,1897.));
		float cloth=.59+.34*wire.y+.38*wire.x;
		base*=mix(.58,cloth,detail)*(.36+.71*dust);
		slope+=wire*.17*detail;
		rough=.48;
	}else if(stock==7){
		float mark=stroke(fract(UV.x*178.)-.5,.061,px*146.)*stroke(UV.y-.004,.006,px);
		float needle=stroke(UV.x+.029,.001,px);
		light=mix(vec3(.49,.193,.035),vec3(.28,.026,.003),needle);
		light*=1.-mark*.86*detail;
		base*=.31;
	}else if(stock==14){
		light=vec3(.007,.013,.016)+vec3(.19,.32,.37)*exp2(-19.*abs(ray.x+.37));
		light+=vec3(.079,.038,.013)*exp2(-74.*abs(ray.y-.2));
	}else if(stock==16 || stock==22){
		float height=(p.y-UV2.x)/UV2.y;
		float lime=(1.-smoothstep(.0,.36,height))+.31*smoothstep(.81,.92,height);
		float calc=smoothstep(.5,.73,.44*age+.36*lime+.38*vnoise3(p*172.)+.28*score);
		base*=.42+.45*age+.22*score;
		base*=.62+.65*vnoise3(p*89.);
		base=mix(base,vec3(.29,.254,.183)*(.63+.49*dust),calc*.84);
		slope=grit*(.14+.25*calc);
		rough+=.14*calc;
		occlusion=.52+.42*smoothstep(.0,.22,height);
		if(stock==22)light+=vec3(.11,.082,.036)*key*(.29+.71*age);
	}else if(stock==17){
		base=texture(soil,p.xz*3.06+seed).rgb;
		occlusion=.58;
		slope=grit*.27;
	}else if(stock==18 || stock==19){
		bool petal=stock==19;
		float t=UV.y;
		float v=UV.x;
		float mid=abs(v);
		float varg=UV2.x;
		float alabaster=vnoise3(p*vec3(174.,186.,192.));
		float aa=max(.002,length(fwidth(UV))*.67);
		float line=t*6.1-.43*mid-.19*mid*mid+varg;
		float veins=stroke(fract(line)-.5,.029,aa*3.6);
		float spine=stroke(v,.031,aa);
		float pale=spine*.67+veins*.31*(1.-smoothstep(.67,1.,mid));
		if(petal){
			float radial=fract(v*7.+.33*sin(t*6.+varg)+.46*alabaster);
			float threads=stroke(radial-.5,.046,aa*4.);
			float throat=1.-smoothstep(.08,.61,t);
			float speck=smoothstep(.56,.74,alabaster)*(.19+.81*throat);
			base=mix(dye,dye*vec3(.74,.19,.36),.76*throat+.2*threads);
			base*=.36+.27*alabaster-.27*speck-.058*threads;
			base=mix(base,vec3(.35,.176,.213),.39*smoothstep(.82,1.,mid));
			rough=.59;
			spec=.13;
			light=base*vec3(.22,.16,.19)*(.58+.67*fres);
		}else{
			float bead=smoothstep(.66,.79,alabaster);
			base*=.45+.55*alabaster+.17*sin(t*17.+varg);
			base=mix(base,vec3(.138,.249,.093),pale*.61*close);
			base*=.48+.52*smoothstep(.0,.52,t);
			slope=vec2(.06*veins*sign(v),.082*alabaster)+grit*.062;
			light=key*vec3(.102,.166,.11)*(.11+.75*bead);
			light+=base*(.15+fres*.27);
			rough=.42-.23*bead;
		}
		occlusion=.54+.46*smoothstep(.0,.65,t);
	}else if(stock==20 || stock==21){
		base*=.54+.57*dust;
		spec=.19;
	}else{
		float edge=.89*(1.-max(w.x,max(w.y,w.z)));
		bool pull=stock==10;
		bool boot=stock==13;
		bool frame=stock==11;
		float hand=pull?1.-smoothstep(.09,.28,abs(p.y-1.22)):.0;
		worn_coat(st+seed,.26+.34*seed,close,edge,boot?.48:.17,hand,frame?.55:(pull?.45:.136),base,slope,rough,metal);
		if(stock==4 || stock==9){
			float grooves=stock==4?cos(1473.*UV.x+1132.*UV.y)*cos(1473.*UV.x-1132.*UV.y):sin(UV.y*2541.);
			base*=.78+.21*grooves*detail;
			slope.x+=.14*grooves*detail;
		}
		if(boot || pull){
			float brush=texture(scrapes,st*vec2(.73,6.83)).r;
			base*=.49+.65*age+.26*brush;
			float scratches=texture(scrapes,st*vec2(.94,2.417)+vec2(.712,seed)).r;
			base=mix(base,vec3(.27,.245,.216),.44*scratches);
			rough+=.073*scratches;
			if(boot && w.z>.72){
				float grime=1.-smoothstep(.04,.285,p.y);
				float scuff=texture(scrapes,p.xy*vec2(1.27,3.9)+.3).r;
				base*=.65+.49*age-.21*grime;
				base+=vec3(.097,.083,.067)*scuff;
				slope+=.117*grit*grime;
			}
			rough+=.13*(age-.49)+.05*brush;
			slope+=grit*.047;
			occlusion=mix(.42,1.,smoothstep(.005,.091,p.y));
		}else if(!frame){
			base*=.48+.46*age;
			if(stock==9)base*=.48;
			if(stock==4)base*=.9+.19*age;
			float rolled=sin(1478.*p.y+age*.82)*detail;
			rough+=.048*rolled;
			occlusion=contact;
		}
		float sky=smoothstep(-.45,.78,n.y+.42*n.z);
		float glint=exp2(-16.*abs(ray.x-.41));
		light+=base*(.052+.183*sky)*metal;
		light+=vec3(.183,.207,.259)*(key*.58+glint*.42)*metal*(.54+.46*age);
		light+=vec3(.164,.093,.048)*exp2(-11.*abs(ray.x+.73))*metal;
		spec=.197;
		light+=metal*(.061+.14*age)*vec3(.16,.092,.039)*(.17+.84*cos(6.*ray.y));
		if(!frame && !pull && !boot && stock!=9){
			float sweep=sin(7.*ray.y-2.*p.y+3.*ray.x);
			base*=.79+.18*sweep;
			light+=vec3(.079,.105,.128)*metal*smoothstep(.21,.94,sweep)*(.29+.71*age);
		}
	}
	vec3 offset=w.z*slope.xyy+w.x*slope.yxy+w.y*slope.xxy;
	vec3 bump=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*offset*close;
	NORMAL=normalize(NORMAL+bump-NORMAL*dot(NORMAL,bump));
	ALBEDO=base*mix(.59,1.,occlusion);
	AO=occlusion;
	AO_LIGHT_AFFECT=.82;
	ROUGHNESS=clamp(rough,.11,.94);
	METALLIC=metal;
	SPECULAR=spec;
	EMISSION=light*occlusion;
}
