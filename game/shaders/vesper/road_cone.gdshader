shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_contact.gdshaderinc"
uniform sampler2D aggregate : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D crumb : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D skin : repeat_enable,filter_linear_mipmap;
uniform sampler2D abrasion : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stain : source_color,repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying vec3 axis;
varying flat vec3 paint;
varying flat int part;
varying flat float seed;
varying float retro;

void vertex(){
	part=int(round(CUSTOM0.w*32.));
	if(part>=2){
		float a=(INSTANCE_CUSTOM.y-.125)*TAU;
		mat2 clocking=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xz=clocking*VERTEX.xz;
		NORMAL.xz=clocking*NORMAL.xz;
	}
	p=VERTEX;
	axis=NORMAL;
	paint=pow(COLOR.rgb,vec3(2.2));
	seed=INSTANCE_CUSTOM.x;
}

// The silver film is cut from flat stock. Mask off the microprisms as
// their 3.8 mm pitch falls below the pixel footprint.
float facets(vec2 st,float px){
	vec2 a=vec2(1.,1.732);
	vec2 q=st/.0038;
	vec2 d=mod(q,a)-a*.5;
	vec2 e=mod(q+a*.5,a)-a*.5;
	vec2 c=dot(d,d)<dot(e,e)?d:e;
	float edge=max(abs(c.x),dot(abs(c),vec2(.5,.866)));
	float web=smoothstep(.39,.489,edge);
	float triangular=step(.0,c.x)*.102+.162*step(c.y,abs(c.x)*.58);
	float response=.937+triangular-.45*web;
	return mix(1.,response,1.-smoothstep(.00082,.0027,px));
}

void fragment(){
	vec3 n=normalize(axis);
	float px=max(.00004,.57*length(fwidth(p)));
	float close=1.-smoothstep(.006,.032,px);
	float macro=1.-smoothstep(.001,.004,px);
	bool rubber=part<=1;
	bool bore=part==3;
	bool tape=part==4;
	vec2 st=local_chart(p,n);
	// The continuous angular chart keeps runs, scuffs and foil creases
	// on the tapered faces instead of stretching over the silhouette.
	if(!rubber) st=vec2(UV.x*.107,UV.y);
	vec2 q=st+vec2(seed,.451);
	float grit=texture(skin,q*1.84).r;
	float oil=texture(stain,q*vec2(2.7,-1.24)).g;
	float drag=texture(abrasion,q*vec2(1.43,2.35)).r;
	float grain=vnoise2(q*521.);
	vec3 base=paint;
	vec3 light=vec3(.0);
	float rough=.48;
	float occlusion=.0;
	float wet=pore_wetness(rubber?.72:.22);
	float wear=smoothstep(.532,.922,.53*(1.-smoothstep(.019,.18,oil))+.31*grain+.21*grit+.21*drag);
	vec2 slope=(texture(crumb,q*2.43).rg-.5)*2.;
	vec3 radial=normalize(vec3(p.x,.0,p.z)+vec3(.0001,.0,.0));
	vec3 u=normalize(vec3(-radial.z,.0,radial.x));
	vec3 v=vec3(.0,1.,.0);
	retro=.0;
	if(rubber){
		vec3 chip=texture(aggregate,q*2.43).rgb;
		float mineral=smoothstep(.091,.198,chip.g+.049*grain)*close;
		float seam=.0;
		if(n.y>.28){
			seam=1.-smoothstep(.0,.024,abs(length(p.xz)-.155));
			u=vec3(1.,.0,.0);
			v=vec3(.0,.0,1.);
		}else{
			u=abs(n.z)>abs(n.x)?vec3(1.,.0,.0):vec3(.0,.0,1.);
		}
		float foot=1.-smoothstep(.002,.017,p.y);
		float opening=abs(max(abs(p.z),abs(p.x))-.201);
		float edge=smoothstep(.024,.04,max(abs(p.y-.032)*1.23,opening));
		float handle=1.-smoothstep(.061,.087,min(abs(p.x),abs(p.z)));
		occlusion=part==1?.56:.69*foot+.56*seam;
		base*=.43+.71*grain+.33*grit;
		base=mix(base,chip*vec3(.76,.641,.513),min(1.,mineral+.29*wear));
		base+=vec3(.017,.009,.004)*seam*grain;
		base+=vec3(.034,.023,.013)*wear*edge;
		// Polished lip around each lifting pocket. The compressed toe
		// darkens where its tread meets the pavers.
		float polish=(1.-smoothstep(.003,.014,opening))*handle*(1.-edge);
		base+=vec3(.016,.017,.014)*polish*(grain+.38);
		rough=.56+.19*grit-.24*wet;
		rough-=.14*polish+.17*wet*max(n.y,.0)*smoothstep(.22,.68,grit);
		slope*=.56;
	}else if(tape){
		float seam=1.-smoothstep(.001,.004,min(UV.x,TAU-UV.x)*.11);
		float edge=1.-smoothstep(.0002,.002,min(UV2.x,UV2.y));
		float foil=facets(vec2(UV.x*(.161-.218*(p.y-UV2.x)),p.y),px);
		float worn=clamp(.81*wear+.43*drag+.16*edge+.51*seam,.0,.86);
		base*=foil*(.621+.31*grit);
		base=mix(base,vec3(.107,.083,.059),worn);
		float facing=clamp(dot(VIEW,NORMAL),.0,1.);
		retro=foil*(1.-worn)*smoothstep(.03,.67,facing);
		rough=.34+.18*worn-.07*wet;
		slope*=.06;
		occlusion=.18*edge+.37*seam;
	}else{
		float root=1.-smoothstep(.079,.123,p.y+.012*grain);
		float seam=min(abs(fract(UV.x/PI-.33)-.5)*.36,.043);
		float joint=1.-smoothstep(.0004,.0022+px,seam);
		float stain_line=min(abs(p.y-.205),abs(p.y-.394));
		float dirt=1.-smoothstep(.0,.011+.007*grain,stain_line);
		float chalk=smoothstep(.039,.285,drag)*close;
		float transfer=clamp(.69*wear+.36*dirt+.51*root+.21*joint,.0,.91);
		base*=.63+.48*grit+.27*grain;
		base=mix(base,vec3(.061,.032,.017)*(.51+grit),transfer);
		base=mix(base,vec3(.413,.319,.241),chalk*(.25+.28*grain));
		rough=.4+.13*wear-.161*wet;
		occlusion=bore?.18+.82*(1.-smoothstep(.439,.55,p.y)):.32*root+.43*dirt;
		slope*=.102+.18*wear;
		slope.x+=.13*joint*macro;
	}
	float ao=1.-clamp(occlusion,.0,.968);
	mat3 axes=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec3 world=(MODEL_MATRIX*vec4(p,1.)).xyz;
	NORMAL=normalize(NORMAL+axes*(slope.x*u+slope.y*v)*close);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float grazing=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),4.);
	light+=base*(.071+.045*n.y);
	light+=night_reflection(ray,world,rough)*(.037+.34*grazing)*(.39+.61*wet);
	if(!bore && n.y>-.17 && px<.009){
		rain_contact(q,world.xz,axes*u,axes*v,VIEW,mat3(INV_VIEW_MATRIX),px,TIME,
				ao,rubber?.73:.11,max(.0,n.y),base,NORMAL,rough,light);
	}
	ALBEDO=base*ao;
	EMISSION=light*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.7;
	ROUGHNESS=filtered_roughness(clamp(rough,.114,.87),NORMAL);
}

// The film sends a narrow lobe back towards each incident light. There
// is no self-lit stripe when the lamp is behind the cone or switched off.
void light(){
	float nl=clamp(dot(NORMAL,LIGHT),.0,1.);
	float nv=clamp(dot(NORMAL,VIEW),.0,1.);
	vec3 h=normalize(LIGHT+VIEW+vec3(.000001));
	float nh=clamp(dot(NORMAL,h),.0,1.);
	float vh=clamp(dot(VIEW,h),.0,1.);
	float a=max(.026,ROUGHNESS*ROUGHNESS);
	float d=nh*nh*(a*a-1.)+1.;
	float visibility=.5/max(.0001,nl*(nv*(1.-a)+a)+nv*(nl*(1.-a)+a));
	float spec=(.033+.967*pow(1.-vh,5.))*a*a*visibility/(d*d);
	float alignment=clamp(dot(LIGHT,VIEW),.0,1.);
	float beads=retro*(.68*pow(alignment,14.)+3.31*pow(alignment,217.));
	vec3 incident=LIGHT_COLOR*ATTENUATION*(nl/PI);
	DIFFUSE_LIGHT+=incident*(1.+beads);
	SPECULAR_LIGHT+=incident*spec;
}
