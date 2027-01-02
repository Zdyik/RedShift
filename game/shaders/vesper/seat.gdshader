shader_type spatial;
#include "res://shaders/vesper/street_cast.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_contact.gdshaderinc"
uniform sampler2D grain : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain_n : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain_r : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 axis;
varying flat vec3 paint;
varying flat vec4 stock;
varying flat vec3 district;
varying flat float seed;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	stock=CUSTOM0;
	district=INSTANCE_CUSTOM.rgb;
	paint=pow(COLOR.rgb,vec3(2.2));
	seed=hash12(mod(MODEL_MATRIX[3].xz,vec2(192.))+.371);
}

// For a seat inside the plaza the nearest shop fronts are one road
// farther away. Intersect the reflected ray with those four facades,
// broadening the windows with roughness and distance. The 192 m frame
// is unchanged when the city shifts its origin.
vec3 plaza_glass(vec3 world,vec3 ray,float rough){
	vec2 p0=mod(world.xz,192.)-96.;
	vec2 distance_m=(vec2(110.)-p0*sign(ray.xz))/max(vec2(.001),abs(ray.xz));
	float travel=min(distance_m.x,distance_m.y);
	vec3 sky=night_reflection(ray,world,rough);
	vec2 at=p0+travel*ray.xz;
	float x=distance_m.x<distance_m.y?at.y:at.x;
	float height=world.y+ray.y*travel;
	float elevation=smoothstep(-1.,1.,height)*(1.-smoothstep(36.,72.,height));
	float blur=clamp(rough*rough*travel*.36,.07,2.);
	float floor_band=abs(mod(height+.75,3.76)-1.88);
	float facade=smoothstep(.0,1.,.5+.5*sin(x*.273+.37*floor(height/3.76)));
	float lit=1.-smoothstep(.29,.731+blur,floor_band);
	float strip=exp2(-abs(height-4.1)*2.3/(.6+blur));
	float spacing=exp2(-abs(mod(x+3.,11.8)-5.9)*1.64/(.69+blur));
	vec3 tint=mix(vec3(.83,.371,.107),vec3(.047,.265,.417),facade);
	return sky+elevation*(lit+1.24*strip)*(.14+1.18*spacing)*tint/(.49+blur);
}

void fragment(){
	float px=length(fwidth(p));
	float near_field=1.-smoothstep(.008,.053,px);
	float macro=1.-smoothstep(.001,.005,px);
	vec3 n=normalize(axis);
	vec3 eye=VIEW*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec2 face=local_chart(p,n);
	vec3 base=paint;
	float rough=stock.x;
	float shade=.0;
	float metal=stock.y;
	vec3 light=vec3(.0);
	vec3 bump=vec3(.0);
	float frame=min(abs(abs(p.x)-2.86),abs(p.x));
	if(stock.a>.99){
		bool seat=p.y<.52;
		float row=seat?round((abs(p.z)-.18)/.2):round((p.y-.609)/.181);
		float key=seed+.258*row+.433*step(.0,p.x)+.322*step(.0,p.z);
		// UVs in metres along each milled face. The cap has a separate
		// chart centred on the saw cut. Keep the rings and splits on it.
		bool end=abs(n.x)>.78;
		vec2 coord=UV*vec2(.628,2.631)+vec2(key,key*.72);
		if(end) coord=UV*1.46+key;
		vec3 timber=texture(grain,coord).rgb;
		float fibre=texture(grain_r,coord).r;
		float edge=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
		float roundover=(1.-smoothstep(.001,.021,edge))*near_field;
		float cut=min(abs(p.x)-.006,3.65-abs(p.x));
		float joint=1.-smoothstep(.003,.044,cut);
		float fixing=min(abs(abs(p.x)-.069),abs(abs(p.x)-2.86));
		float across=seat?abs(p.z)-.18-.2*row:p.y-.609-.181*row;
		float head=length(vec2(fixing,across));
		float soaked=1.-smoothstep(.014,.035+.038*fibre,head);
		float inner=1.-smoothstep(.092,.213,abs(p.z));
		shade=seat?.33*inner:.33*(1.-smoothstep(.084,.15,frame))*(1.-abs(n.z));
		shade+=.25*joint+.33*soaked*(.36+.74*fibre);
		// The centre of each plank is slightly cupped. The outer row
		// catches rain first. End grain and checks absorb the free film.
		float up=max(n.y,.0);
		float outer=seat?clamp(.19+.2*row*row,.0,1.):.42;
		float basin=.421*vnoise2(coord*vec2(11.,6.))+.19*vnoise2(coord*vec2(23.,21.))
			+.323*fibre+.066*vnoise2(coord*vec2(81.,103.));
		float storage=pore_wetness(.36+.46*basin+.16*soaked);
		float wet=storage*(.27+.73*up)*outer;
		float fill=basin-.856+.291*wet+.093*soaked;
		float pool=smoothstep(-.021,.025,fill)*wet*(1.-.88*roundover)*(1.-.66*joint);
		float chips=vnoise2(UV*vec2(61.,362.)+key)+.38*vnoise2(UV*329.);
		float worn=roundover*smoothstep(.54,1.24,chips*.86+fibre*.41+timber.g);
		base=(timber*2.02*paint+vec3(.013,.007,.003))*(1.-.21*wet);
		base=mix(base,vec3(.414,.241,.106)*(.47+fibre),worn*.63);
		rough=.291+.42*fibre-.267*wet-.082*worn;
		vec2 slope=texture(grain_n,coord).rg*2.-1.;
		if(near_field>.0){
			// Long checks follow the grain. Near a cut, the wood opens
			// unevenly across the annual rings and holds dark water.
			vec2 fibres=UV*vec2(6.31,315.)+key*13.;
			float grainline=vnoise2(fibres);
			float split=smoothstep(.69,.91,grainline)*(.26+.7*joint);
			if(end){
				vec2 r=UV+vec2(.037,.023)*sin(vec2(22.,71.)*key);
				float radius=length(r*vec2(1.17,.94))+.004*vnoise2(UV*68.);
				float ring=.5+.5*cos(radius*(1027.+211.*sin(key*18.))+2.3*vnoise2(UV*91.));
				float check=abs(r.y-.44*r.x-.004*grainline);
				split+=smoothstep(.013,.059,radius)*(1.-smoothstep(.0003,.0023+px,check));
				base*=.81+.46*ring*macro;
				slope+=normalize(r+.0001)*(.5-ring)*macro*.76;
			}
			base*=1.-.83*min(split,1.)*macro;
			base*=.64+.71*grainline;
			float gouge=smoothstep(.68,.883,chips-.21+.19*grainline);
			base*=1.-.59*gouge*macro*roundover;
			rough+=.19*split*macro;
		}
		float rim=exp2(-75.*abs(fill))*wet*macro;
		vec3 mapped=relief_normal(VERTEX,NORMAL,coord,.5+.5*slope,(.71-.54*pool+.51*rim)*near_field);
		bump=(mapped-NORMAL)*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
		if(near_field>.0 && storage>.0){
			vec3 world=(MODEL_MATRIX*vec4(p,1.)).xyz;
			mat3 orient=mat3(MODEL_MATRIX);
			float footprint=px*.43;
			vec3 impact=rain_dent(world.xz,TIME,footprint)*up;
			bump+=vec3(impact.x,.0,impact.y)*orient*.78*wet;
			// Exposed wood carries isolated drops up to the wetting front.
			// Where they merge into a puddle the separate caps disappear.
			vec4 drops=pinned_rain(p.xz,footprint,TIME,.028,21.53);
			float cap=drops.z*up*storage*(1.-.83*pool);
			bump.xz+=drops.xy*cap;
			light+=vec3(.38,.32,.214)*cap*exp2(-28.*dot(drops.xy-.26,drops.xy-.26));
			vec3 panel=normalize(n+bump);
			vec3 ray=orient*reflect(-eye,panel);
			float fres=pow(1.-clamp(dot(eye,panel),.0,1.),4.);
			base*=1.-.23*pool-.32*cap;
			rough=mix(rough,.098,max(pool,cap));
			float strength=(.073+.69*fres)*(.257*wet+.587*pool+.29*rim+.36*cap);
			light+=plaza_glass(world,ray,rough)*strength*near_field;
			light+=vec3(.087,.052,.022)*rim;
		}
	}else if(stock.z>.01){
		float rim=1.-smoothstep(.003,.01,abs(p.y-.367));
		float chips=.72+.28*cos(p.x*231.1);
		light=district*stock.z*11.*(.32+.68*rim)*mix(.72,chips,near_field);
		base=district*.093;
	}else{
		float foot=1.-smoothstep(.015,.145,p.y);
		float under=1.-smoothstep(.32,.47,p.y);
		float lip=smoothstep(.018,.19,1.-max(abs(n.x),max(abs(n.y),abs(n.z))));
		vec2 d=vec2(frame-.129,abs(p.z)-.509);
		d.y=min(d.y,.0)+.34*max(d.y,.0);
		float iron=(1.-smoothstep(.019,.059,length(d)))*foot;
		shade=.36*foot+.18*under;
		cast_finish(p,n,face,seed,px,lip,.57*foot+.82*iron,.0,base,rough,metal,bump);
		float nut=smoothstep(.061,.079,p.y)*iron;
		base=mix(base,vec3(.31,.237,.145),nut*.73);
		float recess=1.-smoothstep(.009,.077,abs(abs(p.z)-.49));
		shade+=under*recess*.32*(1.-smoothstep(.0,.099,frame));
		float moss=smoothstep(.52,.824,vnoise3(p*79.)+.28*iron)*foot*near_field;
		base=mix(base,vec3(.075,.064,.016),moss*.82);
		light+=district*.029*under*smoothstep(.23,.56,abs(p.z));
	}
	if(stock.z<.01){
		vec3 before=bump;
		float dry=rough;
		float moisture=pore_wetness(.45);
		light+=rain_beads(face,n,px,seed,bump,rough)*moisture;
		bump=mix(before,bump,moisture);
		rough=mix(dry,rough,moisture);
		light+=wet_sheen(normalize(n+bump),eye,base,metal,rough)*(.54+.46*moisture);
	}
	float ao=1.-clamp(shade*near_field,.0,.79);
	NORMAL=normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(n+bump-n*dot(n,bump)));
	ALBEDO=base*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.71;
	EMISSION=light*ao;
	ROUGHNESS=filtered_roughness(clamp(rough,.121,.86),NORMAL);
	METALLIC=metal;
}
