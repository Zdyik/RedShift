shader_type spatial;
#include "res://shaders/emitter.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/street_air.gdshaderinc"
uniform sampler2D stone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pores : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D door : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D hinges : hint_normal,filter_linear_mipmap,repeat_disable;
uniform sampler2D mill : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D mill_normal : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D oxidised : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D spare_door : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 p;
varying vec3 axis;
varying flat vec4 stock;
varying flat float pick;

vec3 hanger_rotate(vec3 v,vec3 hinge,float c,float s){
	return c*v+s*cross(hinge,v)+(1.-c)*hinge*dot(hinge,v);
}

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	stock=CUSTOM0;
	float sag=INSTANCE_CUSTOM.r;
	if(sag>1. && COLOR.a>.0){
		// All six vertices of a ring and any pendant attached to that
		// ring use precisely the same travel, including the lateral wave.
		float id=round(COLOR.a*255.);
		bool lamp=id>100.;
		float line=lamp?0.:floor((id-1.)/20.);
		float t=lamp?(id-100.)/6.:mod(id-1.,20.)/18.;
		vec2 span=vec2(2.4,9.32);
		vec2 side=normalize(vec2(-span.y,span.x));
		vec3 pivot=vec3(span.x*t,7.92,span.y*t-4.66);
		vec2 at=(MODEL_MATRIX*vec4(pivot,1.)).xz;
		vec3 flow=air_wind(at,TIME-.29-.07*line,3.);
		float pressure=dot(street_plane(MODEL_MATRIX,flow.xy),side);
		float phase=dot(street_phase(at),vec2(8.,3.));
		float wave=sin(phase+3.2*t+line*1.63-TIME*2.7);
		float load=pressure*(.78+.24*wave);
		float envelope=4.*t*(1.-t);
		float travel=envelope*load*(line==1.?.032:.087);
		if(lamp){
			// Reconstruct StreetPower._point for the lit cable. Rotate
			// the lens, guards and crimp together about this exact joint.
			float u=2.*t-1.;
			float curvature=min(.117,1.33333*sag*sag/dot(span,span));
			float arch=(1.-u*u)*(1.+curvature*u*u);
			pivot.y-=sag*arch;
			pivot.xz+=side*(.112*arch);
			float swing=-.10*pressure-.061*flow.z*sin(phase+5.6*t-4.92*TIME);
			vec3 hinge=normalize(vec3(span.x,0.,span.y));
			float c=cos(swing),s=sin(swing);
			VERTEX=pivot+hanger_rotate(VERTEX-pivot,hinge,c,s);
			NORMAL=hanger_rotate(NORMAL,hinge,c,s);
		}
		VERTEX.xz+=side*travel;
		VERTEX.y+=.5*travel*travel/sag;
	}
	TANGENT=normalize(cross(abs(NORMAL.y)>.9?vec3(.0,.0,-1.):vec3(.0,1.,.0),NORMAL));
	BINORMAL=cross(NORMAL,TANGENT);
	// Stable material shift across the 192 m origin jumps.
	pick=fract(dot(mod(NODE_POSITION_WORLD.xz,192.),vec2(.113,.317)));
}

float stripe(float d,float w,float px){
	return (1.-smoothstep(max(.0,w-px),w+px,abs(d)))*min(1.,w*2./px);
}
void fragment(){
	int part=int(round(stock.w*32.));
	float px=clamp(.55*length(fwidth(p)),.0003,1.);
	float detail=1.-smoothstep(.045,.18,px);
	vec3 raw=pow(COLOR.rgb,vec3(2.2));
	vec3 col=raw;
	float rough=stock.x;
	float metal=stock.y;
	vec3 a=abs(axis);
	vec2 chart=vec2(a.x>a.z?p.z:p.x,p.y);
	if(a.y>.78)chart=p.xz;
	chart+=vec2(.24,.89)*pick;
	float edge=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
	float lip=(1.-smoothstep(.0,.013+px,edge))*detail;
	float grit=texture(scale_rough,chart*.77).r;
	float contact=.0;
	float height=p.y;
	float boot=1.-smoothstep(.0,.66,height);
	vec3 bounce=vec3(.0);
	float gloss=.0;
	float salt=.0;
	NORMAL_MAP=vec3(.5,.5,1.);
	NORMAL_MAP_DEPTH=.0;
	if(part==1){
		// Frosted cylindrical pendant with a dimmer crimp beneath its cap.
		float collar=smoothstep(.047,.094,abs(UV.y));
		float glass=texture(scale_rough,UV*vec2(4.,2.)).r;
		bounce=led_lens(raw*stock.z*12.,UV,UV2,px,dot(NORMAL,VIEW),pick);
		bounce*=(.89+.17*glass)*(1.-.36*collar);
		col*=.13;
	}else if(part==3 || part==10){
		// Unroll the post. One turn samples a whole period even where
		// the shaft tapers. The narrow raised bands collect soot below.
		bool old=part==10;
		vec2 cast=chart*.4;
		if(a.y<.45 && UV2.y>4.) cast=vec2(UV.x/(6.283185*.17)+pick,UV.y*.44+pick);
		vec3 sand=texture(stone,cast).rgb;
		float flow=texture(scale_rough,cast*vec2(2.,.39)).r;
		vec3 rust=texture(enamel,cast*vec2(2.,.57)).rgb;
		float streak=smoothstep(.54,.82,flow)*(.42+.58*grit);
		float pit=(1.-smoothstep(.03,.21,rust.g))*(old?.445:.21);
		float seam=stripe(mod(height+.39,2.5)-1.25,.011,px)*detail;
		float tide=1.-smoothstep(.39,1.85,height+.55*flow);
		col*=clamp(.21+5.19*sand,.32,1.42)*(.62+.59*flow);
		col=mix(col,vec3(.167,.066,.027)*(.43+rust.g),pit+.29*streak);
		col*=1.-.45*tide-.28*seam;
		contact=max(max(stripe(height-.92,.209,.113),stripe(height-.32,.171,.143)),
				max(stripe(height-5.16,.05,.087),stripe(height-11.01,.11,.096)))*.65;
		contact=max(contact,.71*max(stripe(height-11.702,.14,.074),stripe(height-12.223,.051,.049)));
		rough=clamp(.68+.24*grit-.29*streak,.42,.95);
		NORMAL_MAP=texture(pores,cast).rgb;
		NORMAL_MAP_DEPTH=old?.91:.62;
		// Old ceramic safety transfers, applied on only some posts.
		// Reuse the face of the cabinet decal, without repeating the door.
		float serial=fract(floor(p.x+.249)*.61803+pick*.917);
		if(serial>.48 && height>1.85 && height<2.21){
			vec2 label=vec2(UV.x-.53407+.032*(serial-.7),height-2.033);
			label.y+=label.x*(serial-.62)*.187;
			float margin=max(abs(label.x),abs(label.y))-.106;
			vec2 uv=vec2(.4105,.9195)+clamp(label/.217,vec2(-.5),vec2(.5))*vec2(-.068,.067);
			vec3 film=texture(door,uv).rgb;
			float cover=(1.-smoothstep(-.003-px,.003+px,margin))*(1.-.38*pit-.17*streak);
			col=mix(col,film*(.69+.43*grit),cover);
			rough-=.28*cover;
			NORMAL_MAP_DEPTH*=1.-.76*cover;
		}
	}else if(part==4 || part==13 || part==14){
		// Metric coordinates on a swept jacket. Fade the twist below a
		// pixel, keeping a wet longitudinal highlight on the lit side.
		bool sleeve=part!=4;
		bool swept=!sleeve && UV2.x>900. && UV2.y<.05;
		float turn=swept?UV.x/(6.283185*max(.01,UV2.y)):UV.x*4.;
		vec2 skin_uv=vec2(turn,UV.y*(sleeve?1.6:.47));
		float skin=texture(scale_rough,skin_uv).r;
		float near_cut=1.-smoothstep(.002,.021,px);
		float phase=turn*18.84956-UV.y*15.36;
		float twist=sin(phase)*near_cut;
		float rib=part==14 && UV2.x>900.?stripe(fract(UV.y*13.5)-.5,.075,px*13.5):.0;
		float chalk=smoothstep(.2,.9,axis.y)*(.44+.56*skin);
		float wear=texture(scrapes,skin_uv*vec2(1.,.54)).r;
		col*=.62+.52*skin+.13*twist+.35*chalk;
		col+=vec3(.036,.028,.022)*smoothstep(.25,.65,wear)*detail;
		if(part==14){
			// UV.x is the circumference of this moulded split closure.
			float seam=stripe(UV.x-.228,.007,px);
			float slick=texture(scale_rough,chart*2.).r;
			col*=.59+.75*slick+.39*seam;
			rib+=.44*seam;
			gloss=.11;
		}
		contact=.46*rib;
		rough=clamp(.245+.23*skin+.054*twist+.14*chalk+.19*rib,.24,.69);
		metal=.036;
		gloss+=(.043+.15*pow(abs(axis.y),4.))*(1.-.58*chalk)*detail;
		NORMAL_MAP=vec3(.5+.036*twist,.5+.02*cos(phase)*near_cut,.99);
		NORMAL_MAP_DEPTH=sleeve?.28:.64;
	}else if(part==7){
		float seat=stripe(UV.y+.156,.011,.026)+stripe(UV.y+.084,.01,.021);
		float lip_light=max(stripe(UV.y+.202,.007,px),stripe(UV.y+.132,.006,px));
		float dust=smoothstep(.18,.79,axis.y)*(.31+.69*grit);
		float neck=stripe(UV.y+.059,.019,.017);
		col*=.82+.23*grit+.21*lip_light-.27*dust;
		contact=.56*seat+.26*max(.0,-axis.y)+.21*neck;
		rough=.142+.079*grit+.23*dust;
		gloss=.76-.39*dust;
		CLEARCOAT=.48;
		CLEARCOAT_ROUGHNESS=.14;
	}else if(part==9){
		// Reuse the photographed service-cabinet leaf, including its
		// anodised edge, safety sticker and faded maintenance marks.
		vec2 q=UV/(2.*UV2)+.5;
		vec2 uv=vec2(.504-.247*q.x,.539+.45*q.y);
		vec3 hatch=texture(door,uv).rgb;
		// The second leaf is stored sideways on its sheet. Rotate only
		// this island, retaining its printed warning in the upper corner.
		vec2 alternate=vec2(.746-.364*q.y,.99-.359*q.x);
		float choice=step(.57,fract(floor(p.x-UV.x+.25)*.398034+pick*.71));
		hatch=mix(hatch,texture(spare_door,alternate).rgb,choice);
		float hood=exp2(-18.*(1.-q.y));
		float latch=exp2(-.61*length((q-vec2(.923,.5))*vec2(21.,10.)));
		float joint=exp2(-.86*length(vec2(q.x,abs(q.y-.5)-.294)*vec2(22.,19.)));
		vec3 oxide=texture(oxidised,chart*.79).rgb;
		float pits=smoothstep(.031,.18,oxide.r-oxide.g)*(.12+.31*lip+.67*joint+.23*hood);
		col=mix(hatch*(1.16+.67*grit),oxide,pits);
		contact=clamp(.41*lip+.38*hood+.79*latch+.48*joint,.0,.93);
		rough=.375+.21*grit+.21*pits;
		vec3 fold=texture(hinges,uv).rgb;
		NORMAL_MAP=mix(vec3(1.-fold.xy,fold.z),texture(mill_normal,chart).rgb,choice*.78);
		NORMAL_MAP_DEPTH=.53;
	}else{
		float seed=fract(.313*pick+COLOR.a*.84);
		vec3 sheet=texture(mill,chart*.52).rgb;
		vec2 slope=vec2(.0);
		float score=clamp(.093+2.47*sheet.r,.08,.79);
		col*=.58+.47*grit+.55*score;
		if(part==11){
			float swing=abs(fract(UV.x*(5./(6.283185*.182))+UV.y*2.43)-.5);
			float chevron=1.-smoothstep(.218-3.6*px,.218+3.6*px,swing);
			float border=stripe(abs(UV.y)-.143,.018,px);
			col=mix(col,vec3(.026,.021,.019),max(chevron,border));
			lip=stripe(abs(UV.y)-.15,.023,px);
		}
		float age=part==6?.52:.31;
		worn_coat(chart+seed,age+.32*seed,detail,lip,boot,.0,.86,col,slope,rough,metal);
		if(part==12 && a.y>.69){
			// Flat cap and recessed underside use a planar projection.
			// Sweeping the cylinder UV to a point would make a radial fan.
			vec3 lid=texture(oxidised,p.xz*1.23+pick).rgb;
			col=mix(col,lid*.63,.42);
			slope+=(texture(mill_normal,p.xz*1.23+pick).rg-.5)*.73;
			rough=.41+.17*grit;
			gloss=.31;
			contact=.19*max(.0,-axis.y);
		}else if(part==12){
			// A spun tank with two swaged bands, a rolled gasket, and
			// individual drips below the lid fasteners. UV.x is arc length.
			float cylinder=UV.x/(6.283185*.334);
			vec2 wrap=vec2(cylinder*2.+pick,UV.y*.683);
			float run=texture(scale_rough,wrap*vec2(3.,.34)).r;
			vec3 ox=texture(enamel,wrap).rgb;
			float rib=min(abs(UV.y-.354),abs(UV.y+.363));
			float seam=min(rib,abs(UV.y-.418));
			float bead=stripe(seam,.009,px);
			float shade=exp2(-32.*seam);
			float screw=abs(fract(cylinder*4.+.5)-.5);
			float trail=exp2(-13.*screw-2.7*abs(UV.y-.39))*smoothstep(.43,.86,run);
			salt=clamp(.42*shade+.67*trail+.48*(1.-smoothstep(.02,.15,ox.g)),.0,.92);
			col*=.64+.61*run+.24*grit;
			col=mix(col,vec3(.229,.074,.023)*(.7+.44*grit),salt);
			col*=1.-.64*bead;
			rough=.223+.19*grit+.26*salt;
			metal*=1.-salt;
			gloss=.73-.61*salt;
			CLEARCOAT=.35*(1.-salt);
			CLEARCOAT_ROUGHNESS=.22;
			contact=.67*shade+.17*exp2(-12.*abs(UV.y-.389));
			// Transfer on the actual rolled metal, sharing its normals.
			// The sticker erodes first at the edge where water can get in.
			vec2 label=vec2((cylinder-.25)*2.09858,UV.y+.043);
			label.y+=label.x*(pick-.5)*.09;
			float gap=max(abs(label.x),abs(label.y))-.10;
			float coverage=(1.-smoothstep(-.002-px,.002+px,gap))*detail;
			coverage*=1.-.74*salt*smoothstep(-.036,.001,gap);
			vec2 print_uv=vec2(.4105,.9195)+clamp(label/.20,vec2(-.5),vec2(.5))*vec2(.068,.067);
			col=mix(col,texture(door,print_uv).rgb*(.64+.44*grit),coverage);
			metal*=1.-.84*coverage;
			gloss*=1.-.64*coverage;
			slope*=1.-.76*coverage;
		}else if(part==5||part==8){
			vec2 brushed=chart*vec2(1.84,.93);
			vec3 patina=texture(oxidised,brushed).rgb;
			float pit=smoothstep(.009,.127,patina.r-patina.g);
			float runoff=texture(scale_rough,brushed*vec2(3.,.44)).r;
			float flake=pit*(.20+.28*lip+.17*boot+.33*runoff)*detail;
			col=mix(col*(.61+.37*runoff+.21*score),patina*vec3(.69,.51,.39),flake);
			// Recessed seat under a hex nut, plus rain carried down a
			// bent flange. Only round end faces carry a radial footprint.
			if(UV2.x<.09 && UV2.y<.09 && abs(UV2.y-UV2.x)<.00001){
				float rho=length(UV)/max(UV2.x,.001);
				contact=max(contact,.49*exp2(-8.*abs(rho-.748))*detail);
			}
			if(UV2.x>.48 && UV2.x<2. && UV2.y<.11){
				float saddle=abs(UV.x)-.808;
				contact=max(contact,.77*stripe(saddle,.105,.037));
				col*=1.-.26*stripe(saddle,.121,.046)*runoff;
			}
			rough+=.21*flake;
			metal*=1.-.91*flake;
			slope+=(texture(mill_normal,brushed).rg-.5)*(.73+.41*flake);
			gloss=.33*(.53+grit)*(1.-flake);
		}
		NORMAL_MAP=vec3(.5+.43*slope,.96);
		NORMAL_MAP_DEPTH=.76;
		contact=max(contact,.19*(1.-smoothstep(.0,.026,edge))*(1.-lip));
	}
	contact=max(contact,boot*.78);
	float rim=1.-clamp(dot(NORMAL,VIEW),.0,1.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 world=(MODEL_MATRIX*vec4(p,1.)).xyz;
	float coat=(.026+.063*metal+.136*pow(rim,3.))*(1.-rough*.78);
	bounce+=night_reflection(ray,world,rough)*(coat+.17*gloss)*(.51+.49*detail);
	if(gloss>.0){
		// Warm, low storefront light on the wet facing edge, with the
		// broad blue reflection of the opposite facade above it.
		float window=exp2(-52.*pow(abs(ray.y+.27),2.)-15.*pow(abs(ray.x-.3),2.));
		float sky=exp2(-39.*pow(abs(ray.y-.24),2.)-11.*pow(abs(ray.z+.48),2.));
		bounce+=gloss*(.61+.56*grit)*(vec3(.248,.174,.078)*window+vec3(.074,.155,.243)*sky);
		bounce+=col*gloss*vec3(.13,.112,.089);
	}
	bounce+=col*vec3(.098,.087,.072)*max(.0,-axis.y);
	RADIANCE=vec4(vec3(.041,.054,.07),.62+.17*max(.0,-axis.y)-.4*gloss);
	ALBEDO=col*(1.-.56*contact);
	ROUGHNESS=clamp(rough,.14,.95);
	METALLIC=clamp(metal,.0,.9);
	AO=1.-contact;
	AO_LIGHT_AFFECT=.58;
	EMISSION=bounce*(1.-contact);
}
