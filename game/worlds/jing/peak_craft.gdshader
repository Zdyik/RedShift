shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air_field.gdshaderinc"
uniform sampler2D stone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wall : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plank : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D copper : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D silk : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone_arm : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D blocks : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D block_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plank_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D loam : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float illumination=0.;
uniform int school=0;
varying vec3 point;
varying vec3 face_dir;
varying flat int finish_id;
void vertex(){
	point=VERTEX;
	face_dir=NORMAL;
	finish_id=int(round(CUSTOM0.w*32.));
	if(finish_id==3){
		float pull=pow(UV.y,1.5);
		float t=TIME*2.21-.64*point.x+.52*point.z;
		vec3 breeze=air_wind(point.xz,TIME,0.);
		VERTEX.xz+=pull*(breeze.xy*.66+vec2(.21*cos(t-4.*UV.y),.24*sin(t-6.13*UV.y)));
		VERTEX.y+=pull*.163*sin(2.*t+UV.y*9.8);
		NORMAL.y+=pull*.33*cos(t-6.13*UV.y);
	}
}

void fragment(){
	vec3 p=point;
	vec3 axis=abs(face_dir);
	vec2 plane=axis.y>.62?p.xz:(axis.x>axis.z?p.zy:p.xy);
	vec3 tint=pow(COLOR.rgb,vec3(2.2));
	float grain=texture(wall,plane*.369).g;
	float patina=texture(copper,plane*.27).g;
	float moss=texture(wall,plane*.083).g;
	float rough=.88;
	float metal=.0;
	vec3 col=tint;
	if(finish_id==1){
		float aging=smoothstep(.1,.61,grain+patina*.34);
		col=mix(tint*vec3(.76,.64,.52),tint*1.27,.27+grain);
		col=mix(col,vec3(.047,.14,.114),aging*.52);
		rough=.33+.42*aging;
		metal=.82-.4*aging;
		float freckles=texture(copper,plane*1.472).r;
		float tarnish_edge=smoothstep(.28,.66,.53*freckles+.61*grain+.5*patina);
		col=mix(col,vec3(.047,.078,.064),tarnish_edge*.77);
		col*=.7+.91*freckles+.31*grain;
		rough+=.18*tarnish_edge;
		if(length(VERTEX)<19.)NORMAL=bump_dd(VERTEX,NORMAL,.0034*freckles,.69);
		if(school==2 && p.y>.12 && length(p.xz)<11.61){
			// Bronze is darkest under the lip and in the collar's incisions.
			// Pick out a moving edge rather than lighting the whole casting.
			float bevel=pow(max(.0,1.-abs(dot(NORMAL,VIEW))),3.);
			float tarnish=smoothstep(.18,.66,.43*grain+.26*aging+.59*vnoise2(plane*2.71));
			float outer=length(p.xz);
			float border=abs(fract(p.y*3.91)-.5);
			float tooling=1.-smoothstep(.029,.073+fwidth(border),border);
			tooling*=1.-smoothstep(.038,.36,fwidth(p.y));
			tooling*=1.-smoothstep(2.68,3.14,p.y);
			col=mix(col,vec3(.039,.073,.062),tarnish*.47);
			col*=1.-tooling*.48-.17*aging;
			float orbit=pow(.5+.5*cos(atan(p.z,p.x)*2.+.81*TIME),5.);
			float glint=smoothstep(8.,9.5,outer)*(.11*orbit+.14*bevel);
			EMISSION=col*(.031+glint+.14*bevel+.073*grain)*illumination;
			rough+=.174*tarnish-.068;
		}
		if(school==0 && length(p.xz)<8.03 && p.y<=.21){
			float bearing=atan(p.z,p.x);
			float wave=pow(.5+.5*cos(bearing*2.-TIME*1.08),5.);
			EMISSION=vec3(1.21,.712,.21)*(.19+wave)*(.31+.93*illumination);
		}
	}else if(finish_id==2 || finish_id==11 || finish_id==12){
		bool tread=finish_id==11;
		vec2 grain_at=plane*vec2(.35,.148);
		if(tread){
			float span=floor((p.z-39.4)*168./59.2);
			grain_at=vec2((axis.y>.64?p.z:p.y)*.63,p.x*.238)+hash22(vec2(span,float(school)));
		}
		vec3 bark=texture(plank,grain_at).rgb;
		vec2 pores=texture(plank_normal,grain_at).xy*2.-1.;
		float oak=dot(bark,vec3(.22,.67,.11));
		float fray=smoothstep(.27,.69,grain+.32*patina+.54*oak+.17*vnoise2(plane*.93));
		float weathered=smoothstep(.44,.85,fray+.7*grain);
		col=tint*(.38+oak*5.36+grain*.46);
		if(tread){
			float edge=max(.0,min(UV2.x-abs(UV.x),UV2.y-abs(UV.y)));
			float wear=(1.-smoothstep(.01,.054,edge))*(1.-smoothstep(18.,64.,length(VERTEX)));
			float track=(1.-smoothstep(.18,1.92,abs(p.x)))*smoothstep(.5,.94,face_dir.y);
			col*=vec3(.85,.86,.87)*(.7+.43*track+.18*vnoise2(p.xz*1.92));
			col=mix(col,vec3(.12,.084,.062)*(.51+5.28*oak),weathered*.73);
			col*=1.-.27*wear;
			rough=.66+.21*grain-.174*track+.12*wear;
			vec3 perturb=axis.y>.64?vec3(pores.y,0.,pores.x):vec3(pores.y,pores.x,0.);
			NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*perturb*.42);
		}else if(finish_id==12){
			float twist=sin(UV.x*62.+UV.y*22.);
			float filter_w=1.-smoothstep(.061,.33,length(fwidth(UV)));
			col*=.81+filter_w*(.17*twist+.11*sin(UV.y*168.-UV.x*39.));
			rough=.843;
		}else{
			col=mix(col,vec3(.109,.066,.031)*(.41+6.54*oak),fray*.68);
			rough=.49+.24*fray+.16*grain;
		}
	}else if(finish_id==3){
		vec2 uv=UV;
		if(uv.y>.91+.09*abs(uv.x-.5) && vnoise2(uv*31.)>.64)discard;
		float r=length((uv-.5)*vec2(1.,3.6));
		float hem=min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y)*3.6);
		float motif=min(abs(r-.31),min(abs(r-.238),abs(hem-.064)));
		float fillet=1.-smoothstep(.009,.015+fwidth(motif),motif);
		float centre=abs(uv.x-.5);
		if(school==0)fillet=max(fillet,(1.-smoothstep(.013,.042,centre))*step(r,.79));
		else if(school==1)fillet=max(fillet,1.-smoothstep(.027,.065,abs(r-.11-.052*sin(5.*atan(uv.x-.5,uv.y-.5)))));
		else fillet=max(fillet,1.-smoothstep(.037,.085,r));
		col=mix(tint,vec3(.82,.51,.14),fillet)*(.41+texture(silk,uv).r*1.26+.21*grain);
		BACKLIGHT=.39*col;
	}else if(finish_id==4){
		float trim=1.-smoothstep(.186,.286,abs(UV.y));
		float paper=texture(silk,UV*vec2(.68,.54)).r;
		col*=.44+.26*grain+.29*trim+.26*paper;
		EMISSION=col*(.067+illumination*(2.41+trim*3.91));
		if(school==2 && p.y>10. && length(p.xz)<8.){
			EMISSION*=.98+.24*sin(TIME*1.35+p.x*.61);
		}
	}else if(finish_id==13){
		col=tint*(.33+.52*abs(UV.y)+grain*.32);
		rough=.78;
		BACKLIGHT=.31*col;
	}else{
		bool floor_tile=finish_id==5 && face_dir.y>.92;
		bool facing=finish_id==7;
		vec2 uv=plane*.161;
		vec3 tile=texture(stone,uv).rgb;
		vec2 pores=texture(stone_normal,uv).rg*2.-1.;
		vec2 arm=texture(stone_arm,uv).rg;
		float face=dot(tile,vec3(.29,.57,.14));
		float height_mm=0.;
		float gap=.0;
		float damp=.0;
		float close=1.-smoothstep(34.,112.,length(VERTEX));
		float stain=vnoise2(plane*vec2(.61,.174)+.37*grain);
		float grain2=texture(wall,plane*1.716).g;
		float salt=smoothstep(.21,.54,grain2+grain*.46);
		float age=.24*grain+.36*stain+.4*grain2+.22*(1.-arm.x)+.11*moss;
		float cavity=.0;
		col*=.22+2.49*face+1.12*grain+.51*grain2;
		rough=.21+.61*arm.y+.064*stain;
		if(facing){
			// Large masonry walls and bridge piers use their own course scale.
			vec2 bond=plane*vec2(.191,.18);
			vec3 masonry=texture(blocks,bond).rgb;
			float pat=dot(masonry,vec3(.27,.51,.22));
			col=tint*(.12+2.69*pat)*(.65+1.24*grain+.23*salt);
			pores=texture(block_normal,bond).xy*2.-1.;
			gap=1.-smoothstep(.058,.207,pat);
			height_mm=19.*pat;
			damp=.34*smoothstep(.27,.74,stain)+.16*gap;
		}else if(floor_tile){
			// Offset slabs, chipped arrises and a recessed lime joint. Compute
			// derivatives before the row offsets so no horizontal mip seam forms.
			vec2 q=p.xz*vec2(.651,.974);
			float filter_w=length(fwidth(q));
			// The central processional path uses narrower paving runs.
			float lane=1.-smoothstep(2.43,2.72,abs(p.x));
			float row=floor(q.y);
			float variation=hash11(row+.329);
			q.x=q.x*(.93+.23*variation)+hash11(row)*3.204;
			q+=vec2(salt-.38,grain2-.17)*.022;
			vec2 m=min(fract(q),1.-fract(q))*vec2(1.5,1.);
			float border=min(m.x,m.y);
			float seed=hash12(floor(q));
			float lip=.011+.013*seed+.024*grain;
			float enable=1.-smoothstep(.046,.196,filter_w);
			gap=(1.-smoothstep(.001,lip+.44*filter_w,border))*enable;
			float shoulder=smoothstep(.004,lip+.033,border);
			col*=mix(1.,.587+.6*seed,enable);
			vec2 vein=plane*.338+hash22(floor(q));
			vec3 mineral=textureGrad(wall,vein,dFdx(plane)*.338,dFdy(plane)*.338).rgb;
			col*=mix(vec3(1.),vec3(.61)+vec3(1.35,1.51,2.54)*mineral,.78);
			col*=1.+.294*enable*smoothstep(.019,.027,border)*(1.-shoulder);
			height_mm=enable*(seed*4.+shoulder*8.-gap*4.+2.*(face-.3));
			// Contact at the roots of standards, the lamp plinths, planting
			// beds and the circular plinth of the armillary.
			vec2 lamp=vec2(abs(abs(p.x)-12.4),abs(p.z-clamp(round(p.z/8.),-1.,3.)*8.));
			vec2 banner=vec2(abs(abs(p.x)-6.),abs(p.z-31.));
			float radius=length(p.xz);
			cavity=1.-smoothstep(.36,1.184,min(length(lamp),length(banner)));
			if(school==2)cavity=max(cavity,1.-smoothstep(10.31,11.22,radius));
			if(school==0)cavity=max(cavity,1.-smoothstep(8.16,8.84,radius));
			if(school==1){
				float beds=length(vec2(max(0.,15.97-abs(p.x)),max(0.,abs(p.z-12.)-10.9)));
				cavity=max(cavity,max(1.-smoothstep(.0,.98,beds),1.-smoothstep(6.31,7.,length(p.xz+vec2(0.,2.)))));
			}
			if(p.y<-.65)cavity=0.;
			float circle=abs(radius-11.23);
			if(circle<.21){
				float line=abs(fract(atan(p.x,p.z)*30.5577)-.5);
				float engraving=(1.-smoothstep(.027,.088,line))*step(circle,.13);
				col=mix(col,vec3(.276,.183,.084),engraving*enable);
			}
			float water=school==0?.21:school==1?.33:.54;
			float low=vnoise2(p.xz*.31+grain*.38);
			float film=smoothstep(.38,.81,.71*low+.175*stain+water*(.54+.34*illumination)+.33*gap);
			damp=.45*film+.21*cavity;
			rough-=.438*film+.071*lane;
			// The twin narrow watercourses run from the eaves to the herb
			// beds and pass under six bronze grates on each side.
			float trench=max(abs(abs(p.x)-14.96),abs(p.z-9.)-15.12);
			float rim=1.-smoothstep(.177,.228,trench);
			float trough=1.-smoothstep(.114,.16,trench);
			float puddle=trough*smoothstep(.38,.68,low+.22+.37*planet_weather.x);
			height_mm+=15.*rim-47.*trough;
			col*=1.-.33*rim-.51*trough;
			rough=mix(rough,.176,puddle);
			cavity=max(cavity,1.-smoothstep(.21,.84,trench));
		}else if(finish_id==10 || finish_id==14){
			// Joints follow the actual boundaries of each cut stone. Faint
			// sediment collects near the toe and water tracks down the face.
			float rim=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
			if(max(UV2.x,UV2.y)<90.){
				gap=(1.-smoothstep(.003,.041,rim))*.59*close;
				height_mm=-3.1*gap;
			}
			damp=.242*smoothstep(.29,.68,stain+.35*grain);
			col*=.73+.33*stain+.31*salt;
			if(finish_id==14 && close>.0){
				// Cut a double border and a linked cloud scroll into each panel.
				vec2 panel=UV/max(vec2(.001),UV2);
				float wallface=step(.45,UV2.x)*step(.13,UV2.y);
				float border=abs(max(abs(panel.x),abs(panel.y))-.814);
				float cell=fract(abs(panel.x)*3.);
				float stem=abs(panel.y-.327*sin(cell*TAU));
				float petal=abs(length(vec2((cell-.5)*1.48,panel.y))-.52);
				float path=min(border,min(stem,petal));
				float cut=(1.-smoothstep(.018,.104+fwidth(path),path))*wallface*close;
				col*=1.-.39*cut;
				height_mm-=10.*cut;
			}
		}else if(finish_id==6){
			vec3 soil=texture(loam,plane*.43).rgb;
			col=soil*vec3(.27,.219,.197)*(.44+2.25*grain);
			height_mm=11.*soil.g;
			damp=.38;
			rough=.921;
		}
		float mossiness=smoothstep(.349,.51,age+.17*gap+.19*cavity+damp*.22);
		float growth=facing?.79:floor_tile?.16+.69*gap+.61*cavity:.43;
		if(floor_tile)mossiness=max(mossiness,.81*smoothstep(.33,.67,stain+.28*grain)*max(gap,cavity));
		col=mix(col,vec3(.05,.079,.021)*(.32+3.18*grain2),min(.91,mossiness*growth));
		col*=1.-.52*gap;
		col*=1.-damp;
		AO=clamp(arm.x*(1.-.48*gap)*(1.-.56*cavity),.18,1.);
		AO_LIGHT_AFFECT=.46;
		vec3 slope=axis.y>.62?vec3(pores.x,0.,pores.y):(axis.x>axis.z?vec3(0.,pores.y,pores.x):vec3(pores,0.));
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*slope*.43);
		if(close>.0)NORMAL=bump_dd(VERTEX,NORMAL,height_mm*.001,close);
	}
	float wet=max(planet_weather.x,pore_wetness(grain))*max(.0,face_dir.y);
	ALBEDO=col*(1.-.26*wet);
	ROUGHNESS=clamp(rough-.26*wet,.19,.97);
	METALLIC=metal;
}
