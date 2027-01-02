// Physical cladding and recessed opening over the original glass plane.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/bay_grid.gdshaderinc"
#include "res://shaders/vesper/night_palette.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D brick_face : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cast_face : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cast_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D enamel_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 metres;
varying flat float tint;
varying flat float unit;
varying flat float wash;
uniform sampler2DArray facade_print : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D scuffs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D anodised : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying flat int stock;
varying flat int family;
varying flat vec2 layer;
varying flat float wear;
varying flat float sky;
varying vec3 local;
varying vec3 die_normal;
varying flat float lamp;
varying flat vec3 source_white;

float cladding_plane(int kit){
	return kit==1?.178:(kit==5?.189:(kit==3?.165:
		(kit==4?.164:(kit==2?.121:(kit==6?.105:.135)))));
}

void vertex(){
	family=int(INSTANCE_CUSTOM.x);
	stock=int(round(UV2.x));
	float col=INSTANCE_CUSTOM.y, level=INSTANCE_CUSTOM.z, phase=INSTANCE_CUSTOM.w;
	float wing=floor(col/(family==4?2.:4.));
	layer=bay_grid(family,phase,col,level,hash22(vec2(col,phase)).y,wing);
	wear=hash12(vec2(col+phase,level));
	float lease=lease_offset(normalize(MODEL_MATRIX[2].xz))+(family==6?floor(col*.1):wing);
	vec2 circuit=floor_circuit(level,lease,service_plan(phase));
	bool home=family>=3 && family!=6;
	lamp=mix(room_use(level,lease,phase,home),.92,circuit.y)*(1.-.95*circuit.x);
	source_white=mix(room_white(phase,level,home),vec3(1.73,.647,.219),circuit.y);
	die_normal=NORMAL;
	sky=smoothstep(10.,208.,MODEL_MATRIX[3].y);
	unit=UV2.y;
	vec2 bay=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	if(stock==16)UV*=bay;
	if(stock==14 || stock==15){
		// Local exposure comes from the actual sill cross-section. Give
		// neighbouring pieces independent seating and capillary seams.
		float fit=hash12(vec2(unit+phase+col*13.,level));
		VERTEX.z+=(fit-.5)*(stock==14?.014:.006);
		UV.x*=bay.x;
	}
	local=VERTEX;
	vec2 sheet=(VERTEX.xy+.5)*bay+vec2(col*bay.x,level*4.);
	tint=hash11(phase+.17);
	metres=vec3(sheet.x,-sheet.y,VERTEX.z)+vec3(tint*13.,tint*9.,.0);
	wash=hash12(vec2(floor(col*.5)+phase,level*.35));
	// Fold the last few metres of projection behind the original wall.
	// All adjoining tiles sample this distance at the same world point.
	vec3 base=(MODEL_MATRIX*vec4(VERTEX.xy,0.,1.)).xyz;
	float blend=1.-smoothstep(25.,38.,distance(base,CAMERA_POSITION_WORLD));
	// The service riser is a continuous pipe on one out of four piers.
	if((stock==12 || stock==13) && mod(col+phase,4.)!=2.)blend=.0;
	VERTEX.z=mix(-.066,VERTEX.z,blend);
}

void fragment(){
	vec2 uv=vec2(layer.y>.0?UV.x:1.-UV.x,UV.y);
	float dirt=texture(scuffs,local.xy*vec2(2.2,.81)+wear+local.z*1.46).r;
	float gloss=(dirt-.48)*.27;
	bool copper=family==5 || family==3;
	vec3 alloy=copper?vec3(.129,.083,.055):vec3(.082,.098,.116);
	float brightness=.72+.31*sky;
	float ao=.94;
	float metal=.46;
	float rough=.42+gloss;
	vec3 c=alloy;
	vec3 contact=vec3(.0);
	bool brick_backing=stock==0 && (family==1 || family==5);
	if(stock==0 && family!=6 && !brick_backing){
		vec3 print_rgb=texture(facade_print,vec3(uv,layer.x)).rgb;
		c=print_rgb*(.68+.17*sky+.12*wear);
		metal=family==5 || family==1 || family==4?.06:.32;
		rough=.62+gloss;
	}else if(stock==1){
		// Inside returns pick up less light near the glass and the lintel.
		float edge=smoothstep(.027,cladding_plane(family),local.z);
		ao=.31+.68*edge;
		c*=.45+.49*edge;
		rough=.58+gloss;
	}else if(stock==2){
		c*=1.15;
		rough=.28+gloss;
	}else if(stock==3){
		c*=.26;
		ao=.62;
	}else if(stock==4){
		c=mix(vec3(.009,.012,.018),alloy,.085);
		metal=.23;
		ao=.58;
	}else if(stock==5){
		// Continuous backing tray, visible under the projecting sill
		// and through the expansion joints between adjacent pieces.
		c*=.39;
		ao=.48;
		rough=.56+gloss;
	}
	if(stock>=6 || brick_backing){
		// Preserve the scale and phase of the brick courses across floors.
		// The same runoff crosses the edges of the stone, mortar and metal.
		vec2 chart=local_chart(metres,die_normal);
		float leak=texture(scuffs,metres.xy*vec2(.42,.044)).r;
		float dark=1.-smoothstep(.22,.68,leak);
		float depth=local.z-cladding_plane(family);
		vec2 slope;
		float strength;
		if(stock==6 || brick_backing){
			chart*=vec2(.723,.66);
			vec3 face=texture(brick_face,chart).rgb;
			slope=texture(brick_n,chart).rg;
			// Cooler fired brick at the mills, warm brick around the arches.
			c=face*mix(vec3(.46,.58,.68),vec3(.54,.47,.46),float(family==5));
			if(brick_backing)c*=.83;
			rough=.77+.14*dark;
			metal=.015;
			strength=1.04;
		}else if(stock==7 || stock==11 || stock==14){
			chart=chart*.36+vec2(unit*.723,unit*.229);
			vec3 stone=texture(cast_face,chart).rgb;
			slope=texture(cast_n,chart).rg;
			vec3 hue=family==1?vec3(.71,.82,.91):(family==4?vec3(.92,.98,.89):
				(family==3?vec3(.81,.76,.69):vec3(.76,.61,.48)));
			float piece=hash12(vec2(unit,wear));
			c=stone*hue*(.65+.20*piece)*(stock==11?1.27:1.);
			rough=.68+.13*dark;
			metal=.038;
			strength=1.14;
		}else{
			chart*=vec2(.65,.59);
			slope=texture(enamel_n,chart).rg;
			vec3 patina=texture(anodised,chart).rgb;
			vec3 enamel=family==0?vec3(.048,.078,.083):(family==2?vec3(.149,.168,.185):
				(copper?vec3(.106,.066,.048):vec3(.058,.073,.085)));
			c=enamel*(.69+1.5*patina);
			if(stock==10)c*=.51;
			if(stock==9 || stock==16)c*=1.32;
			if(stock==12)c=patina*vec3(.46,.67,.79)+vec3(.026,.034,.048);
			if(stock==13)c=mix(c,vec3(.217,.117,.06),.67);
			metal=stock==12?.57:.46;
			rough=.364+.20*dark;
			strength=.5;
		}
		float face_light=.39+.61*smoothstep(-.65,.69,die_normal.y);
		float side_light=mix(face_light,1.,abs(die_normal.z));
		ao=(.55+.45*smoothstep(.0,.046,depth))*side_light;
		float grain=1.-smoothstep(.009,.095,length(fwidth(chart)));
		if(stock==14 || stock==15){
			float seam=1.-smoothstep(.002,.043,UV.x);
			float groove=1.-smoothstep(-.89,-.27,UV.y);
			float crown=smoothstep(.44,.95,UV.y);
			float nick=crown*smoothstep(.4,.82,dirt+.18*wear)*grain;
			float trace=dark*(.24+.45*seam+.31*groove);
			ao*=1.-.41*seam-.47*groove;
			c*=1.-.43*trace;
			rough+=.085*trace;
			if(stock==14){
				c=mix(c,c*.79+vec3(.096,.091,.079),nick);
				strength+=.56*nick;
			}else{
				c=mix(c,vec3(.21,.20,.19),nick*.47);
				metal+=.30*nick;
				rough-=.16*nick;
			}
		}else if(stock==16 && die_normal.z>.99){
			float radius=length(UV);
			float aa=max(.0006,fwidth(radius));
			float detail=1.-smoothstep(.006,.026,aa);
			float seat=(1.-smoothstep(.016,.021+aa,radius))*detail;
			float screw=(1.-smoothstep(.009,.013+aa,radius))*detail;
			ao*=1.-.69*seat+.42*screw;
			c=mix(c,vec3(.212,.194,.162),screw*.81);
			rough=mix(rough,.26,screw);
		}
		c*=mix(.73,1.05,ao)*(.97+.08*tint-.28*dark-.06*wash);
		NORMAL=relief_normal(VERTEX,NORMAL,chart,slope,grain*strength);
		// The warm window lights its own lintel return and sill underside.
		float return_face=1.-smoothstep(.5,.96,abs(die_normal.z));
		float edge=pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
		contact+=.026*lamp*return_face*source_white;
		contact+=c*(stock==6?.12:.21)*edge;
		brightness*=1.13;
	}else if(stock!=0 || family==6){
		// Unfold the side returns and the sill so their machining grain
		// and oxidation run across the depth, not down a single texel.
		vec2 run=abs(die_normal.z)>.7?local.xy*3.7:
				vec2((abs(die_normal.y)>.65?local.x:local.y)*3.7,local.z);
		vec3 patina=texture(anodised,run*vec2(.67,1.4)+wear).rgb;
		c*=clamp(.61+patina*2.12,vec3(.61),vec3(1.44));
		float lip=stock==5 || stock==4 ? smoothstep(.06,.78,abs(die_normal.z))*
			(1.-smoothstep(.86,1.,abs(die_normal.z))) : .0;
		float reflected=.45+.55*abs(die_normal.y);
		contact+=lip*vec3(.042,.058,.073)*reflected;
		if(stock==1 || stock==5 || stock==3){
			float pool=1.-smoothstep(.05,.34,local.z);
			contact+=.04*lamp*source_white*pool*(.38+.62*dirt);
		}
	}
	// Reflected light falls off along the actual reveal and sill.
	float inward=(1.-smoothstep(.35,.94,abs(die_normal.z)));
	float pickup=(.17+.83*lamp)*(.86-.67*smoothstep(.04,.29,local.z));
	contact+=.046*source_white*pickup*(.67*inward+.48*max(.0,die_normal.y))*ao;
	c*=.68+.66*dirt;
	ALBEDO=c;
	AO=ao;
	AO_LIGHT_AFFECT=.65;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	METALLIC=metal;
	EMISSION=c*vec3(.14,.174,.226)*ao*brightness+contact;
}
