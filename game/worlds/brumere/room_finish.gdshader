shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "doorway.gdshaderinc"
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D linen_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D parquet : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D parquet_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bindings : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D clock : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D prints : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
instance uniform float dye=.5;
varying vec3 point;
varying vec3 face;
varying flat int stock;
varying float stuffing;
varying flat float handedness;

void vertex(){
	point=VERTEX;
	handedness=sign(determinant(mat3(MODEL_MATRIX)));
	face=NORMAL;
	stock=int(CUSTOM0.y*16.+.5);
	stuffing=CUSTOM0.x;
}

vec3 print_page(vec2 index,vec2 uv){
	return texture(prints,(index+.018+.964*clamp(uv,vec2(0.),vec2(1.)))*.5).rgb;
}

// Blend the nap in the three planes so the weave wraps around the wings.
float velvet_pile(vec2 cloth){
	vec2 curl=texture(leather_n,cloth*.81).rg-.5;
	vec2 nap=cloth+curl*.022;
	float brushed=texture(deposits,nap*vec2(4.7,1.7)).r;
	float worn=texture(grit,nap*4.2).g;
	return .56*brushed+.47*worn;
}

void fragment(){
	vec2 p=local_chart(point,normalize(face));
	vec2 q=p*.94+COLOR.a*1.72;
	float grime=texture(deposits,q*.56).g;
	float pores=texture(grit,q*.68).g;
	vec3 c=pow(max(vec3(.001),COLOR.rgb),vec3(2.2));
	float rough=.63;
	float metal=0.;
	float low=1.-smoothstep(.01,.22,point.y);
	float edge=4.-max(abs(point.x),abs(point.z+4.));
	float skirting=1.-smoothstep(.12,.41,edge);
	vec3 glow=vec3(0.);
	if(stock==0){
		vec2 g=q.yx*vec2(.46,1.03);
		c*=clamp(vec3(.31)+texture(wood,g).rgb*vec3(2.7,3.8,4.6),vec3(.25),vec3(1.63));
		c*=vec3(.78+dye*.27,.853,.88);
		float scratches_mask=texture(scratches,q*1.62).r;
		rough=.118+.307*texture(wood_r,g).r+.146*grime+.061*scratches_mask;
		NORMAL=relief_normal(VERTEX,NORMAL,g,texture(wood_n,g).rg,.41);
	}else if(stock==1){
		c*=.67+1.59*texture(scraped,q*1.43).g+.35*pores;
		float rust=smoothstep(.42,.81,grime+.41*pores);
		c=mix(c,c*vec3(.48,.31,.22),rust);
		metal=.69-.28*rust;
		rough=.228+.25*grime+.09*rust;
	}else if(stock==2){
		float pile=texture(leather_n,q*1.6).g;
		float rubbed=texture(grit,p*1.433).r;
		if(c.r>c.g*2.) c=mix(c,c.bgr,dye*dye*.68);
		c*=.34+.49*pile+.54*pores+.77*rubbed;
		c+=vec3(.07,.041,.026)*pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),4.);
		NORMAL=relief_normal(VERTEX,NORMAL,q,texture(linen_n,q*1.92).rg,.86);
		rough=.76;
	}else if(stock==3){
		vec2 stamp=abs(fract(p*.674)*2.-1.);
		c=print_page(vec2(0.),stamp)*mix(vec3(.64,.96,.85),vec3(.76,.62,.64),dye);
		rough=.82;
		NORMAL=relief_normal(VERTEX,NORMAL,p,texture(linen_n,p*1.42).rg,.5);
	}else if(stock==4){
		c=print_page(vec2(1.,0.),UV)*(.69+.69*pores);
		NORMAL=relief_normal(VERTEX,NORMAL,p,texture(linen_n,p*1.328).rg,1.19);
		rough=.87;
	}else if(stock==5){
		c=print_page(vec2(0.,1.),UV);
		rough=.387+.33*pores;
		NORMAL=relief_normal(VERTEX,NORMAL,p,texture(linen_n,p*1.252).rg,.349);
	}else if(stock==6){
		vec3 ray=normalize(transpose(mat3(MODEL_MATRIX))*mat3(INV_VIEW_MATRIX)*VIEW);
		vec3 axis=abs(face.x)>.5 ? vec3(0.,0.,-1.) : vec3(1.,.0,.0);
		vec2 shift=vec2(-dot(axis,ray),ray.y);
		vec2 view=vec2(.52,.413)+(UV-.5)*vec2(.45,.31)+vec2(.238,.217)*shift;
		vec2 ripple=texture(linen_n,p*.673).rg-.5;
		float dew=smoothstep(.38,.76,grime+.16*pores);
		vec3 sky=print_page(vec2(1.),view+.014*ripple);
		c=vec3(.032,.042,.062);
		glow=(sky*vec3(.6,.84,1.04)+vec3(.093,.127,.161))*(.71+.29*dew);
		NORMAL=relief_normal(VERTEX,NORMAL,p,.5+ripple,.33*dew);
		rough=.317+.18*dew;
	}else if(stock==7){
		vec2 tile=vec2(p.x+p.y,p.x-p.y)*2.17;
		float black=mod(floor(tile.x)+floor(tile.y),2.);
		vec2 rim=min(fract(tile),1.-fract(tile));
		float joint=1.-smoothstep(.001,.018+length(fwidth(tile))*.53,min(rim.x,rim.y));
		c=texture(marble,p*.67).rgb*mix(vec3(.63,.512,.383),vec3(.081,.079,.082),black);
		c=mix(c,vec3(.032),joint);
		rough=.231+.21*grime+.26*joint;
		NORMAL=bump_dd(VERTEX,NORMAL,-joint*.0021+pores*.0012,1.);
	}else if(stock==8){
		c=texture(parquet,p*.38).rgb*.66;
		NORMAL=relief_normal(VERTEX,NORMAL,p,texture(parquet_n,p*.38).rg,.82);
		rough=.225+grime*.24;
	}else if(stock==9){
		c=texture(bindings,UV).rgb;
		rough=.376+.23*pores;
		NORMAL=relief_normal(VERTEX,NORMAL,p,texture(leather_n,p*1.43).rg,.61);
	}else if(stock==10){
		glow=c*(2.56+.91*grime+.112*sin(TIME*11.));
		rough=.136;
	}else if(stock==11){
		c*=.76+.31*grime;
		rough=.181+.19*pores;
	}else if(stock==12){
		if(length(UV-.5)>.492)discard;
		c=texture(clock,UV).rgb;
		rough=.29+.19*pores;
	}else if(stock==13){
		// Pressed floral ceiling panels between the cross-rails.
		vec2 inset=fract(point.xz);
		vec2 bead=min(inset,1.-inset);
		float from_edge=min(bead.x,bead.y);
		float step_band=smoothstep(.039,.056,from_edge)-smoothstep(.071,.082,from_edge);
		float petal=dot(print_page(vec2(0.),abs(fract(point.xz)*2.-1.)),vec3(.36,.53,.11));
		c*=.42+.493*pores+.211*step_band+.51*petal;
		NORMAL=bump_dd(VERTEX,NORMAL,.009*step_band+.013*petal,1.);
		rough=.78;
	}else if(stock==14){
		// Brushed pile reflects at grazing angles. The folds pulled
		// into the covered buttons stay dark even in raking light.
		vec3 weight=face*face;
		weight/=max(.001,weight.x+weight.y+weight.z);
		float nap=dot(weight,vec3(velvet_pile(point.zy),velvet_pile(point.xz),velvet_pile(point.xy)));
		vec2 thread=texture(linen_n,p*2.92).rg;
		float rubbed=smoothstep(.07,.69,nap+.16*thread.r);
		float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),2.12);
		c=mix(c,c.bgr,dye*dye*.467);
		c*=.51+.67*rubbed+.13*thread.r;
		c+=sqrt(c)*(.047+.76*fresnel)*(.235+rubbed);
		c*=.18+.96*stuffing;
		rough=.834-.225*rubbed;
		NORMAL=relief_normal(VERTEX,NORMAL,p,thread,.72);
	}else if(stock==15){
		// A narrow woven paisley border running over the arm.
		vec2 hem=vec2(.485*min(UV.x,1.-UV.x),UV.y);
		vec3 weave=print_page(vec2(1.,0.),hem).rgb;
		c=(weave*.75+weave.bgr*.57)*vec3(1.01,1.33,1.)*(.18+1.63*stuffing);
		rough=.864;
		NORMAL=relief_normal(VERTEX,NORMAL,UV,texture(linen_n,UV*vec2(.8,2.6)).rg,.94);
	}
	float ao=(1.-.42*low*skirting)*(1.-.22*max(0.,-face.y));
	if((stock==7||stock==8) && face.y>.95){
		vec2 spill=threshold_light(vec2(point.x*handedness,-point.z-.11),1.015,pores);
		ao*=1.-spill.y;
		c*=1.-.58*spill.y;
		glow+=vec3(.106,.16,.216)*spill.x*(.21+1.44*c);
	}
	if(stock==14)ao*=.38+.62*stuffing;
	ALBEDO=c*(.905+.35*pores);
	EMISSION=glow;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	METALLIC=metal;
	SPECULAR=stock==6 ? .053 : .5;
	AO=ao;
	AO_LIGHT_AFFECT=.33;
}
