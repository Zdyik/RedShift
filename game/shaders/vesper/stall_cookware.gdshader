shader_type spatial;
#include "res://shaders/task_lighting.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"
uniform sampler2D burnish : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scale : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D scoring : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying flat vec3 stock;
varying flat int part;
varying vec3 face;

void vertex(){
	p=VERTEX;
	stock=CUSTOM0.xyz;
	part=int(CUSTOM0.w*32.+.5);
	face=NORMAL;
}

void fragment(){
	float id=round(p.x/.592);
	vec3 spot=p-vec3(id*.592,.0,-.056);
	vec3 ink=pow(COLOR.rgb,vec3(2.2));
	float matte=stock.x;
	float metal=stock.y;
	vec3 glow=ink*stock.z*5.8;
	float ao=1.;
	float px=length(fwidth(p));
	float detail=1.-smoothstep(.003,.016,px);
	mat3 view_axes=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	float patina=texture(burnish,(p.xy+p.z*.73)*vec2(1.8,3.8)).r;
	if(is_drink(UV2)){
		vessel_surface(UV,UV2,id*.37+.56,VERTEX,VIEW,NORMAL,ink,matte);
		glow+=ink*vec3(.33,.18,.079);
	}else if(part==3){
		// Continuous around the circumference and different on each pot.
		vec2 chart=vec2(UV.x*1.336,UV.y)+vec2(.247,.314)*id;
		vec2 q=chart*vec2(3.,1.62);
		float soot=texture(scale,q).g;
		float smudge=texture(burnish,chart*vec2(4.7,.47)).r;
		float scrape=texture(scoring,chart*vec2(.85,1.18)).r;
		float tint=texture(burnish,q*vec2(.49,4.7)).r;
		float bottom=1.-smoothstep(.082,.238,spot.y+.064*(tint-.51));
		float charred=bottom*smoothstep(.096,.7,.33+smudge-.65*soot-.42*tint);
		ink*=mix(vec3(1.),vec3(.69,.414,.231),bottom);
		ink*=.34+.43*tint+.15*smudge+.218*scrape;
		ink=mix(ink,vec3(.062,.033,.021),charred*.91);
		metal*=1.-charred*.71;
		matte+=.16*charred+.11*(smudge-.56)+.03*scrape;
		float lift=id<-.5?.383:(id<.5?.292:.412);
		float side=1.-smoothstep(lift-.03,lift-.009,p.y);
		side*=smoothstep(.121,.159,p.y);
		vec3 tan_x=view_axes*vec3(-face.z,.0,face.x);
		vec3 tan_y=view_axes[1];
		// Small overlapping hammer strikes in staggered rows, plus a
		// stretched film of condensed steam on the upper wall.
		vec2 die=chart*vec2(38.91,43.8);
		die.x+=.5*mod(floor(die.y),2.);
		float phase=vessel_hash(floor(die));
		vec2 d=fract(die)-.5+vec2(.038,-.016)*(phase-.5);
		vec2 ripple=d*(1.-smoothstep(.31,.581,length(d)))*(.19+.149*phase);
		vec2 cell=chart*vec2(127.,88.);
		vec2 drop=fract(cell)-.5;
		float wet=vessel_hash(floor(cell));
		float bead=(1.-smoothstep(.12,.23,length(drop)))*step(.751,wet)*smoothstep(.14,.35,p.y);
		vec2 tilt=side*(ripple+bead*drop*2.76)+vec2(smudge-.5,tint-.5)*.064;
		NORMAL=normalize(NORMAL+detail*(tan_x*tilt.x+tan_y*tilt.y));
		matte-=bead*.14*detail;
		float salt=texture(burnish,chart*vec2(23.,6.)).r;
		float scar=smoothstep(.461,.693,.34*salt+.49*smudge+.27*tint)*bottom;
		ink=mix(ink,vec3(.48,.356,.193),scar*.57);
		// Cast contact below each handle, around both spigots and the
		// bearing surface beneath the lid. Angles match the steel dies.
		float turn=id<-.5?1.031:(id<.5?-.482:1.893);
		float side_pos=dot(spot.xz,vec2(cos(turn),-sin(turn)));
		vec2 jamb=vec2(abs(side_pos)-.062,p.y-lift+.067);
		float tab=length(max(abs(jamb)-vec2(.019,.032),vec2(.0)));
		ao*=.24+.76*smoothstep(.0,.016,tab);
		ao*=.72+.28*smoothstep(.0,.07,tab);
		float tap=id>.0?-.37:.28;
		float seal=distance(spot,vec3(.204*sin(tap),.155,.204*cos(tap)));
		if(abs(id)>.5)ao*=.18+.82*smoothstep(.039,.075,seal);
		ao*=.28+.72*smoothstep(.07,.151,spot.y);
		glow+=vec3(.113,.037,.007)*bottom*bottom*(.23+.61*tint);
		glow+=vec3(.62,.34,.16)*bead*(1.-smoothstep(.0,.11,length(drop-vec2(.0,.129))));
	}else{
		ink*=.59+.41*patina;
		if(p.y>.294 && abs(id)<.5){
			float fleck=texture(burnish,p.xz*vec2(4.,6.)).r;
			ink*=.39+.63*fleck;
			NORMAL=normalize(NORMAL+view_axes[0]*(fleck-.5)*.16);
			ao*=.48+.52*smoothstep(.011,.037,length(vec2(abs(p.x)-.054,p.z+.056)));
		}
		ao*=.47+.53*smoothstep(.0,.028,p.y);
	}
	if(metal>.2){
		// Reflection of the serving pass, warm hood and cool exterior.
		vec3 r=reflect(-VIEW,NORMAL)*view_axes;
		float edge=clamp(1.-dot(VIEW,NORMAL),.0,1.);
		float spread=.18+.76*matte;
		float heat=exp2(-3.*pow(abs(r.x+.37*id)/spread,2.)-.86*pow(abs(r.y-.33)/spread,2.));
		float cold=exp2(-4.2*abs(r.x-.83)-1.61*abs(r.y-.02));
		float bar=exp2(-10.*abs(r.y-.49))*(.33+.67*max(.0,r.z));
		vec3 room=vec3(1.,.457,.121)*(heat*1.43+bar*.58)+vec3(.26,.54,.84)*cold;
		glow+=room*metal*(.084+ink*1.21)*(.31+.88*patina)*(1.-.52*matte+.53*edge);
	}
	vec4 bounce=vec4(.0);
	if(beam_count>0){
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		mat3 frame=mat3(INV_VIEW_MATRIX);
		bounce=local_return(world,frame*NORMAL,frame*VIEW,ink,metal,matte,ao);
	}
	ALBEDO=ink;
	ROUGHNESS=clamp(matte,.071,.91);
	METALLIC=metal;
	AO=ao;
	AO_LIGHT_AFFECT=.46;
	EMISSION=(glow+ink*vec3(.13,.089,.043)*(1.-.72*bounce.a))*ao+bounce.rgb;
}
