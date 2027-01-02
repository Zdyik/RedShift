shader_type spatial;
#include "res://shaders/planet_weather.gdshaderinc"
// Local metres, including on folded edges. No illumination is baked
// into the artwork itself; the spill only reaches neighbouring steel.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D abrasion : filter_linear_mipmap, repeat_enable;
uniform sampler2D oxide : source_color, filter_linear_mipmap, repeat_enable;
instance uniform vec4 screen_spill : source_color = vec4(.6,.76,.95,1.);
varying vec3 piece;
varying vec3 axis;
varying flat vec4 finish;

void vertex(){
	piece=VERTEX;
	axis=NORMAL;
	finish=CUSTOM0;
}

float joint(float x,float period,float half_width,float px){
	float dist=abs(mod(x+period*.5,period)-period*.5);
	return 1.-smoothstep(half_width-px,half_width+px,dist);
}

void fragment(){
	int kind=int(round(finish.w*32.));
	vec2 plane=abs(axis.y)>.77?piece.xz:(abs(axis.x)>.77?piece.zy:piece.xy);
	float px=max(.0004,length(fwidth(piece))*.53);
	float close=1.-smoothstep(.012,.112,px);
	float medium=1.-smoothstep(.080,.49,px);
	vec2 margin=UV2-abs(UV);
	float edge=1.-smoothstep(.002,.033+px,min(margin.x,margin.y));
	float stripe=texture(abrasion,plane*vec2(.51,.13)).r;
	float steel=texture(sheet,plane*vec2(.28,.25)).g;
	float soil=texture(oxide,plane*vec2(.49,.097)+vec2(.3,.17)).r;
	float water=clamp(.55*soil+.59*stripe-.11,.0,.85);
	float mask=clamp(.6*medium+.35*close,.0,1.);
	float wet=max(.0,axis.y)*water*planet_weather.y;
	float polish=edge*close;
	vec3 colour=pow(COLOR.rgb,vec3(2.2));
	vec3 dye=colour*(.65+.76*steel+.3*stripe);
	float rust=smoothstep(.20,.61,soil)*(1.-stripe*.48)*mask;
	dye=mix(dye,vec3(.184,.062,.026),rust*.66);
	dye+=vec3(.086,.095,.107)*polish;
	float rough=finish.x+.25*(stripe-.5)+rust*.25-polish*.09-wet*.22;
	float ao=.95;
	vec3 light=vec3(.0);
	if(kind==1){
		// Separate diode cores, behind a ribbed diffuser.
		float grain=joint(piece.x,.112,.034,px);
		float lens=mix(.73,.53+.47*grain,close)*(.67+.38*stripe);
		light=colour*finish.z*12.*lens;
		rough=.26;
	}else if(kind==2 && axis.z<-.8){
		// Rear service doors. The narrow folded vent slots disappear
		// ahead of the heavier panel seams.
		float seams=max(joint(piece.x,1.5,.021,px),joint(piece.y,2.,.02,px));
		float band=joint(piece.y+.51,2.,.286,px)*(1.-joint(piece.x,1.5,.166,px));
		float vent=band*joint(piece.y,.092,.031,px);
		ao*=1.-.56*seams*medium-.32*vent*close;
		dye*=.85+.37*steel-.16*band*medium;
	}else if(kind==3){
		// Rain guards are lapped, with a soot line under each fold.
		float slit=joint(piece.y,.167,.046,px);
		ao*=.90-.56*slit*medium;
		dye+=.097*joint(piece.y-.051,.167,.013,px)*close;
	}else if(kind==4){
		// Expanded safety grating, with a solid welded perimeter.
		float bars=max(joint(piece.x,.077,.012,px),joint(piece.z,.215,.012,px));
		ao*=mix(.58,.18+.82*bars,close);
		dye*=.74;
	}else if(kind==5){
		// Coloured bounce on gaskets and the inner return lip.
		float falloff=exp2(-2.5*abs(piece.z));
		light+=screen_spill.rgb*(.016+.15*falloff)*(.51+.45*stripe);
	}
	float grazing=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
	vec3 reflection=vec3(.021,.037,.052)*(.24+.83*finish.y)*(.48+grazing);
	ALBEDO=dye*ao;
	AO=ao;
	METALLIC=clamp(finish.y-.31*rust,.0,1.);
	ROUGHNESS=clamp(rough,.19+.12*(1.-medium),.96);
	EMISSION=light+reflection*ao;
	RADIANCE=vec4(vec3(.032,.049,.069),.59);
}
