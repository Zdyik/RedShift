shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/prop_print.gdshaderinc"
#include "res://shaders/task_lighting.gdshaderinc"

// Brushed alloys, painted cases and paper all use the same per-vertex
// material data. The softbox reflection is only present in the turntable.
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D rough_linen_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough_linen_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough_linen_r : repeat_enable, filter_linear_mipmap;
uniform bool studio = false;
uniform bool projection = false;
varying vec3 paint;
varying vec3 finish;
varying vec3 pos;
// Surface codes are written by cargo_field_models.gd through Forge.
varying flat int surface_id;
const int PAPER=18;
const int CLOTH=19;
const int GLAZE=20;
const int TEA=21;
const int RUBBER=22;
const int ENAMEL=23;
const int BOOK_BODY=24;
const int BOTTLE=25;
const int PRODUCE=26;
const int LACQUER=27;

void vertex(){
	paint=COLOR.rgb;
	finish=CUSTOM0.xyz;
	surface_id=int(CUSTOM0.w*32.+.5);
	pos=VERTEX;
}
void fragment(){
	vec3 base=pow(max(paint,vec3(0.)),vec3(2.2));
	float metal=finish.y;
	float pixel=length(fwidth(pos));
	float fine=1.-smoothstep(.001,.006,pixel);
	vec2 remain=UV2-abs(UV);
	float radius=clamp(min(UV2.x,UV2.y)*.19,.00022,.0026);
	float chamfer=clamp(1.-min(remain.x,remain.y)/radius,0.,1.);
	bool printed=surface_id==0 && is_print(UV2);
	bool household=surface_id>=PAPER || printed;
	float grain=vnoise2(UV*vec2(102.,1890.))-.5;
	if(household) grain*=1.-smoothstep(.0003,.0014,pixel);
	float mark=vnoise2((UV+pos.xy)*vec2(32.,120.))-.5;
	float patina=grain*.14+mark*.07;
	float worn=chamfer*(.51+.4*mark);
	vec3 coating=mix(base,vec3(.49,.515,.55),worn*.45*metal);
	float height=-radius*chamfer*chamfer*.42+fine*grain*.000035;
	float rough=clamp(finish.x+.04+(grain*.18+mark*.1)*fine-worn*.17,.12,.91);
	float spec=.43;
	if(printed){
		coating=print_colour(UV);
		float foil=smoothstep(.12,.41,coating.r-coating.b)*smoothstep(.13,.3,coating.g)*.48;
		metal=foil;
		rough=.64-.37*foil+.07*grain;
		spec=.31;
		patina=0.;
		height=.000033*foil;
	}else if(surface_id==BOTTLE){
		float edge=1.-clamp(dot(VIEW,NORMAL),0.,1.);
		float streak=vnoise3(pos*vec3(141.,19.,141.))-.5;
		float frost=smoothstep(.68,.87,vnoise3(pos*670.))*fine;
		height=.000045*streak+.000061*frost;
		rough=.108+.042*streak+.14*frost;
		patina=.055*streak;
		metal=0.;
		coating*=.28+.44*edge;
		spec=.55;
	}else if(surface_id==PRODUCE){
		float bloom=vnoise3(pos*67.)-.5;
		float pores=smoothstep(.72,.89,vnoise3(pos*556.))*fine;
		patina=.47*bloom-.66*pores;
		coating=mix(coating,vec3(.81,.48,.072),.19+.18*sin(pos.y*62.+bloom));
		height=.0002*bloom-.00015*pores;
		rough=.41+.18*bloom;
	}else if(surface_id==LACQUER){
		height=.000031*mark;
		patina=.09*mark;
		rough=finish.x+grain*.06;
	}else if(surface_id==PAPER || surface_id==CLOTH || surface_id==BOOK_BODY){
		// Cloth-bound covers turn pale at the folds. The fore-edge shows
		// a block of pages, with the leaves fading below pixel resolution.
		float pulp=surface_id==PAPER ? 1. : 0.;
		if(surface_id==BOOK_BODY){
			float hinge=1.-smoothstep(.0008,.003+pixel,abs(pos.x+.051));
			hinge*=smoothstep(.029,.034,abs(pos.z));
			coating*=1.-.36*hinge;
			height-=hinge*.00076;
		}
		float fibres=(vnoise2(UV*vec2(238.,605.))-.5)*(1.-smoothstep(.00045,.0025,pixel));
		float leaves=(vnoise2(vec2(pos.z*640.,pos.y*6.))-.5)*(1.-smoothstep(.0006,.003,pixel));
		leaves*=pulp*(1.-smoothstep(.028,.034,abs(pos.z)));
		coating=mix(coating,vec3(.64,.52,.33),worn*(1.-pulp)*.28);
		patina=.32*fibres+.43*leaves+.14*mark;
		height+=.000106*fibres+.000081*leaves;
		rough=.715+.106*pulp+.083*mark+.062*fibres-.048*worn;
		spec=.235;
	} else if(surface_id==GLAZE){
		// Fine throwing marks under a clear, slightly mottled glaze.
		float wheel=sin(pos.y*1180.+.66*mark)*(1.-smoothstep(.0008,.004,fwidth(pos.y)));
		float slip=vnoise3(pos*36.)-.5;
		float iron=smoothstep(.78,.94,vnoise3(pos*332.))*fine;
		patina=.035*wheel+.32*slip-.52*iron;
		height+=.000028*wheel+.000106*slip-.00011*iron;
		rough=.274+.16*slip+.018*wheel+.18*iron;
		spec=.43;
	} else if(surface_id==TEA){
		float distance_=length(pos.xz);
		float lip=smoothstep(.056,.062,distance_);
		coating*=mix(vec3(.32,.26,.13),vec3(.84,.62,.22),smoothstep(.018,.059,distance_))*(1.-.64*lip);
		patina=0.;
		height=.0007*lip;
		rough=.117;
		spec=.33;
	} else if(surface_id==RUBBER){
		rough=.673-.096*worn+.11*mark;
		coating*=1.+.16*worn;
		spec=.285;
	} else if(surface_id==ENAMEL){
		float chip=smoothstep(.38,.67,worn)*fine;
		coating=mix(coating,vec3(.29,.325,.335),chip);
		metal=mix(.02,.81,chip);
		rough=.455+.178*mark-.162*chip;
	}
	NORMAL=bump_dd(VERTEX,NORMAL,height,1.);
	ALBEDO=coating*(1.+patina*fine);
	if(surface_id==CLOTH || surface_id==BOOK_BODY){
		vec2 weave=UV*2.8;
		float threads=texture(rough_linen_d,weave).r;
		NORMAL=relief_normal(VERTEX,NORMAL,weave,texture(rough_linen_n,weave).rg,.33*fine);
		ALBEDO*=1.+clamp((threads-.4)*.46,-.19,.21)*fine;
		rough+=(texture(rough_linen_r,weave).r-.55)*.16*fine;
	}
	METALLIC=metal;
	SPECULAR=spec;
	EMISSION=base*finish.z*6.;
	if(surface_id==BOTTLE){
		// Filled dark glass. Opaque pass preserves depth across crowded rows.
		vec3 ray=reflect(-VIEW,NORMAL);
		float fres=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),4.);
		float portal=1.-smoothstep(.028,.095,abs(ray.x+.58+ray.y*.095));
		float rim=1.-smoothstep(.016,.049,abs(ray.x-.81+ray.y*.04));
		EMISSION+=base*(.099+.32*fres)+vec3(.77,.87,1.)*(portal+.49*rim)*(.075+fres*.43);
	}
	if(surface_id==TEA && !studio){
		// Broad window fill in the liquid, attenuated at the inner wall.
		vec3 reflection=reflect(-VIEW,NORMAL);
		float fres=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),4.);
		float window_light=smoothstep(.26,.75,reflection.y+.17*reflection.x);
		EMISSION+=vec3(.51,.62,.76)*(.018+fres*.32)*window_light;
	}

	// Reserve the alloy scan for hard goods. Paper, liquid and glaze
	// would otherwise inherit the same rolled-metal marks as the camera.
	if(!household && finish.z<.01 && metal>.1){
		vec2 scan_uv=UV*2.34;
		float response=.75*metal*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
		float variation=texture(metal_plate_02_d,scan_uv).g-.064;
		ALBEDO*=1.+response*clamp(variation*3.6,-.57,.56);
		NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_02_n,scan_uv).rg,response*.21);
		rough+=response*.42*(texture(metal_plate_02_r,scan_uv).r-.661);
	}
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	if(!studio && beam_count>0){
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		mat3 frame=mat3(INV_VIEW_MATRIX);
		vec4 indirect=local_return(world,frame*NORMAL,frame*VIEW,ALBEDO,METALLIC,ROUGHNESS,1.);
		if(surface_id==BOTTLE) EMISSION*=1.-.68*indirect.a;
		EMISSION+=indirect.rgb;
	}
	if(studio){
		vec3 r=reflect(-VIEW,NORMAL);
		float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float soft=1.-smoothstep(.07,.29,abs(r.y-.52+r.x*.32));
		float strip=1.-smoothstep(.009,.14,abs(r.x+.55+r.y*.19));
		float low=1.-smoothstep(.03,.23,abs(r.y+.53));
		vec3 card=vec3(.88,.94,1.)*(.04+.93*soft+.72*strip)+vec3(.27,.32,.45)*low;
		ALBEDO*=vec3(.84,.85,.86);
		EMISSION+=card*(metal*coating+.035+fres*.29)*(1.-ROUGHNESS*.8)*(spec/.43);
		EMISSION+=vec3(.35,.63,.93)*fres*.13*(household ? .35 : 1.);
		if (projection) {
			// Cool grazing light from the terminal, with the original alloy
			// and printed colours still visible on the face of the part.
			EMISSION += vec3(.12,.65,.84) * (.036 + .75*fres + .16*strip);
			ALBEDO *= vec3(.59,.91,1.);
		}
	}
}
