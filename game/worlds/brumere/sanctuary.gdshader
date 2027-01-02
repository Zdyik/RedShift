shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "doorway.gdshaderinc"

uniform sampler2D marble:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D marble_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wood:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wood_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D scraped:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grit:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D deposits:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 coord;
varying vec3 axis;
varying vec2 chart;
varying flat float seed;
varying flat int kind;

void vertex(){
	vec3 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	coord=VERTEX*span;
	axis=NORMAL;
	kind=INSTANCE_CUSTOM.w>.5 ? int(INSTANCE_CUSTOM.w+.5) : int(UV2.x+.5);
	chart=local_chart(coord,NORMAL);
	seed=INSTANCE_CUSTOM.z;
}

void fragment(){
	vec2 p=chart+vec2(3.47,7.92)*seed;
	float near_view=1.-smoothstep(11.,44.,length(VERTEX));
	float pore=texture(grit,p*.761).g;
	float rub=texture(deposits,p*vec2(1.57,.81)).r;
	float lip=smoothstep(.15,.72,axis.y);
	float edge=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	vec2 slope=vec2(.5);
	float metal=0.;
	float rough=.77;
	float contact=0.;
	float height=0.;
	vec3 col;
	if(kind==8){
		// Inlaid square-cut limestone, dark lozenges and a double
		// brass rule. Polish is worn into the two busiest walking lines.
		vec2 tile=coord.xz;
		float x=abs(tile.x);
		vec2 s=tile/.788;
		vec2 e=abs(fract(s+.5)-.5);
		float pixel=max(.001,.6*length(fwidth(tile)));
		float seam=(1.-smoothstep(.001,.008+pixel,min(e.x,e.y)))*.012/(.012+pixel);
		vec3 vein=texture(marble,tile*.483).rgb;
		vec3 ash=texture(stone,tile*.415).rgb;
		slope=texture(marble_n,tile*.483).rg;
		float grade=hash12(floor(s)+seed);
		float strip=1.-smoothstep(.134,.142+pixel,abs(x-1.284));
		float cross=1.-smoothstep(.229,.244+pixel,x+abs(fract(tile.y/.788)*.788-.394));
		float rule=1.-smoothstep(.003,.012+pixel,abs(abs(x-1.284)-.17));
		float flower=1.-smoothstep(.006,.018+pixel,abs(abs(x-1.284)+abs(fract(s.y*2.)-.5)*.237-.071));
		float worn=smoothstep(.03,.34,pore+.39*rub)*exp(-2.*(x-.565)*(x-.565));
		col=vec3(.303,.275,.243)*(.48+.77*vein+.48*ash)*(.68+.54*grade+.32*pore);
		col=mix(col,vec3(.054,.056,.063)*(.71+vein),max(strip,cross));
		float inlay=max(rule,flower*strip);
		col=mix(col,vec3(.463,.281,.123)*(.53+rub+.66*pore),inlay*.82);
		metal=.52*inlay;
		rough=.309-.122*worn+.138*rub+.069*seam;
		contact=.48*seam;
		vec2 spill=threshold_light(vec2(-tile.x,tile.y+19.),2.7,pore);
		contact+=spill.y;
		EMISSION=vec3(.16,.243,.325)*spill.x*(.18+1.72*col)*(1.-.63*seam);
		rough+=.09*spill.y;
		// Under each end board and the choir rail, including oblique
		// views where screen-space occlusion loses the nearest foot.
		float row=abs(fract((tile.y+12.25)/1.52+.5)-.5)*1.52;
		float bounds=smoothstep(-13.3,-12.44,tile.y)*(1.-smoothstep(6.16,6.95,tile.y));
		bounds*=smoothstep(.38,.855,abs(tile.y+1.61));
		float seat=length(vec2(max(max(1.65-x,x-5.34),0.),max(row-.22,0.)));
		float ends=min(abs(x-1.71),abs(x-5.27));
		contact+=bounds*(.42*(1.-smoothstep(.0,.531,seat))+.41*(1.-smoothstep(.047,.234,ends))*(1.-smoothstep(.24,.46,row)));
		col*=1.-.373*seam;
		height=.0037*grade-.0047*seam+.0013*vein.g;
	}else if(kind==12){
		vec2 tile=coord.xz/vec2(.726,.78);
		tile.x+=floor(tile.y)*.5;
		vec2 cell=fract(tile);
		vec2 gap=min(cell,1.-cell);
		float joint=1.-smoothstep(.001,.009+.007*rub+length(fwidth(coord.xz))*.45,min(gap.x,gap.y));
		float lot=hash12(floor(tile));
		vec3 vein=texture(marble,p*.668).rgb;
		col=vec3(.18,.164,.145)*(.47+.591*vein+.74*pore+.41*lot);
		slope=texture(marble_n,p*.668).rg;
		height=.002*lot-.0043*joint;
		rough=.34+.13*lot+.192*rub;
		contact=.49*joint;
	}else if(kind==5 || kind==9){
		vec2 grain=p*(abs(axis.y)>.57 || abs(axis.z)>.72 ? vec2(.36,1.49) : vec2(1.33,.48));
		vec3 oak=texture(wood,grain).rgb;
		slope=texture(wood_n,grain).rg;
		float polish=clamp(.49*lip+.61*edge+.26*rub,.0,1.);
		col=vec3(.102,.053,.027)*(.376+oak*2.56+1.22*pore+.288*rub);
		if(kind==9)col*=1.47;
		col+=vec3(.093,.052,.024)*polish;
		rough=.482-.215*polish+.184*rub;
		contact=.286*(1.-smoothstep(.02,.416,coord.y));
		height=.0016*oak.g;
	}else if(kind==13){
		// The edges of a votive tray carry soot, polish and wax.
		vec3 metalwork=texture(scraped,p*2.6).rgb;
		float abrasion=texture(grit,p*3.72).g;
		float age=smoothstep(.06,.34,abrasion+.21*metalwork.r+.34*rub);
		col=mix(vec3(.052,.028,.014),vec3(.308,.151,.054),age);
		col*=.73+.24*lip+.32*edge;
		metal=.49+.27*age;
		slope=texture(oxide_n,p*1.75).rg;
		rough=.534-.13*age+.136*abrasion;
		height=.0014*abrasion;
	}else if(kind==3 || kind==4 || kind==11){
		vec3 tool=texture(scraped,p*.81).rgb;
		slope=texture(oxide_n,p*.66).rg;
		float tarnish=smoothstep(.19,.64,.77*rub+.42*pore+.182*tool.g);
		vec3 bright=kind==3 ? vec3(.582,.338,.105) : (kind==11 ? vec3(.491,.48,.461) : vec3(.065,.061,.056));
		col=bright*(.593+.628*tool+.34*lip+.427*edge);
		col=mix(col,kind==3 ? vec3(.076,.087,.056) : col*.47,tarnish*.72);
		metal=.83-.38*tarnish;
		rough=.291+.243*tarnish;
		EMISSION=bright*(.083+.212*edge)*(1.-tarnish);
	}else if(kind==10){
		col=COLOR.rgb*(.47+.82*pore+.39*rub+.35*edge);
		slope=texture(stone_n,p*2.17).rg;
		rough=.88;
	}else{
		vec2 stone_uv=p*vec2(.59,.47);
		vec3 bed=texture(stone,stone_uv).rgb;
		slope=texture(stone_n,stone_uv).rg;
		float course=abs(fract(coord.y/.646+.5)-.5);
		float joint=(1.-smoothstep(.003,.012+fwidth(course)*.57,course))*(1.-abs(axis.y));
		col=vec3(.318,.309,.282)*(.414+.98*bed+.81*pore+.17*rub);
		if(kind==1)col*=1.22;
		if(kind==2)col*=.59;
		col*=1.-.32*joint;
		height=.0037*bed.g-.003*joint;
		contact=.21*joint+.29*max(0.,-axis.y);
	}
	NORMAL=relief_normal(VERTEX,NORMAL,p,slope,(kind==8 ? .29 : .619)*near_view);
	NORMAL=bump_dd(VERTEX,NORMAL,height*near_view,1.);
	ALBEDO=col*(1.-.31*contact);
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	METALLIC=metal;
	AO=1.-min(.89,contact);
	AO_LIGHT_AFFECT=.42;
}
