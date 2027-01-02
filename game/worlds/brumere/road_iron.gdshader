shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "workshop_sheet.gdshaderinc"

uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D freestone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rust : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool gate = false;

varying vec3 part;
varying vec3 axis;
varying flat vec2 offset;
varying flat float stretch;
void vertex(){
	offset=fract(vec2(15.17,39.55)*INSTANCE_CUSTOM.z);
	stretch=length(MODEL_MATRIX[0].xyz);
	axis=NORMAL;
	part=VERTEX*vec3(stretch,1.,1.);
	if(!gate && COLOR.r>.3 && INSTANCE_CUSTOM.w<.5){
		// Set the frame as one piece. Keep the ends, stile and feet fixed.
		float free=1.-smoothstep(.11,.95,abs(VERTEX.x));
		float load=free*smoothstep(.52,1.42,VERTEX.y);
		float sweep=sin(11.*VERTEX.x+offset.x*17.);
		VERTEX.z+=load*((offset.x-.5)*.019+.003*sweep);
		VERTEX.y-=load*(.005+.012*offset.y+.003*sweep);
		VERTEX.x+=free*.004*sweep*sin(clamp((VERTEX.y-.58)*3.42,0.,3.14159));
		float point=max(0.,VERTEX.y-1.51);
		float set=sin(32.*offset.x+VERTEX.x*21.);
		VERTEX.x+=point*.037*set;
		VERTEX.y+=point*(.073*set-.048*offset.y);
		// The bend is set from the ferrule. Change only the free end
		// of each curl, keeping the peened button attached.
		if(abs(COLOR.r-.585)<.02){
			float pivot=1.0325+sign(VERTEX.y-1.0325)*.248;
			float spring=sin(part.x*8.2+offset.x*36.+pivot);
			VERTEX.y+=(VERTEX.y-pivot)*(.075*spring-.037);
		}
	}else if(COLOR.r<.14){
		float wear=vnoise3(VERTEX*8.16+vec3(offset.x,offset.y,offset.x)*16.);
		if(COLOR.r>.12){
			// Pockets of pointing are washed out below the paving. Match the
			// offsets on all incident faces, including the loose stone chips.
			VERTEX.y-=.021*smoothstep(.41,.82,wear);
			part.y=VERTEX.y;
		}else{
			float flank=smoothstep(.08,.17,abs(VERTEX.z));
			VERTEX.y-=flank*(.014*smoothstep(.49,.86,wear));
			VERTEX.z+=sign(VERTEX.z)*flank*(wear-.5)*.013;
		}
	}
}
void fragment(){
	vec3 n=normalize(axis);
	vec2 p=local_chart(part,n);
	float near_detail=1.-smoothstep(18.,48.,length(VERTEX));
	float up=max(n.y,0.);
	float rain=clamp(.18+.62*planet_weather.y+.35*planet_weather.x*up,0.,1.);
	float rough=.65;
	float loss=0.;
	vec3 base=vec3(0.);
	float metal=0.;
	if(COLOR.r<.3){
		// Lichen and water track the real courses, with narrow rust
		// stains directly below the leaded sockets at the top.
		float tide=1.-smoothstep(.005,.175,part.y);
		float lot=fract(COLOR.b+.53*offset.x);
		float exposure=.55+.65*COLOR.g+.12*offset.y;
		base=mix(vec3(.126,.113,.092),vec3(.249,.223,.184),lot)*exposure;
		rough=.91-rain*(.14+.39*up);
		loss=.21*tide;
		if(near_detail>0.){
			vec2 chart=p*.77+offset+vec2(lot*.427,lot);
			vec3 pores=texture(grit,chart).rgb;
			vec3 mineral=workshop_sheet(freestone,p*vec2(.84,-.73),offset*17.);
			float salt=texture(deposits,chart*1.67).r;
			float water=texture(deposits,vec2(p.x*2.1,part.y*.37)+offset).r;
			float lip=1.-smoothstep(.0,.053,abs(part.y-.403));
			float seam=1.-smoothstep(.0,.016+.019*salt,min(UV2.x-abs(UV.x),UV2.y-abs(UV.y)));
			float bevel=step(5.,UV2.x);
			// Runoff crosses the mortar instead of restarting on each stone.
			// The iron feet feed fine black and ochre trails under the drip.
			float streak=vnoise2(vec2(p.x*12.+salt*.43,part.y*1.67)+offset*37.);
			float channel=vnoise2(vec2(p.x*47.+.43*streak,part.y*1.3)+offset*53.);
			float rainline=smoothstep(.51,.85,.55*streak+.45*channel+.17*water);
			float travel=.07+.31*streak+.19*channel+.067*water;
			float trail=rainline*smoothstep(.414-travel,.499-travel,part.y+.038*salt)
				*(1.-smoothstep(.388,.463,part.y))*(1.-up);
			// Follow each leaded foot over the crown of the stone and down
			// the face. The larger bearing plate bridges the ends of two bays.
			float contact=0.;
			float oxide_run=0.;
			if(COLOR.r<.08 && part.y<.54){
				float pitch=.16*stretch;
				float bar=round(part.x/pitch);
				float dx=part.x-pitch*bar;
				float rim=length(vec2(dx/stretch,part.z))-.034;
				float plate=max(abs(abs(part.x)-6.*pitch)-.103,abs(part.z)-.121);
				float seat=abs(bar)>5. ? plate : min(plate,rim);
				contact=(1.-smoothstep(-.003,.032+.016*salt,seat))*up*smoothstep(.47,.511,part.y);
				float flow=.519-part.y+abs(part.z);
				float feed=vnoise2(vec2(bar+offset.x*81.,floor(offset.y*13.)));
				// Paths break up on the rough coping, then gather in a
				// thinner thread where they drop over its projecting lip.
				float weir=vnoise2(vec2(bar*13.+offset.x*41.,flow*19.));
				float drift=dx+(.027*(channel-.5)+.016*(weir-.5))*smoothstep(.0,.136,flow)
					+(.065*feed-.032)*flow+.009*(pores.g-.21);
				float width=.006+.015*weir+.009*water+.008*salt;
				float bleed=1.-smoothstep(.001,width,abs(drift));
				float spread=1.-smoothstep(.008,width+.019,abs(drift));
				float fleck=smoothstep(.16,.74,.44*salt+.68*weir+.78*pores.r+.16*water);
				oxide_run=(bleed*(.21+.37*fleck)+spread*.47*fleck)*smoothstep(.31,.76,feed+.18*water)
					*(1.-smoothstep(.07+.29*feed,.19+.49*feed,flow+.066*salt));
			}
			float wet_line=1.-smoothstep(.004,.023+.041*channel+.031*salt,part.y);
			float soak=clamp(.19*salt+.23*water+.29*tide+.32*lip+.47*contact+.28*streak+.24*trail+.19*wet_line,0.,1.);
			float bloom=smoothstep(.61,1.14,water*.16+pores.r+.63*soak+salt*.62+.26*streak);
			float lime=dot(mineral,vec3(.23,.64,.13));
			vec3 ashlar=base*(.56+1.57*pores)*mix(vec3(1.),mix(mineral,vec3(lime),.6),.78);
			ashlar=mix(ashlar,vec3(.099,.101,.042)*(.42+pores*1.59+salt*.62),bloom);
			float chalk=smoothstep(.65,.92,pores.g+.39*mineral.r+.09*salt)*smoothstep(.38,.7,channel);
			ashlar+=vec3(.106,.105,.084)*chalk;
			ashlar=mix(ashlar,mix(vec3(.167,.074,.033),vec3(.044,.038,.029),channel),trail*.43);
			ashlar=mix(ashlar,vec3(.126,.052,.023)*(.5+pores*1.6+salt*.38),oxide_run*.77);
			// Splash deposits at the toe are granular. Leave highlights on
			// the wet chips instead of multiplying the entire course by AO.
			if(COLOR.r>.12 && COLOR.r<.14){
				ashlar=mix(vec3(.054,.049,.04),vec3(.198,.177,.134),COLOR.g*salt+.41*channel)*(.69+pores*1.75);
				rough=.84-.24*rain;
			}
			base=mix(base,ashlar*(1.-.38*soak-.2*seam+.06*bevel),near_detail);
			loss+=near_detail*(.24*lip+.46*contact+.11*seam+.17*wet_line);
			rough+=near_detail*(.12*salt-.11*soak-.21*up*soak-.19*(trail+wet_line)*rain);
			vec2 slope=texture(bump,chart).rg;
			NORMAL=relief_normal(VERTEX,NORMAL,chart,slope,near_detail*.82);
			NORMAL=bump_dd(VERTEX,NORMAL,(mineral.g*.0015+.002*bloom-.003*seam+.002*wet_line*salt-.002*contact)*near_detail,1.);
		}
		if(COLOR.r>.14){base*=.43;loss+=.41;rough=.92;}
	}else{
		// Raised edges, peened ends and welds lose their paint first.
		// Water creeps into the lower channel and every riveted sleeve.
		float copper=1.-smoothstep(.07,.15,abs(COLOR.r-.77));
		float weld=step(.91,COLOR.r);
		float damp=1.-smoothstep(.514,.831,part.y);
		float foot=gate ? 0. : 1.-smoothstep(.517,.548,part.y);
		float trap=clamp(.61*COLOR.b+.37*damp+.28*foot,0.,1.);
		float polish=clamp(.76*COLOR.g+.19*up+.24*weld,0.,1.);
		vec3 coat=mix(vec3(.033,.044,.049),vec3(.067,.077,.08),offset.x);
		base=mix(coat,vec3(.28,.17,.058),copper);
		metal=.24+.53*polish;
		rough=.482-.16*polish-.17*rain;
		loss=.45*trap+.24*foot;
		if(near_detail>0.){
			vec2 uv=p*2.7+offset;
			vec3 scale=texture(flaking,uv).rgb;
			vec3 arm=texture(flaking_arm,uv).rgb;
			float dirt=texture(deposits,uv*1.08).r;
			float scrape=texture(scratches,uv*.81).r;
			vec3 oxide=texture(rust,uv*1.52).rgb;
			vec3 plate=texture(scraped,uv*.9).rgb;
			// Paint breaks first where the cut edges face the sky.
			float lip=smoothstep(.22,.86,up)*(.54+.46*scrape);
			float pit=smoothstep(.366,.734,scale.r-scale.b+.31*dirt+.28*trap+.16*oxide.r+.08*offset.y-.09*lip);
			float chip=smoothstep(.22,.55,scrape+.34*dirt+.16*polish);
			float bare=clamp(polish*.59+.66*chip+.31*weld+.31*lip,0.,1.);
			vec3 forged=mix(base*(.63+plate*2.2),vec3(.19,.20,.21)*(.67+plate*1.74),bare*(1.-copper));
			vec3 red=(vec3(.052,.019,.009)+oxide*vec3(.36,.17,.12))*(.78+scale.r+.48*dirt);
			base=mix(base,mix(forged,red,pit),near_detail);
			metal=mix(metal,mix(.25+.68*bare,.058,pit),near_detail);
			rough=mix(rough-.084*lip,arm.g*.83,near_detail*pit);
			loss+=.27*(1.-arm.r)*near_detail;
			NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(flaking_n,uv).rg,near_detail*(.39+.59*pit));
		}
	}
	ALBEDO=base*(1.-.32*loss-.16*rain);
	ROUGHNESS=filtered_roughness(clamp(rough,.2,.94),NORMAL);
	METALLIC=metal;
	SPECULAR=COLOR.r<.3 ? .19+.17*rain*up : .49;
	AO=1.-clamp(loss,0.,.84);
	AO_LIGHT_AFFECT=.36;
}
