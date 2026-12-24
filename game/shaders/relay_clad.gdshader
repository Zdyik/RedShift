shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/relay_masonry.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D red_brick_03_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D red_brick_03_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D sandstone_blocks_05_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D sandstone_blocks_05_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_floor_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_table_001_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_table_001_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_boucle_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_boucle_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrazzo_tiles_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D terrazzo_tiles_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D red_brick_03 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sandstone_blocks_05 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_floor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_table_001 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wool_boucle : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terrazzo_tiles : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D landscape : repeat_enable,filter_linear_mipmap;
uniform sampler2D white_plaster_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D white_plaster_02_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D white_plaster_02_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D herringbone_parquet_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D herringbone_parquet_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D herringbone_parquet_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D marble_01_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D marble_01_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D marble_01_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 point;
varying vec3 side;
varying flat int finish;
varying vec3 paint;
varying vec3 detail;

void vertex(){
	point=VERTEX;
	side=NORMAL;
	paint=COLOR.rgb;
	finish=int(CUSTOM0.w*32.+.5);
	detail=CUSTOM0.xyz;
}
void fragment(){
	vec3 n=normalize(side);
	vec3 r=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	vec2 p=abs(n.y)>.59?point.xz:(abs(n.x)>.6?point.zy:point.xy);
	float far_=smoothstep(12.,110.,length(VERTEX));
	vec2 lip=UV2-abs(UV);
	float edge=min(lip.x,lip.y);
	float radius=clamp(min(UV2.x,UV2.y)*.24,.0016,.019);
	float roll=1.-smoothstep(0.,radius,edge);
	float grain=vnoise2(p*vec2(9.,217.))-.5;
	float bump=-.34*radius*roll*roll;
	vec3 c=pow(max(paint,vec3(.001)),vec3(2.2));
	float lum=dot(c,vec3(.2126,.7152,.0722));
	float glancing=arch_fresnel(dot(NORMAL,VIEW));
	vec3 glow=vec3(0.);
	vec2 scanned=vec2(.5);
	float pores=0.;
	float depth_scale=0.;
	float metal=.58;
	float rough=.235;
	if(finish>=3 && finish<=5){
		vec4 wall=masonry(p,c,finish==3,finish==5 && abs(n.y)<.2);
		// Keep full-height courses aligned at the storey joint.
		if(finish==3){
			scanned=texture(red_brick_03_n,p/vec2(1.56,-1.266667)).rg;
			pores=texture(red_brick_03_r,p/vec2(1.56,-1.266667)).r-0.532;
			depth_scale=0.86;
			vec3 fired=texture(red_brick_03,p/vec2(1.56,-1.266667)).rgb;
			vec3 bond=fired*clamp(c/vec3(.17,.074,.049),vec3(.42),vec3(1.65));
			wall.rgb=mix(wall.rgb,bond*.93,.94);
			wall.a=dot(fired,vec3(.5))*.016;
		}else if(finish==4){
			scanned=texture(sandstone_blocks_05_n,p/vec2(2.94,-1.9)).rg;
			pores=texture(sandstone_blocks_05_r,p/vec2(2.94,-1.9)).r-0.833;
			depth_scale=0.64;
			vec3 stone=texture(sandstone_blocks_05,p/vec2(2.94,-1.9)).rgb;
			wall.rgb=mix(wall.rgb,c*(stone*2.2+.23),.77);
			wall.a=dot(stone,vec3(.32))*.018;
		}
		float cap=1.-smoothstep(.01,.52,3.36-mod(point.y,3.8));
		float side_ao=.68+.32*smoothstep(0.,.21,point.z-.19);
		float weather=(.94-.27*cap)*side_ao;
		c=wall.rgb*weather*.85;
		bump+=wall.a;
		metal=.019;
		rough=finish==3?.83:.61;
		glow=c*.119;
	}else if(finish>=18 && finish<=20){
		vec2 chart=UV;
		float offset=float(finish-18)*.292;
		vec3 panorama=texture(landscape,chart*vec2(.236,.217)+vec2(offset,.383)).rgb;
		vec3 print_c=panorama/(panorama+vec3(.15));
		float gray=dot(print_c,vec3(.24,.67,.09));
		vec3 paper=vec3(.88,.79,.661);
		c=mix(print_c,gray*paper,finish==20?.79:.17)*.87;
		c*=.94+.09*vnoise2(UV*vec2(1024.,527.));
		rough=.71;
		metal=.012;
		glow=c*.093;
	}else if(finish>=22 && finish<=26){
		// Domestic finishes: plank, veneer, woven fabric, lime and enamel.
		metal=.025;
		rough=.57;
		if(finish<=23){
			scanned=finish==22?texture(wood_floor_n,p*.33).rg:texture(wood_table_001_n,p*vec2(.67,.39)).rg;
			pores=finish==22?texture(wood_floor_r,p*.33).r-.472:texture(wood_table_001_r,p*vec2(.67,.39)).r-.235;
			depth_scale=.61;
			vec3 grain_c=finish==22?texture(wood_floor,p*.33).rgb:texture(wood_table_001,p*vec2(.67,.39)).rgb;
			float depth=dot(grain_c,vec3(.37,.5,.13));
			c*=finish==22?grain_c*vec3(2.1,2.8,3.2):(.24+grain_c*vec3(4.,9.,13.));
			bump+=depth*.007;
			rough=clamp(.49-depth*.7,.255,.54);
			glow=skylight(r,3.)*glancing*.072;
		}else if(finish==24){
			scanned=texture(wool_boucle_n,p*1.42).rg;
			pores=texture(wool_boucle_r,p*1.42).r-0.656;
			depth_scale=0.65;
			float thread=sin(p.x*1210.)*cos(p.y*1008.);
			float micro=1.-smoothstep(.001,.009,length(fwidth(p)));
			float loop=dot(texture(wool_boucle,p*1.42).rgb,vec3(.26,.56,.18));
			c*=(.53+1.38*loop)*(.84+.23*vnoise2(p*159.)+micro*thread*.14);
			bump+=loop*.004;
			if(n.y>.94 && point.y<.042){
				// Faded wool ground with a cut pile border and opposing twill.
				float stitch=abs(fract(dot(p,vec2(26.,31.)))-.5);
				float weave=sin(54.*p.y+sin(43.*p.x))*.06*micro;
				float nap=.5+.5*sin(2.47*p.y+2.16*sin(p.x*3.));
				vec3 linen=vec3(.188,.153,.118);
				float matting=.23+.14*nap+.08*step(.39,stitch)*micro;
				c=mix(c,linen,matting)*(.89+weave+.24*vnoise2(p*vec2(7.,21.)));
			}
			rough=.827;
			bump+=micro*thread*.00014;
		}else if(finish==25){
			// Lime plaster follows the wall continuously across cut openings.
			vec2 tex=vec2(p.x,-p.y)*.795;
			vec3 lime=texture(white_plaster_02_d,tex).rgb;
			scanned=texture(white_plaster_02_n,tex).rg;
			pores=texture(white_plaster_02_r,tex).r-.906;
			depth_scale=.54;
			c*=.46+lime*vec3(2.04,2.28,2.86);
			float base=smoothstep(.04,.375,point.y);
			float head=smoothstep(.045,.31,3.62-point.y);
			float edge_shade=smoothstep(0.,.19,lip.x);
			c*=.64+.36*base*head*(.71+.29*edge_shade);
			rough=.79;
		}else{
			vec2 u=p*vec2(6.,3.);
			float grout=1.-smoothstep(.012,.025,min(abs(fract(u.x)-.5),abs(fract(u.y)-.5)));
			c=c*(.82+.34*hash12(floor(u+.5)))+vec3(.055)*grout;
			bump-=.002*grout;
			rough=.24;
			glow=skylight(r,2.)*(.02+.08*glancing);
		}
		glow+=c*.047;
	}else if(finish==27){
		scanned=texture(terrazzo_tiles_n,p*.37).rg;
			pores=texture(terrazzo_tiles_r,p*.37).r-0.283;
			depth_scale=0.31;
			vec3 chips=texture(terrazzo_tiles,p*.37).rgb;
		c*=.24+chips*vec3(2.5,3.,3.5);
		bump+=dot(chips,vec3(.0012));
		rough=.37;
		metal=.04;
		glow=c*.14+skylight(r,3.6)*(.027+glancing*.14);
	}else if(finish==21){
		// Matched oak panels. A setback, a brushed cap and a recessed
		// plinth use the same return on both sides of a partition.
		vec2 tex=p*vec2(.63,.43);
		vec3 grain_c=texture(wood_table_001,tex).rgb;
		scanned=texture(wood_table_001_n,tex).rg;
		pores=texture(wood_table_001_r,tex).r-.235;
		depth_scale=.55;
		float width=UV2.x*2./max(1.,round(UV2.x*2./.624));
		float along=UV.x+UV2.x;
		float pitch=max(.0001,fwidth(along));
		float joint=abs(fract(along/width+.5)-.5)*width;
		float cut=(1.-smoothstep(.001,.003+pitch*.6,joint))*.009/(.009+pitch);
		float top=1.-smoothstep(.006,.011,lip.y);
		float skirt=1.-smoothstep(.108,.112,point.y);
		float seam=(1.-smoothstep(.003,.009,abs(point.y-.123)));
		c*=.22+grain_c*vec3(3.3,8.2,12.);
		c*=.9+.12*hash12(vec2(floor(along/width),.64));
		c=mix(c,vec3(.025,.024,.023),skirt);
		c=mix(c,vec3(.28,.177,.081),top);
		c*=1.-.78*max(seam,cut);
		bump-=.0024*(cut+seam);
		rough=.45-top*.16;
		metal=.035+top*.67+skirt*.28;
		glow=c*.11;
	}else if(finish==28){
		// Gypsum panel joints are centred and fade below a pixel.
		vec2 tex=p*.67;
		vec3 lime=texture(white_plaster_02_d,tex).rgb;
		scanned=texture(white_plaster_02_n,tex).rg;
		pores=texture(white_plaster_02_r,tex).r-.906;
		depth_scale=.31;
		vec2 span=2.*UV2;
		vec2 size=span/max(vec2(1.),round(span/vec2(1.23,2.39)));
		vec2 seam=abs(fract((UV+UV2)/size+.5)-.5)*size;
		float px=max(.0001,length(fwidth(p)));
		float gasket=(1.-smoothstep(.001,.004+px*.47,min(seam.x,seam.y)))*.015/(.015+px);
		float cove=1.-smoothstep(.012,.43,edge);
		float reveal=1.-smoothstep(.038,.047,edge);
		c*=(.66+lime*vec3(1.22,1.41,1.65))*(1.-.73*gasket)*(1.-.83*reveal);
		bump-=gasket*.0025+reveal*.004;
		rough=.78;
		metal=.008;
		glow=c*(vec3(.079)+vec3(.43,.31,.184)*cove);
	}else if(finish==29 || finish==30){
		bool wood=finish==29;
		vec2 tex=p*(wood?.278:.34);
		vec3 stone=wood?texture(herringbone_parquet_d,tex).rgb:texture(marble_01_d,tex).rgb;
		scanned=wood?texture(herringbone_parquet_n,tex).rg:texture(marble_01_n,tex).rg;
		pores=wood?texture(herringbone_parquet_r,tex).r-.101:texture(marble_01_r,tex).r-.51;
		depth_scale=wood?.83:.48;
		c*=wood?.14+stone*vec3(2.43,3.48,4.71):.106+stone*vec3(1.76,2.12,3.34);
		rough=wood?.359:.326;
		metal=.018;
		// Mitred border and inlaid pinstripe, only on the floating inserts.
		if(n.y>.9 && point.y>.002 && point.y<.019){
			float rim=1.-smoothstep(.122,.129,edge);
			float band=1.-smoothstep(.002,.007,abs(edge-.117));
			c=mix(c*(1.-rim*.44),vec3(.39,.223,.081),band);
			bump+=.00084*band;
			metal+=band*.57;
		}
		glow=c*.091+skylight(r,3.4)*(.016+glancing*.095);
	}else if(finish==31){
		vec2 tile=abs(n.y)>.6?vec2(1.61,1.01):vec2(1.26,3.8);
		Mineral m=stone_face(p+vec2(.17,.08),tile,c,.95);
		c=m.base*.62;
		bump+=m.relief;
		metal=m.metal;
		rough=m.polish;
		glow=c*(abs(n.y)>.6?.108:.16)+skylight(r,3.4)*(.021+.117*glancing);
	}else if(finish==6){
		c=vec3(.014,.036,.049);
		metal=.54;
		rough=.107;
		glow=skylight(r,1.31+far_*2.7)*vec3(.46,.66,.74)*(.78+glancing);
	}else if(finish==1 || finish==2){
		glow=c*min(2.,detail.z*12.);
		metal=.25;
		rough=.33;
	}else if(finish==13 || paint.g>paint.r*1.24 && paint.g>paint.b*1.17){
		metal=.016;
		rough=.73;
		c*=.82;
		glow=c*.18;
	}else{
		// Brushed stainless steel, anodised reveals and champagne edge caps.
		metal=finish==32?.82:.57;
		c=mix(vec3(lum),c,.62);
		c=mix(c,vec3(.65,.69,.72),finish==32?.036:.004);
		float key=clamp((lum+.13)*1.37,.21,1.);
		rough=mix(.32,.162,key)+grain*.064*(1.-far_);
		bump+=grain*.00029*(1.-far_);
		vec3 refl=skylight(r,1.75+rough*4.1+far_*1.35);
		float rim=pow(max(0.,1.-abs(r.y-.39)),32.);
		glow=(refl*(.035+.161*key+.07*glancing)+vec3(.039,.047,.051)*rim*key)*mix(vec3(1.),paint,.44);
		glow+=c*.127+min(1.,roll)*vec3(.031,.032,.036)*(1.-far_);
	}
	NORMAL=bump_dd(VERTEX,NORMAL,bump,1.-far_);
	vec2 projection=depth_scale>0. && (finish==3 || finish==4 || finish==25) ? vec2(p.x,-p.y) : p;
	NORMAL=relief_normal(VERTEX,NORMAL,projection,scanned,depth_scale*(1.-far_));
	// Contact under the desk and occupied bay. Only the interior floor
	// carries the plan index in the spare material channel.
	if(n.y>.95 && abs(point.y-.0075)<.0003 && (finish==22 || finish==31 || finish==4 || finish==29 || finish==30)){
		int plan=int(round(detail.y*10.))-1;
		vec2 q=point.xz;
		vec2 centre=plan==0?vec2(1.86,-4.19):(plan==1?vec2(1.56,-4.87):(plan==2?vec2(2.48,-4.104):(plan==3?vec2(2.51,-4.057):vec2(1.19,-4.63))));
		vec2 radius=plan==0?vec2(.93,1.21):(plan==1?vec2(1.26,.45):(plan==4?vec2(.472,.43):vec2(.45,1.12)));
		float d=length(max(abs(q-centre)-radius,vec2(0.)));
		d=min(d,length(max(abs(q-vec2(-6.05,-3.65))-vec2(1.17,.51),vec2(0.))));
		if(plan==3)d=min(d,length(max(abs(q-vec2(1.24,-4.26))-.27,vec2(0.))));
		if(plan==4)d=min(d,length(max(abs(q-vec2(2.787,-4.01))-vec2(.21,1.2),vec2(0.))));
		if(plan==1 || plan==2)d=min(d,length(q-(plan==1?vec2(1.56,-3.48):vec2(.895,-4.104)))-.32);
		d=min(d,min(3.084-q.x,q.y+5.51));
		float occ=.47+.53*smoothstep(-.051,.326,d);
		c*=occ;
		glow*=occ;
	}
	// Local ambient contact under the low furniture on the suite rug.
	if(finish==24 && n.y>.94 && abs(point.y-.026)<.0002){
		int use_id=int(round(detail.y*16.))-1;
		vec2 q=point.xz;
		float d=10.;
		if(use_id==0) d=length(max(abs(q-vec2(0.,-.93))-vec2(1.14,1.29),vec2(0.)));
		else if(use_id==1) d=min(length(max(abs(q-vec2(0.,.48))-vec2(1.29,.47),vec2(0.))),length(abs(q-vec2(0.,.48))-vec2(.82,.98))-.28);
		else if(use_id==2) d=min(length(max(abs(q-vec2(0.,-.75))-vec2(1.18,.48),vec2(0.))),length(q-vec2(-.51,.76))-.31);
		else if(use_id==3) d=length(vec2(abs(q.x)-.995,q.y-.25))-.28;
		else if(use_id==4)d=abs(abs(q.x)-2.13)-.64;
		else if(use_id==6)d=length(max(abs(vec2(abs(q.x)-1.62,q.y+.32))-vec2(1.,.31),vec2(0.)));
		else if(use_id==7)d=length(vec2(abs(q.x)-1.59,q.y+.39))-.39;
		else d=length(q-vec2(0.,use_id==5?-.26:-.54))-(use_id==5?.61:.89);
		float contact=.32+.68*smoothstep(-.157,.35,d);
		c*=contact;
		glow*=contact;
	}
	SPECULAR=finish==32?.43:.32;
	ALBEDO=c;
	METALLIC=metal;
	ROUGHNESS=filtered_roughness(rough+pores*(1.-far_)*.94,NORMAL);
	EMISSION=glow;
}
