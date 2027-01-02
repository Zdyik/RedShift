shader_type spatial;
#include "res://shaders/emitter.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/motor_finish.gdshaderinc"
#include "res://shaders/vesper/traffic_crush.gdshaderinc"
varying float crushed;
uniform sampler2D base_scan : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D coat_scan : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grit_scan : filter_linear_mipmap, repeat_enable;
uniform int model;
uniform bool distant;
uniform vec3 factory;
uniform vec2 steering_axle; // half track, wheelbase (metres)
uniform vec3 wheel_centres; // front Z, rear Z and tyre radius in metres
uniform bool heritage_graphics = true;
varying vec3 p;
varying vec3 axis;
varying vec3 paint;
varying vec3 stock;
varying flat int kind;
varying flat vec3 state; // in traffic, braking, stable plate code
varying flat float indicator;
varying vec3 spindle;

void vertex() {
	p=VERTEX;
	axis=NORMAL;
	kind=int(CUSTOM0.w*32.+.5);
	stock=CUSTOM0.xyz;
	float progress=abs(INSTANCE_CUSTOM.a);
	vec3 coat=INSTANCE_CUSTOM.rgb;
	float serial=floor(coat.r/6.);
	coat.r-=6.*serial;
	indicator=step(3.5,coat.r)*2.-step(1.5,coat.r);
	coat.r=clamp(coat.r-2.*step(1.5,coat.r)-2.*step(3.5,coat.r),.0,1.);
	// Green stores 2 * steering notch plus the original paint channel.
	// Decode before hashing the registration so it stays fixed through turns.
	float notch=clamp(floor(.5*coat.g+.25),.0,16.);
	coat.g=clamp(coat.g-2.*notch,.0,1.);
	float scar=floor(.5*coat.b+.25);
	coat.b=clamp(coat.b-2.*scar,0.,1.);
	crushed=0.;
	if(scar!=0. && (kind<9 || kind>11) && kind!=21){
		vec3 bent=VERTEX;
		crushed=fold_panel(bent,damage_patch(scar));
		VERTEX=bent;
		if(INSTANCE_CUSTOM.a<0.)indicator=sign(p.x);
	}
	if(kind==20 && progress<.0001)VERTEX=vec3(.0);
	state=vec3(step(.0001,progress),1.-step(0.,INSTANCE_CUSTOM.a),
		hash13(vec3(serial,float(model),81.))*213.);
	spindle=vec3(.0);
	if(kind>=9 && kind<=11) {
		// The axle travels with the body. Travel is signed only to flag
		// braking. Keep the same rotational phase while coasting to a halt.
		spindle=vec3(.0,p.yz-UV2);
		float angle=-max(.0,progress-1.)/max(.05,UV2.x);
		mat2 rot=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		float tyre=float(kind==9)*smoothstep(.98,1.,length(spindle.yz)/max(.05,UV2.x));
		VERTEX.yz=UV2+rot*spindle.yz*(1.+.014*tyre);
		NORMAL.yz=rot*NORMAL.yz;
		// The shadow from the wheel arch stays above the spindle.
		// The tread pattern itself remains in the undeformed chart.
		if(kind==9)axis=NORMAL;
		float patch=1.-smoothstep(.0,.042,VERTEX.y);
		VERTEX.x+=.003*tyre*patch*sign(p.x);
		VERTEX.y=max(.0,VERTEX.y);
		// Fixed height in wheel space for the broad reflections. Unlike
		// tread and tool marks these should never spin with the wheel.
		spindle.x=(VERTEX.y-UV2.x)/max(.05,UV2.x);
	}
	if(((kind>=9 && kind<=11) || kind==21) && UV2.y<.0 && notch>.0 && indicator!=.0){
		// Apply a small Ackermann turn after roll. The caliper yaws with
		// the upright, but does not inherit the rotor's spin. Inner and
		// outer wheels aim for one turning centre behind the front axle.
		vec2 pivot=vec2(sign(p.x)*steering_axle.x,UV2.y);
		float steer=indicator*notch*((model==3 || model==6 || model==13 || model==14)?.1:.13)/16.;
		vec2 cs=normalize(vec2(max(.1,steering_axle.y-pivot.x*steer),steering_axle.y*steer));
		mat2 yaw=mat2(cs,vec2(-cs.y,cs.x));
		VERTEX.xz=pivot+yaw*(VERTEX.xz-pivot);
		NORMAL.xz=yaw*NORMAL.xz;
	}
	paint=pow(kind==8 ? coat : COLOR.rgb,vec3(2.2));
	if(kind==8){
		// Vary the base independently of the clear coat. The colour
		// code stays stable on both sides of the mesh-detail switch.
		float tint=hash11(serial+57.)-.5;
		float light=hash11(serial+31.)-.5;
		paint=clamp(paint*(1.+light*.32+vec3(.17,.035,-.16)*tint),vec3(.001),vec3(.985));
	}
}

void fragment() {
	vec3 panel=paint;
	float r=stock.x;
	float metal=stock.y;
	bool painted=kind==8 || kind==22;
	float lacquer=painted ? 1. : 0.;
	float grit=.0;
	float cavity=.0;
	float pixel=max(.00001,.57*length(fwidth(p)));
	float focus=1.-smoothstep(.005,.054,pixel);
	float facing=clamp(dot(NORMAL,VIEW),0.,1.);
	float arch=.0;
	float rim=pow(1.-facing,3.4);
	vec2 chart=local_chart(p,axis);
	vec3 stamp=vec3(.0);
	float wear=hash11(state.z+11.3);
	float silt=.0;
	if(kind==8 && heritage_graphics)panel=motor_livery(panel,p,axis,model,state.z,pixel);
	// Selected factory GT finishes carry an off-centre pair beneath
	// the lacquer. Use metres so the widths survive an LOD change.
	if(heritage_graphics && model==1 && kind==8 && paint.r>.18 && axis.y>.59){
		float band=abs(p.x-.207);
		float ink=1.-smoothstep(.093-pixel,.093+pixel,band);
		float pin=1.-smoothstep(.006-pixel,.006+pixel,abs(band-.113));
		float hood=1.-smoothstep(-1.296-pixel,-1.288+pixel,p.z);
		float deck=smoothstep(1.584-pixel,1.592+pixel,p.z);
		float reach=max(hood,deck);
		vec3 satin=mix(vec3(.009,.014,.021),paint,.073);
		panel=mix(panel,satin,ink*reach);
		panel=mix(panel,vec3(.64,.49,.284),pin*reach);
	}
	if(!distant && (painted || kind==0 || kind==16)){
		// Dirt kicked up from the road collects on sills and valances.
		// The normal map only disturbs the base layer at this scale.
		vec2 uv=chart*.72+vec2(wear,state.z*.37);
		float metal_grain=clamp((texture(base_scan,uv).g-.067)*5.,-.41,.47);
		float finish=texture(grit_scan,uv).r-.661;
		vec2 etched=texture(coat_scan,uv).xy;
		bool work=model==2 || model==3 || model==6 || model==8 || model==13 || model==14;
		wear=work?.56+.44*wear:((model==10 || model==16 || model==4)?.06+.26*wear:.19+.66*wear);
		float damp=1.-smoothstep(.092,work?.61:.43,p.y);
		float dust=(vnoise2(chart*vec2(115.,12.))-.5)*focus;
		grit=clamp(.15+.81*finish-.29*metal_grain+dust*.21,.0,work?.47:.29)*damp*focus;
		silt=motor_silt(p,axis,wheel_centres,wear,pixel)*focus;
		grit=clamp(grit+silt,.0,.83);
		float pressure=(mix(.055,.009,lacquer)+grit*.19)*focus;
		panel*=1.+pressure*metal_grain;
		panel=mix(panel,vec3(.067,.049,.031),.18*grit);
		r+=finish*pressure+.21*grit;
		metal*=1.-.31*grit;
		NORMAL=relief_normal(VERTEX,NORMAL,uv,etched,pressure);
		if(painted){
			panel=mix(panel,vec3(.118,.091,.073),clamp(.79*silt,.0,.57));
			// A small amount of waviness in the clear film broadens
			// reflected shop windows without breaking the press lines.
			float wave=vnoise2(chart*vec2(4.8,7.2)+wear);
			NORMAL=bump_dd(VERTEX,NORMAL,(wave-.5)*.00092*focus,1.);
			r+=.043*wear+.088*silt;
			// Darker basecoat near the rocker. Leave the highlights free
			// to roll across the clear top layer instead of tinting them.
			float flank=smoothstep(.38,.87,abs(axis.x));
			float shadow=(1.-smoothstep(.15,.67,p.y))*.24;
			panel*=.949-.045*flank-shadow;
			float saturation=dot(panel,vec3(.2126,.7152,.0722));
			panel=max(vec3(.0),mix(vec3(saturation),panel,1.091));
			r-=work?.031:.068;
			metal+=work?.024:.061;
			// A fine metallic base under a smoother tinted clear coat.
			// Fade flakes below pixel resolution so distant paint cannot crawl.
			float glint=1.-smoothstep(.00053,.0027,pixel);
			float grain=hash12(floor(chart*941.));
			vec3 view_car=normalize(VIEW*(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)));
			float flecks=pow(max(.0,cos(grain*34.+dot(view_car,vec3(6.,12.,3.)))),24.);
			float mica=smoothstep(.42,.91,grain)*flecks*glint;
			float peel=(vnoise2(chart*438.)-.5)*glint;
			panel*=1.+.31*mica+.044*peel;
			panel+=vec3(.071,.079,.092)*mica;
			panel=mix(panel,panel.zyx,.035*rim);
			r=clamp(r+.044*peel-.092*mica,.135,.8);
			NORMAL=bump_dd(VERTEX,NORMAL,.000082*peel,1.);
		} else if(kind==16) {
			float weave=motor_twill(chart,pixel);
			panel*=.18+weave;
			r=clamp(r+.25*(.87-weave),.18,.71);
		}
	} else if(!distant && kind==9) {
		vec3 surface=motor_rubber(spindle,axis,UV,pixel,UV2.x,model);
		panel*=surface.x;
		r+=surface.z;
		NORMAL=bump_dd(VERTEX,NORMAL,surface.y,1.);
		arch=smoothstep(.14,.68,axis.y);
	} else if(!distant && kind==11) {
		vec3 disc=motor_disc(spindle.yz,pixel,model);
		panel*=disc.x;
		r+=disc.z;
		NORMAL=bump_dd(VERTEX,NORMAL,disc.y,1.);
		arch=.64;
	} else if(!distant && kind==10) {
		float cut=1.-smoothstep(.001,.004+pixel,abs(length(spindle.yz)-UV2.x*.58));
		float gloss=.074*(vnoise2(chart*75.)-.5);
		r+=gloss-.062*cut;
		panel*=1.+.33*cut;
		if(UV.y< -1.99){
			float flank=smoothstep(.62,.98,abs(UV.x));
			float machined=1.-smoothstep(.084,.28,abs(UV.x+.48));
			float core=1.-smoothstep(.0,.22,-2.-UV.y);
			panel*=1.-.74*flank-.26*core;
			panel=mix(panel,vec3(.68,.727,.749),machined*(model==1?.252:.386));
			r=clamp(r+.156*flank-.062*machined,.11,.52);
			if(model==0 || model==6 || model==2){
				float slot=length(vec2((UV.x-.16)*.92,(UV.y+2.62)*1.12));
				panel*=.29+.71*smoothstep(.224,.281,slot);
			}
		}
	} else if(!distant && kind>=14 && kind<=19 && min(UV2.x,UV2.y)>.018) {
		vec2 q=.5+.5*UV/max(UV2,vec2(.001));
		vec2 edge=min(q,1.-q)*UV2*2.;
		float border=1.-smoothstep(.001,.006+pixel,min(edge.x,edge.y));
		if(kind==14) {
			float ink=motor_print((q-vec2(.52,.49))*vec2(1.12,.89)+.5,7.,0,state.z);
			float rail=1.-smoothstep(.089,.092,q.x);
			panel=mix(vec3(.009,.021,.039),vec3(.027,.18,.33),rail);
			panel=mix(panel,vec3(.66,.78,.89),ink);
			panel=mix(panel,vec3(.21,.27,.32),border);
			stamp=ink*vec3(.39,.45,.47);
		} else if(kind==15) {
			float ink=motor_print((q-.5)*vec2(1.37,.83)+.5,4.,1,.0);
			panel=mix(vec3(.91,.43,.057),vec3(.005,.008,.012),ink);
			stamp=panel*(1.-.86*border)*(1.22+.23*cos(q.x*32.));
		} else if(kind==17) {
			float tile=mod(floor(UV.x/.0455)+floor(2.*q.y),2.);
			panel=mix(vec3(.008,.013,.018),vec3(.72,.68,.51),tile);
			panel*=.88+.12*focus;
		} else if(kind==18) {
			bool cold=model==13;
			float first=motor_print((q-vec2(.55,.61))*vec2(1.35,1.37)+.5,6.,cold?4:2,.0);
			float second=motor_print((q-vec2(.708,.212))*vec2(2.53,3.35)+.5,5.,cold?5:3,.0);
			vec2 xy=(q-vec2(.125,.53))*vec2(4.15,1.);
			float badge=1.-smoothstep(.068,.084,abs(abs(xy.x)-.104-.47*xy.y));
			badge*=1.-smoothstep(.23,.251,abs(xy.y));
			if(cold){
				vec2 uv=xy*vec2(1.,1.31);
				float theta=atan(uv.y,uv.x);
				badge=motor_band(length(uv)-.155-.054*cos(theta*6.),.022,pixel*2.);
			}
			panel=mix(cold?vec3(.014,.082,.125):vec3(.019,.048,.071),vec3(.79,.86,.81),max(first,second));
			panel=mix(panel,cold?vec3(.12,.692,.81):vec3(.94,.215,.028),badge);
			panel*=.93+.13*vnoise2(chart*vec2(61.,4.));
		} else if(kind==19){
			float honey=motor_grille(UV,pixel);
			panel=mix(vec3(.0018,.0028,.0045),vec3(.068,.079,.094),honey);
			cavity=1.-honey;
			NORMAL=bump_dd(VERTEX,NORMAL,-.0031*cavity,1.);
		}
	}
	vec4 water=vec4(.0);
	float cap_pixel=mix(pixel,min(pixel,length(VERTEX)*.00061),smoothstep(.44,.91,axis.y));
	if(!distant && (painted || (kind==0 && metal>.31)) && cap_pixel<.009 && axis.y>-.26 && stock.z<.01){
		bool top=axis.y>max(abs(axis.x),abs(axis.z));
		bool side=abs(axis.x)>abs(axis.z) && !top;
		vec2 m=chart+vec2(2.33*paint.r,.29*paint.b);
		float exposure=smoothstep(-.26,.04,axis.y)*(1.-.71*grit);
		water=beaded_rain(m,pixel,TIME*(1.+state.x),top?.0:.74,exposure*(1.-.35*state.x));
		float dew=motor_dew(m,cap_pixel,water,TIME*(1.+state.x));
		stamp+=mix(vec3(.108,.099,.086),vec3(.47,.43,.38),float(top))*dew*exposure;
		if(water.z>.001){
			vec3 u=side?(VIEW_MATRIX*MODEL_MATRIX)[2].xyz:(VIEW_MATRIX*MODEL_MATRIX)[0].xyz;
			vec3 v=top?(VIEW_MATRIX*MODEL_MATRIX)[2].xyz:(VIEW_MATRIX*MODEL_MATRIX)[1].xyz;
			vec3 delta=wet_tilt(NORMAL,u,v,water.xy);
			NORMAL=normalize(NORMAL+delta*water.z*1.48);
		}
		panel*=1.-.17*water.z-.054*water.w;
		r=mix(r,.078,max(.4*water.w,water.z));
	}
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 reflected=vec3(0.);
	// Do not put an unoccluded, blue sky over the street probe a second time.
	RADIANCE=vec4(.018,.021,.024,.96);
	if(distant && (painted || kind==0 || kind==10)){
		// Match the broad bands of sky and warm kerb at the transition.
		// Fine shop reflections are smaller than a pixel at this distance.
		float sky=smoothstep(-.04,.55,ray.y);
		float horizon=exp2(-abs(ray.y-.08)*9.);
		vec3 arc=vec3(.021,.043,.075)*sky+vec3(.066,.036,.019)*horizon;
		reflected=arc*(.45+.79*rim+.36*metal);
	}
	if(!distant && (painted || metal>.31)) {
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float gloss=clamp(1.-r,.0,1.);
		float film=painted?.098+.26*r:(kind==10?r+.175:r);
		vec3 env=motor_env(ray,world,MODEL_MATRIX[3].y,film,pixel);
		float f0=.044+.37*rim+.16*water.z+.043*water.w;
		if(painted){
			// Tinted metallic base under a colourless dielectric varnish.
			vec3 varnish=vec3(f0)+sqrt(panel)*(.155*metal+.041);
			vec3 shop=motor_horizon(ray,world,p,axis,r,rim);
			reflected=env*varnish*(.26+gloss)+shop*(.27+.17*rim)*(.53+.47*sqrt(panel));
			reflected+=max(vec3(.0),shop-.15)*(.14+.54*rim);
		}else{
			reflected=env*(vec3(f0)+.56*metal*sqrt(panel))*gloss;
		}
		reflected*=(1.-.88*cavity)*(1.-.82*grit);
		if(kind==10){
			float high=exp2(-abs(spindle.x-.38)*7.2);
			float low=exp2(-abs(spindle.x+.53)*10.3);
			vec3 edge=vec3(.168,.186,.214)*high+.67*vec3(.213,.125,.074)*low;
			reflected=(reflected+edge)*(.23+.81*sqrt(panel));
			float shoulder=smoothstep(.26,.62,spindle.x);
			float ground=1.-smoothstep(-.7,-.29,spindle.x);
			panel*=.38+.18*shoulder+.15*high;
			reflected+=sqrt(panel)*(.075*high+.026*ground)*vec3(1.,.95,.86);
		}
		if(kind==11)reflected*=.25;
	}
	if(painted){
		float dye=smoothstep(.1,.48,panel.r-panel.g)*(1.-smoothstep(.08,.44,panel.g));
		panel*=vec3(.83,.766,.714)*(1.-.43*dye);
		if(model==9)panel*=mix(vec3(1.),vec3(.96,.61,.68),dye);
		float lower=1.-smoothstep(.16,.82,p.y);
		panel*=1.-lower*.26;
		reflected*=1.-.17*lower;
	}
	ALBEDO=panel;
	METALLIC=metal;
	if(kind==9)SPECULAR=.36;
	ROUGHNESS=filtered_roughness(clamp(r,.106,.92),NORMAL);
	CLEARCOAT=(.21*metal+.81*lacquer)*(1.-grit)*(1.-cavity)*(1.-.21*wear);
	CLEARCOAT_ROUGHNESS=.102+.044*wear+.35*grit-.046*water.z;
	vec3 lamp=panel*(stock.z*11.);
	if(stock.z>.001) {
		bool red=p.z>.7 && panel.r>panel.b*2. && panel.r>panel.g*4.;
		bool white=p.z<-.8 && panel.b>panel.r*.51;
		if(red)lamp*=.31+.57*state.x+1.92*state.y;
		if(white)lamp*=.31+.69*state.x;
		if(model==14 && p.y>2.29){
			float phase=fract(TIME*1.16+state.z);
			lamp*=.055+1.93*motor_band(phase-.123,.065,.034)+1.59*motor_band(phase-.328,.058,.032);
		}
		float drive=max(.001,max(max(lamp.r,lamp.g),lamp.b));
		if(!distant){
			bool strip=max(UV2.x,UV2.y)<900. && min(UV2.x,UV2.y)*1.9<max(UV2.x,UV2.y);
			if(strip)lamp=motor_guide(lamp,UV,UV2,pixel,facing,red);
			else lamp=led_lens(lamp,UV,UV2,pixel,facing,paint.b);
			if(white){
				// The return of the projector bowl is strongest down its axis.
				float beam=pow(facing,11.);
				float radius=length(UV)/max(.002,UV2.x);
				float rim_glint=exp(-78.*pow(abs(radius-.71),2.));
				float optic=step(.965,min(UV2.x,UV2.y)/max(.001,max(UV2.x,UV2.y)));
				lamp*=.79+.91*beam+optic*focus*(.69*rim_glint+1.16*exp(-6.*radius*radius));
			}
		}
		// Dual-function amber outer lenses. Preserve the inner stop
		// lamps while braking through a turn. Vehicle forward is -Z.
		if(indicator*p.x>.49 && (red || white || panel.r>panel.b*2.)){
			float pulse=smoothstep(.34,.56,sin(TIME*9.42));
			// Wide-body work lights use a vertical stack. Keep the bottom
			// bars red when the upper pair signals. Round lamps retain
			// their white projector while their outside arc flashes.
			bool stack=model==2 || model==3 || model==6 || model==13 || model==14;
			float cut=(model==5 || model==8 || model==17)?.535:(stack?.788:.674);
			float outboard=smoothstep(cut,cut+.024,abs(p.x));
			if(stack && red && !distant)outboard=smoothstep(.852,.886,p.y);
			// A shared lens keeps exactly the same diffuser, down to the
			// position of every diode, when its second die lights amber.
			float segment=max(max(lamp.r,lamp.g),lamp.b)/drive;
			lamp=mix(lamp,vec3(4.16,1.07,.023)*(.044+.956*pulse)*segment,outboard);
		}
		ALBEDO*=.16;
		ROUGHNESS=.193+.07*grit;
		CLEARCOAT=.56;
	}
	if(kind==23){
		// Shelter rises towards the centre of the chassis. The road
		// throws cool light up into the exposed edge of the skid plate.
		float reach=smoothstep(1.,2.17,abs(p.z));
		float scatter=(texture(grit_scan,chart*2.43).r-.62)*focus;
		float reveal=clamp(.53+.28*reach+.82*scatter,.26,1.04);
		ALBEDO*=reveal;
		ROUGHNESS=clamp(ROUGHNESS+.11+.26*scatter,.31,.89);
		CLEARCOAT=0.;
		cavity=.68-.43*reach;
		reflected*=.31*reveal;
		stamp+=panel*(vec3(.019,.035,.047)+vec3(.067,.046,.035)*reach)*reveal;
		float rear=smoothstep(.74,2.,p.z)*smoothstep(.09,.61,abs(p.x));
		stamp+=vec3(.079,.009,.003)*rear*(.17*state.x+.84*state.y)*reveal;
	}
	if(crushed>.035){
		float mark=smoothstep(.035,.6,crushed);
		float abrasion=texture(grit_scan,vec2(p.x+p.z*.6,p.y*6.7)*1.6).r;
		float exposed=mark*smoothstep(.26,.68,abrasion+.14*mark);
		if(painted){
			ALBEDO=mix(ALBEDO,vec3(.21,.18,.16)*(.13+abrasion),exposed);
			METALLIC=mix(METALLIC,.78,exposed);
			ROUGHNESS=mix(ROUGHNESS,.65,exposed);
			CLEARCOAT*=1.-exposed;
		}
		lamp*=1.-.94*mark;
		reflected*=1.-exposed*.77;
	}
	EMISSION=reflected+panel*(painted?.041:.032)+lamp+stamp;
	AO=1.-.75*cavity-.54*arch;
	AO_LIGHT_AFFECT=.69;
}
