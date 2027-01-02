shader_type spatial;
#include "res://shaders/patina.gdshaderinc"
uniform sampler2D roller : source_color, filter_linear_mipmap,repeat_disable;
uniform sampler2D metal : filter_linear_mipmap, repeat_enable;
uniform sampler2D scale : source_color, filter_linear_mipmap,repeat_enable;
uniform sampler2D pores : hint_normal,filter_linear_mipmap,repeat_enable;
varying flat vec3 stock;
varying flat int part;
varying flat float bay;
varying vec3 p;
varying flat vec3 along;
varying flat vec3 up;

void vertex(){
	stock=CUSTOM0.xyz;
	part=int(CUSTOM0.w*32.+.5);
	along=normalize(MODELVIEW_MATRIX[0].xyz);
	up=normalize(MODELVIEW_MATRIX[1].xyz);
	vec3 pivot=MODEL_MATRIX[3].xyz-normalize(MODEL_MATRIX[2].xyz)*.075;
	vec2 anchor=mod(floor(pivot.xz*8.+.2),vec2(1536.));
	bay=fract(dot(anchor,vec2(.02734375,.11328125))+.71);
	p=VERTEX;
	if(part==1){
		float ding=distance(p.xy*vec2(1.,1.43),vec2(mix(-2.15,2.01,bay),.727));
		vec2 d=vec2(abs(p.x)-2.265,p.y-.44);
		float impact=1.-smoothstep(.023,.35,length(d*vec2(.99,1.97)));
		VERTEX.z-=smoothstep(.022,.042,p.z)*(.021*(1.-smoothstep(.034,.393,ding))+.019*impact);
		VERTEX.y+=.013*impact;
	}
}

void fragment(){
	float px=length(fwidth(p));
	float near=1.-smoothstep(.004,.026,px);
	vec2 m=p.xy+vec2(.17,.13)*p.z+vec2(.53*bay,bay);
	float grain=texture(metal,m*2.04).r;
	vec2 fines=texture(pores,m*1.42).rg-.5;
	vec3 ox=texture(scale,m*vec2(1.25,.86)).rgb;
	float barrier=abs(p.x);
	float low=1.-smoothstep(.06,.712,p.y);
	float recess=1.-smoothstep(.0,.117,2.82-barrier);
	float chip=clamp(.31*grain+.41*(1.-texture(metal,m*9.).r)+.28*smoothstep(.03,.224,ox.g),0.,1.);
	float rust=low*.52;
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	float shade=.0;
	float ridge=.0;
	float wet=0.;
	if(part==1){
		float id=floor(bay*9.);
		vec2 st=vec2(p.x/5.8+.5,1.-(p.y+.02)/4.1);
		vec3 sheet=patina_face(roller,id,st,px/4.1);
		float lap=1.-smoothstep(.003,.032,min(UV2.x,1.-UV2.x)*.22);
		float hit=length((p.xy-vec2(mix(-2.15,2.01,bay),.506))*vec2(1.,2.43));
		float ding=(1.-smoothstep(.02,.19,hit));
		ridge=smoothstep(.79,.92,UV2.x)-smoothstep(.935,.99,UV2.x);
		// Keep the residual rolled metal pattern at close range but give
		// the manufactured edges their own separate wear and light.
		base=sheet*(.73+.48*grain)+vec3(.049,.052,.041)*grain;
		base=mix(base,vec3(.38,.314,.245),ridge*chip*.21);
		rust+=.19*lap+.22*ding+.25*recess;
		fines.y+=1.45*ding*sin(hit*41.);
		shade=.74*lap+.58*recess;
		vec2 q=vec2(barrier-2.265,p.y-.44);
		float dint=length(q*vec2(.89,2.6));
		fines+=q*13.*sin(33.*dint)*(1.-smoothstep(.05,.199,dint));
		wet=.38+.38*ridge;
	}else if(part==2){
		base=vec3(.029,.033,.039)*(.64+grain);
		shade=.11+.29*(1.-smoothstep(.0,.027,p.y));
		wet=.57;
		rust=.0;
	}else if(part==3){
		rust+=.26*(1.-smoothstep(.074,.146,p.y));
		if(p.z>.053)rust*=.71;
		float drip=abs(abs(p.x)-.31-.875*clamp(round((abs(p.x)-.31)/.875),.0,2.));
		rust+=.24*exp2(-65.*drip)*step(p.y,.139);
		shade=.53*(1.-smoothstep(.0,.042,abs(.194-p.y)));
		wet=.61;
	}else if(part==4){
		rust+=.28*recess+.12*smoothstep(.027,.05,abs(barrier-2.847));
		shade=.36*(1.-smoothstep(.045,.083,p.y));
		wet=.64;
	}else{
		// Galvanised washers and hex heads retain bright spots while
		// the nearby unsealed plate develops a heavier bloom.
		rust*=.44;
	}
	float fleck=texture(metal,m*vec2(12.8,7.)).r;
	float scar=smoothstep(.457,.697,rust*(.12+chip*1.27)+.119*chip+.26*(fleck-.49));
	base=mix(base,ox*vec3(1.69,.76,.35)+vec3(.069,.024,.007),scar);
	float rivulet=texture(metal,m*vec2(4.83,.314)).r;
	float film=wet*smoothstep(.33,.74,rivulet);
	float ao=1.-clamp(.69*shade+.5*(1.-smoothstep(.0,.067,p.y)),.0,.92);
	// Pinned droplets, with the larger ones stretched downhill. Sample
	// the two sides of the crease independently of the low-res stock.
	vec2 cell=m*vec2(42.,28.);
	vec2 d=fract(cell)-.5;
	vec3 phase=fract(floor(cell).xyx*vec3(.1031,.1137,.1193));
	phase+=dot(phase,phase.yzx+19.19);
	phase=fract((phase.xxy+phase.yzz)*phase.zyx);
	d+=.41*(phase.xy-.5);
	float bead=(1.-smoothstep(.09,.18,length(d)))*smoothstep(.72,.96,phase.z)*near;
	float smear=texture(metal,m*vec2(13.2,.71)).r;
	vec2 tilt=(.42+.56*scar)*fines+vec2(.17*(smear-.51),.15*(fleck-.5))+4.32*bead*d;
	NORMAL=normalize(NORMAL+(along*tilt.x+up*tilt.y)*near);
	ALBEDO=base*(.61+.72*grain)*ao;
	ROUGHNESS=clamp(stock.x+.073*grain+.25*scar-.189*film-.48*bead,.085,.89);
	METALLIC=stock.y*(1.-.68*scar);
	AO=ao;
	AO_LIGHT_AFFECT=.72;
	// Colour returned from the overhead loading-bay strip and wet street.
	vec3 view=reflect(-VIEW,NORMAL);
	float gleam=pow(max(.0,dot(view,normalize(.48*along+.91*up))),7.);
	float beam=.28+.72*exp2(-2.24*pow(abs(dot(view,along)-.36)/.55,2.));
	vec3 edge=vec3(.67,.36,.111)*gleam*beam+vec3(.052,.117,.163)*max(.0,-dot(view,up));
	vec3 light=edge*(.14+.59*grain)*(.43+.36*film+.39*smear);
	if(part==4)light*=.51+.42*smoothstep(.0,.35,p.y);
	if(part==2)light+=vec3(.028,.034,.043)*(.38+.73*fleck)*smoothstep(.0,.038,p.y);
	vec3 glint=vec3(.86,.57,.287)*(1.-smoothstep(.0,.069,length(d-vec2(.022,.082))))*bead;
	EMISSION=(base*.14+light+glint+vec3(.047,.019,.003)*scar)*ao;
}
