shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/edge_finish.gdshaderinc"
#include "res://worlds/jing/window_layout.gdshaderinc"
uniform sampler2DArray faces : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flaked_wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flake : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuff : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D timber_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D carving : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D porcelain : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D weather : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lime_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lamplight=0.;

varying flat float layer;
varying flat int part;
varying flat float house;
varying flat float tenant;
varying flat vec2 cell;
varying flat vec3 display;
varying flat vec2 centres;
varying vec3 point;
varying vec3 raw;
varying vec3 axis;

void vertex() {
	// MODEL_MATRIX belongs to this opening. Recover the house origin
	// before applying the same floating-origin hash as architecture.
	vec3 root=(MODEL_MATRIX*vec4(-INSTANCE_CUSTOM.x,.0,-INSTANCE_CUSTOM.y,1.)).xyz;
	house=hash12(mod(round(root.xz*4.),2048.));
	layer=min(3.,floor(house*4.));
	int tag=int(round(INSTANCE_CUSTOM.w));
	int side=(tag/64)%4;
	cell=jing_origin(house,side)+vec2(float(tag%8),-float((tag/8)%8));
	tenant=hash12(cell+house*29.);
	int tile=jing_tile(cell);
	int size=int(round(INSTANCE_CUSTOM.z));
	vec2 wh=vec2(float(size/4096),float(size%4096))*.001;
	part=int(round(UV2.x));
	bool folded=jing_folded(layer,tile);
	bool has_blind=tag>=256;
	display=has_blind ? vec3(.0) : jing_stock(layer,tile);
	if(layer==0. && !has_blind && jing_slide(tile)>.0){
		// Bound books rest on the open quarter of the external rail.
		// The objects behind them keep their independent room parallax.
		display.z=1.;
	}
	float shift=display.z>.5 ? -.109 : mix(-.058,.072,tenant);
	centres=vec2(shift,.108)*wh.x;
	raw=VERTEX;
	axis=NORMAL;
	vec3 p=VERTEX;
	bool active_part=true;
	if (part<20) {
		p.xy*=wh;
		NORMAL=normalize(NORMAL/vec3(wh,1.));
		if (part==4) {
			// Recess only the outer arris. Vessels stand on the same
			// horizontal datum and contact shadows stay registered.
			float shoulder=smoothstep(.38,.416,raw.z);
			float roll=smoothstep(.031,.044,raw.y);
			float scar=smoothstep(.39,.93,hash12(vec2(raw.x*71.,tenant)));
			p.z-=shoulder*(.002+roll*.009)*scar;
			p.y-=roll*shoulder*scar*.006;
		}
		if (part==6) active_part=layer==3. || layer==1.;
		if (part==7) active_part=!folded && layer==2.;
		if (part==12) active_part=layer==0.;
		if (part==13) active_part=layer==3.;
		if (part>=8 && part<=11) {
			active_part=(layer==1. || layer==2.) && (!folded || abs(UV2.y)<1.5);
			float s=UV2.y;
			// Previously the pale elevations had only three mullions
			// over a baked, blurry lattice. Use the same carved slats
			// as the hinged bays and stack the moving leaf in its track.
			if(layer==0.){
				active_part=true;
				float slide=jing_slide(tile);
				if(abs(s)>1.5 && s*slide>0.){
					p.x+=slide*.238*wh.x;
					p.z+=.059;
				}
			}
			float angle=folded ? s*(has_blind ? .106 : .39+tenant*.291) : .0;
			// Rotate the free edge of each leaf towards the viewer.
			float co=cos(angle),si=sin(angle);
			mat2 turn=mat2(vec2(co,-si),vec2(si,co));
			vec2 hinge=vec2(s*.487*wh.x,.05);
			p.xz=turn*(p.xz-hinge)+hinge;
			NORMAL.xz=turn*NORMAL.xz;
		}
	} else {
		bool vase=part==20 || part==27;
		bool books=part>=24 && part<=26;
		active_part=(books ? display.z : (vase ? display.x : display.y))>.5;
		float spin=(tenant-.5)*1.65*(books ? .15 : 1.);
		mat2 turn=mat2(vec2(cos(spin),-sin(spin)),vec2(sin(spin),cos(spin)));
		p.xz=turn*p.xz;
		NORMAL.xz=turn*NORMAL.xz;
		float scale=books ? .93 : mix(.83,1.09,tenant);
		if (vase && tile!=10) {
			float t=clamp(p.y/.42,.0,1.);
			float swell=smoothstep(.03,.31,t)*(1.-smoothstep(.35,.75,t));
			float neck=smoothstep(.32,.71,t)*(1.-smoothstep(.76,.93,t));
			p.xz*=1.+.26*swell-.24*neck;
			p.y*=.91;
		}
		p*=scale;
		p+=vec3(books ? centres.y : centres.x,.044*wh.y,.213);
	}
	point=p;
	vec3 centre=(MODEL_MATRIX*vec4(0.,wh.y*.5,.0,1.)).xyz;
	float blend=1.-smoothstep(21.,32.,distance(centre,MAIN_CAM_INV_VIEW_MATRIX[3].xyz));
	// Keep objects seated on the ledge as they recede. At full range
	// dead triangles collapse behind the original opaque wall.
	if (part>=20) p.y=mix(.044*wh.y,p.y,blend);
	p.z=mix(-.027,p.z,blend);
	VERTEX=active_part && blend>.0 ? p : vec3(.0,.0,-.027);
}

void fragment() {
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	vec2 chart=local_chart(point,axis)+vec2(cell.x+tenant,house*16.);
	float grain=texture(weather,chart*1.41).g;
	float pixel_span=length(fwidth(point));
	vec3 c;
	float rough=.66;
	float metal=.0;
	float ao=.91;
	float height=.0;
	vec3 spill=vec3(.0);
	if (part==1) {
		// Continue the wall's actual plaster, brick bond and painted
		// spandrel around each side of the opening.
		vec2 uv=(cell+vec2(.5+.71*raw.x,.69-.47*raw.y))*.25;
		vec3 face=texture(faces,vec3(uv,layer)).rgb;
		float fall=1.-smoothstep(.23,.77,raw.y);
		float corners=smoothstep(.5,.647,abs(raw.x));
		float sill=1.-smoothstep(.105,.297,-raw.y);
		vec2 stone=chart*.371;
		vec3 worn=texture(lime,stone).rgb;
		float streak=texture(weather,chart*vec2(1.52,.21)).g;
		float chalk=clamp(.51+1.95*worn.g+.39*streak,.61,1.36);
		c=face*(.58+.28*fall+.63*grain)*vec3(.89,.86,.81);
		c*=mix(chalk,1.,(layer==3. || layer==1.) ? .8 : .0);
		ao=.94-.37*corners-.31*sill*step(raw.y,.0);
		c*=ao;
		rough=.83;
		NORMAL=relief_normal(VERTEX,NORMAL,chart,texture(plaster_n,chart).rg,.56);
		NORMAL=relief_normal(VERTEX,NORMAL,stone,texture(lime_n,stone).rg,.64);
		height=.005*(worn.g+.54*streak);
	} else if (part<20) {
		bool upright=part==12 || (part==2 && abs(raw.x)>.462 && raw.y<.948) ||
				(part==8 && raw.y>.073 && raw.y<.913) || part==10 || part==7;
		vec2 grain_uv=(upright ? chart : chart.yx)*vec2(.48,.36);
		vec3 timber=texture(wood,grain_uv).rgb;
		vec3 hue=layer==1. ? vec3(.229,.051,.027) : (layer==3. ? vec3(.13,.076,.044) :
				(layer==2. ? vec3(.101,.069,.05) : vec3(.127,.071,.037)));
		if (part==3 || part==5) hue*=.59;
		if (part==4) hue*=1.28;
		if (part==8 || part==10) hue*=1.18;
		vec2 grain_st=grain_uv.yx*vec2(1.55,1.84);
		float chips=1.-texture(flake,grain_st).r;
		vec3 faded=texture(flaked_wood,grain_st).rgb;
		float scratch=texture(scuff,chart*.84).r;
		float rubbed=smoothstep(.3,.74,chips*.76+scratch*.5+grain*.39);
		c=hue*(.33+timber*4.56+grain*.43);
		c=mix(c,faded*vec3(1.04,.93,.81),.57*rubbed);
		c*=.85+faded.r*1.05-.37*scratch;
		rough=.47+.39*grain+.24*rubbed;
		height=.0021*(grain+timber.r-.73*scratch-.62*rubbed);
		float inside=smoothstep(.0,.163,point.z);
		float up=axis.y*.5+.5;
		ao=(.62+.36*inside)*(.61+.39*up);
		if (part==9) {
			float panel=raw.y>.5 ? .878 : .134;
			float centre=abs(UV2.y)>1.5 ? .119 : .357;
			vec2 uv=vec2(.5+(abs(raw.x)-centre)*4.94,.5-(raw.y-panel)*(panel>.5 ? 16. : 8.5));
			vec2 q=vec2(clamp(uv.x,.008,.992),(floor(house*3.)+clamp(uv.y,.025,.975))/3.);
			vec3 inlay=texture(carving,q).rgb;
			c=mix(c,inlay*.67,(layer==1. ? .81 : .57)*abs(axis.z));
			height+=.004*inlay.r;
		} else if (part==11) {
			c=vec3(.22,.128,.052)*(.52+2.73*grain);
			metal=.64;
			rough=.35+grain*.65;
		}
		if (part==4) {
			float corner=length(vec2(.416-raw.z,(.044-raw.y)*1.65));
			float tip=max(.0,(.57-abs(raw.x))*2.1);
			vec2 margins=vec2(tip,corner);
			height+=edge_finish(point+vec3(tenant,house,tenant),margins,vec2(1.2,.114),
					pixel_span,CUT_WOOD,.94,c,rough);
			float strip=(1.-smoothstep(.009,.036,corner))*(1.-smoothstep(.006,.027,pixel_span));
			float bare=strip*smoothstep(.31,.79,rubbed+.52*grain+.21*scratch);
			c=mix(c,faded*vec3(1.66,1.29,.83)+vec3(.048,.026,.012),bare*.83);
			height-=.0014*bare;
			rough=mix(rough,.62,bare);
		}
		if (part==4 && axis.y>.5) {
			float vessel=length(vec2(point.x-centres.x,point.z-.213));
			float book=length(max(abs(vec2(point.x-centres.y,point.z-.213))-vec2(.134,.079),vec2(0.)));
			float shadow=max(max(display.x,display.y)*(1.-smoothstep(.044,.184,vessel)),
					display.z*(1.-smoothstep(.0,.077,book)));
			ao*=1.-.77*shadow;
			c*=1.-.48*shadow;
		}
		c*=.51+.57*ao;
		NORMAL=relief_normal(VERTEX,NORMAL,grain_uv,texture(timber_n,grain_uv).rg,.39);
	} else if (part==20 || part==21) {
		// A continuous firing band follows the thrown body, not the wall.
		float v=UV.y;
		float h=part==20 ? .42 : .096;
		float row=part==21 ? 1. : floor(tenant*3.999);
		vec2 q=vec2(.008+.984*UV.x,(row+clamp(1.-(v-.103)/.724,.015,.985))*.25);
		vec3 pigment=texture(porcelain,q).rgb;
		float band=smoothstep(.091,.125,v)*(1.-smoothstep(.805,.85,v));
		float ring=1.-smoothstep(.004,.011,min(abs(v-.083),abs(v-.876)));
		c=mix(paint,paint*(pigment*1.05+.017),band*(part==20 ? .99 : .46));
		c=mix(c,vec3(.026,.063,.127),ring*.81);
		c*=.51+.52*grain;
		rough=.197+.17*grain;
		ao=.42+.56*smoothstep(.0,.083,v*h);
		c*=.61+.39*ao;
		height=.00009*grain+.00004*sin(v*h*472.);
		spill=c*vec3(.086,.079,.064)*ao;
	} else {
		c=paint*(.64+grain*1.06);
		if (part==22) {
			c*=.57+.72*UV.y;
			rough=.49;
			spill=c*.155;
		} else if (part==24) {
			c*=.88+.109*sin(91.*UV.y);
			rough=.84;
		} else if (part==27 || part==28) {
			ao=.25;
			c*=.31;
		}
	}
	NORMAL=bump_dd(VERTEX,NORMAL,height,.63);
	if(part<20) {
		// Street bounce is strongest on the outer bevel and dies inside
		// the rebate. Preserve occlusion beneath the projecting sill.
		float reveal=.26+.74*smoothstep(-.004,.084,point.z);
		float return_light=(.84-.44*axis.y)*reveal*ao;
		vec3 bounce=mix(vec3(.284,.252,.216),vec3(.132,.084,.052),lamplight);
		spill+=c*bounce*return_light*(1.-.76*metal);
	}
	ALBEDO=c;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	METALLIC=metal;
	EMISSION=spill;
	AO=ao;
	AO_LIGHT_AFFECT=.45;
}
