shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/prop_print.gdshaderinc"
#include "res://shaders/prop_bottle.gdshaderinc"
#include "res://shaders/task_lighting.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"
// Only the held dish receives an impulse. Inventory and the other copies
// of the same mesh/material on the counter keep the default resting state.
instance uniform vec2 vessel_tilt = vec2(0.);
instance uniform vec2 vessel_rate = vec2(0.);
varying flat vec3 mould_right;
varying flat vec3 mould_up;

// Brushed alloys, painted cases and paper all use the same per-vertex
// material data. The softbox reflection is only present in the turntable.
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/edge_finish.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D rough_linen_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough_linen_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough_linen_r : repeat_enable, filter_linear_mipmap;
uniform bool studio = false;
uniform sampler2D hairlines : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool projection = false;
varying vec3 paint;
varying vec3 finish;
varying vec3 pos;
varying float seat_height;
varying float seat_side;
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
	mould_right=normalize(MODELVIEW_MATRIX[0].xyz);
	mould_up=normalize(MODELVIEW_MATRIX[1].xyz);
	if(surface_id==TEA){
		vec2 q=UV/UV2.y;
		float edge=1.-dot(q,q);
		float mode=1.+.5*edge;
		// The secondary lobe vanishes with zero slope at the wall. Both
		// modes are odd across the cup so no net volume is added.
		vec2 tilt=vessel_tilt*(UV2.x<971.?1.38:1.);
		vec2 rebound=vessel_rate*.032;
		float lift=dot(tilt,UV)*mode+dot(rebound,UV)*edge*edge;
		VERTEX.y+=lift;
		// The noodle bowl widens towards its rim (19 mm per 21.77 mm).
		if(UV2.x>=973.) VERTEX.xz+=.873*lift*q;
		vec2 slope=mode*tilt-dot(tilt,q)*q;
		slope+=edge*(edge*rebound-4.*dot(rebound,q)*q);
		NORMAL.xz-=slope*NORMAL.y;
		NORMAL=normalize(NORMAL);
	}
	pos=VERTEX;
	seat_height=dot(INSTANCE_CUSTOM.xyz,VERTEX)+INSTANCE_CUSTOM.w;
	seat_side=dot(INSTANCE_CUSTOM.xyz,INSTANCE_CUSTOM.xyz)>.9 ? 1.-abs(dot(INSTANCE_CUSTOM.xyz,NORMAL)) : 0.;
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
		vec3 press=ink_finish(coating);
		metal=press.x;
		rough=press.y+.085*grain;
		spec=.31;
		patina=0.;
		height=press.z+.000021*grain;
	}else if(surface_id==BOTTLE){
		float edge=1.-clamp(dot(VIEW,NORMAL),0.,1.);
		float streak=vnoise3(pos*vec3(141.,19.,141.))-.5;
		float frost=smoothstep(.68,.87,vnoise3(pos*670.))*fine;
		height=.000045*streak+.000061*frost;
		rough=.108+.042*streak+.14*frost;
		patina=.055*streak;
		metal=0.;
		coating*=.28+.44*edge;
		pressed_glass(UV,UV2,vessel_tilt,1.-edge,pixel,coating,rough,height);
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
			// Friction turns the cloth pale at the corners and across the
			// hinge. Restrict card exposure to the very edge of the board.
			float turn=1.-smoothstep(.001,.006,max(0.,min(remain.x,remain.y)));
			float corner=1.-smoothstep(.003,.019,length(remain));
			float score=smoothstep(.06,.43,texture(hairlines,pos.xy*3.8+pos.z).r);
			float split=smoothstep(.29,.66,vnoise3(pos*176.)+.23*score);
			float loss=clamp(turn*(.34+corner)+score*(.24+.6*hinge),0.,1.)*split*fine;
			coating=mix(coating,vec3(.63,.456,.237),loss*.87);
			height-=.00037*loss;
		}
		if(surface_id==CLOTH && abs(UV2.x-.349)<.001 && abs(UV2.y-.256)<.001){
			float cuff=abs(UV.x)-.278;
			float aa=clamp(fwidth(UV.x),.0002,.002);
			float seam=1.-smoothstep(.001,.0025+aa,abs(abs(cuff)-.008));
			float thread=1.-smoothstep(.00065,.0017+aa,abs(abs(cuff)-.014));
			float weave=smoothstep(.08,.5,abs(fract(UV.y*152.)-.5))*fine;
			coating*=1.-.28*smoothstep(.006,.01,cuff);
			coating=mix(coating,vec3(.052,.136,.133),seam);
			coating=mix(coating,vec3(.46,.31,.155),thread*(.56+.44*weave));
			height+=.00043*seam+.00027*thread*weave;
			coating*=.73+.27*smoothstep(.014,.104,pos.y);
		}
		float fibres=(vnoise2(UV*vec2(238.,605.))-.5)*(1.-smoothstep(.00045,.0025,pixel));
		float leaves=(vnoise2(vec2(pos.z*640.,pos.y*6.))-.5)*(1.-smoothstep(.0006,.003,pixel));
		leaves*=pulp*(1.-smoothstep(.028,.034,abs(pos.z)));
		coating=mix(coating,vec3(.64,.52,.33),worn*(1.-pulp)*.28);
		patina=.32*fibres+.43*leaves+.14*mark;
		height+=.000106*fibres+.000081*leaves;
		rough=.715+.106*pulp+.083*mark+.062*fibres-.048*worn;
		if(surface_id==PAPER && abs(UV2.x-984.)<.125){
			// Page grain follows the thickness axis even around the cut
			// corner. Fade only the individual leaves beyond resolution.
			float span=max(UV2.y,.002);
			float nick=vnoise2(vec2(73.*UV.x,149.*pos.z));
			float sheet=pos.z+.00031*(nick-.5)+.00019*sin(UV.x*42.+42.*pos.z);
			float visible=1.-smoothstep(.00015,.0011,fwidth(sheet));
			float lines=(vnoise2(vec2(sheet*3580.,UV.x*9.))-.5)*visible;
			float stack=vnoise2(vec2(sheet*613.,UV.x*14.))-.5;
			float yellow=smoothstep(.39,.76,vnoise2(vec2(UV.x*19.,sheet*35.)));
			float near_cover=smoothstep(.66,1.,abs(pos.z)/span);
			float fox=smoothstep(.75,.86,vnoise2(vec2(UV.x,sheet)*713.))*yellow*fine;
			coating*=mix(vec3(1.),vec3(.85,.69,.48),yellow*.68+fox*.31);
			coating*=1.-.42*near_cover-.39*fox;
			patina=.71*lines+.31*stack+.17*(nick-.5);
			height=.00013*lines+.00018*stack;
			rough=.85+.09*lines;
		}
		spec=.235;
	} else if(surface_id==GLAZE){
		// Fine throwing marks under a clear, slightly mottled glaze.
		float wheel=sin(pos.y*1180.+.66*mark)*(1.-smoothstep(.0008,.004,fwidth(pos.y)));
		float slip=vnoise3(pos*36.)-.5;
		float iron=smoothstep(.78,.94,vnoise3(pos*332.))*fine;
		patina=.035*wheel+.32*slip-.52*iron;
		height+=.000028*wheel+.000106*slip-.00011*iron;
		rough=.274+.16*slip+.018*wheel+.18*iron;
		// A discontinuous tannin line on the inside wall above the tea.
		// The thumb polishes the loop, while bare stoneware shows through
		// the thin glaze in one small spot on the outward roll of the rim.
		if(abs(UV2.x-985.)<.125){
			// Cobalt underglaze. In the well the only evidence of use is
			// cutlery scoring, strongest where the well meets the shoulder.
			float r=length(pos.xz);
			float phase=UV.x*5.;
			float turn=r+.00039*slip+.00012*sin(phase*6.);
			float taper=1.-smoothstep(.001,.005,pixel);
			float pin=abs(abs(turn-.111)-.003);
			float line=1.-smoothstep(.00045,.001+pixel,pin);
			float band=1.-smoothstep(.003,.0044+pixel,abs(turn-.134-.0026*sin(phase*24.)));
			float pigment=clamp(band+line*taper,0.,1.)*(.79+.18*slip);
			float marks=smoothstep(.04,.45,texture(hairlines,pos.xz*3.7).r);
			marks*=taper*(1.-smoothstep(.085,.108,r));
			coating=mix(coating,vec3(.019,.099,.137),pigment);
			coating*=1.-.09*marks;
			rough+=.17*marks-.047*pigment;
			height-=.000073*marks;
		}else if(abs(UV2.x-983.)<.125){
			float r=length(pos.xz);
			float stain=(1.-smoothstep(.00042,.00165+pixel,abs(pos.y-.1646-.0018*slip)))
				*(1.-smoothstep(.0628,.065,r))*smoothstep(-.34,.23,slip);
			float nick=length((pos-vec3(-.031,.174,.065))*vec3(.74,1.48,1.));
			float chip=(1.-smoothstep(.002,.005+pixel,nick+.0015*mark))*fine;
			float thumb=smoothstep(.084,.106,pos.x)*smoothstep(.08,.12,pos.y);
			coating*=1.-vec3(.22,.43,.58)*stain;
			float line=pos.y-.16245-1.38*dot(pos.xz,vessel_tilt);
			float wet=(1.-smoothstep(.0002,.0026+pixel,line))*(1.-smoothstep(.0625,.064,r));
			coating*=1.-vec3(.15,.32,.5)*wet;
			rough-=.09*wet;
			coating=mix(coating,vec3(.45,.262,.132),chip);
			height-=.00068*chip;
			rough+=.36*chip+.12*stain-.09*thumb;
		}
		spec=.43;
	} else if(surface_id==TEA){
		coating=base;
		patina=0.;
		height=0.;
		vessel_surface(UV,UV2,0.,VERTEX,VIEW,NORMAL,coating,rough);
		if(UV2.x<971.){
			vec2 q=UV/UV2.y;
			float wall=max(0.,UV2.y-length(UV));
			float returning=wall*322.;
			// Phase quadrature makes a returning wave travel radially
			// between the moving contact line and the centre of the cup.
			height=.0041*fine*(dot(q,vessel_tilt)*cos(returning)
				-dot(q,vessel_rate)*.059*sin(returning));
			height+=.0004*fine*exp(-wall*442.);
		}
		spec=.36;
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
	if(!printed && (surface_id==0 || surface_id==ENAMEL || surface_id==LACQUER)){
		int casing=metal>.18 || surface_id==ENAMEL?CUT_ALLOY:CUT_RESIN;
		height+=edge_finish(pos,remain,UV2,pixel,casing,.49,coating,rough);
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
		if(UV2.x>=982. && UV2.x<984. && fract(UV2.x)>.01 && pixel<.009){
			// Looking down a coloured neck, the plane at the back of the
			// bottle projects above its near meniscus. Account for the
			// refracted path along the chord instead of a flat painted band.
			float r=UV2.y*.00051;
			float a=UV.x*5.;
			vec2 outward=vec2(cos(a),sin(a));
			vec2 sight=vec2(dot(VIEW,mould_right),dot(VIEW,cross(mould_right,mould_up)));
			float up=dot(VIEW,mould_up)*.74;
			float span=max(0.,2.*dot(outward,normalize(sight+vec2(.00001))))*r;
			float y=UV.y-fract(UV2.x)-r*dot(outward,vessel_tilt)-.00024*sin(a*3.+TIME*7.+r*111.765);
			float far_y=y-span*(up-dot(sight,vessel_tilt))/sqrt(max(.35,1.-up*up));
			float pad=.0004+.64*pixel;
			float wafer=abs(smoothstep(-pad,pad,y)-smoothstep(-pad,pad,far_y));
			float ring=1.-smoothstep(.0,.00059+pad,abs(y));
			float back=1.-smoothstep(.0,.00086+pad,abs(far_y));
			EMISSION+=(.063*wafer+.17*ring+.072*back)*(.18+.82*span/(2.*r))
				*vec3(.63,.9,1.)*(1.-smoothstep(.001,.008,pixel));
		}
	}
	if(surface_id==TEA && !studio){
		// Broad window fill in the liquid, attenuated at the inner wall.
		vec3 reflection=reflect(-VIEW,NORMAL);
		float fres=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),4.);
		float window_light=smoothstep(.26,.75,reflection.y+.17*reflection.x);
		EMISSION+=vec3(.51,.62,.76)*(.018+fres*.32)*window_light;
		if(UV2.x<971. && pixel<.006){
			mat3 mould=transpose(mat3(mould_right,mould_up,cross(mould_right,mould_up)));
			vec3 under=mould*refract(-VIEW,NORMAL,.75019);
			float r=UV2.y;
			// Intersection with the inner glaze at the other side of the tea.
			float b=dot(UV,under.xz);
			float a=max(.00001,dot(under.xz,under.xz));
			float path=min(.14,(sqrt(max(.0,b*b+a*(r*r-dot(UV,UV))))-b)/a);
			vec3 amber=vec3(.33,.102,.012)*exp(-max(.0,path)*vec3(27.,43.,70.));
			vec3 ray=mould*reflection;
			vec2 mouth=UV+ray.xz*max(.0,.174-pos.y)/max(.07,ray.y);
			float open_lip=1.-smoothstep(.058,.063+pixel,length(mouth));
			float lamp=ray.x-.14*ray.z;
			float pair=abs(lamp)-.037;
			float strip=.61*exp(-152.*lamp*lamp)+2.42*exp(-4420.*pair*pair);
			float edge=exp(-max(.0,r-length(UV))*530.);
			float rim_glint=edge*smoothstep(.18,.68,ray.y);
			float highlight=(.044+.62*fres)*strip*open_lip+.095*rim_glint;
			ALBEDO*=vec3(.83,.57,.39);
			EMISSION+=fine*(amber*(1.-edge)*.59+vec3(.96,.93,.86)*highlight);
		}
	}

	// Reserve the alloy scan for hard goods. Paper, liquid and glaze
	// would otherwise inherit the same rolled-metal marks as the camera.
	if(!household && finish.z<.01 && metal>.1){
		vec2 scan_uv=UV*2.34;
		float scratch=smoothstep(.06,.5,texture(hairlines,scan_uv*1.62+pos.z).r)*fine;
		rough+=scratch*.19;
		ALBEDO=mix(ALBEDO,vec3(.53,.49,.417),scratch*(.08+.37*worn));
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
	if(!studio && seat_side>.01){
		// Local plane follows the book or vessel when the room is rotated.
		// Preserve the glossy rim, attenuate the indirect lobe at the foot.
		float cavity=(1.-smoothstep(.0005,.018,seat_height))*seat_side;
		AO=1.-cavity*.38;
		AO_LIGHT_AFFECT=.25;
		EMISSION*=1.-cavity*.22;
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
