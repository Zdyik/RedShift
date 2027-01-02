shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/vesper/lamp_return.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_contact.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"

varying vec3 pos;
varying vec3 face;
varying vec3 ink;
varying flat vec3 stock;
varying flat int piece;

void vertex(){
	pos=VERTEX;
	face=NORMAL;
	ink=pow(COLOR.rgb,vec3(2.2));
	stock=CUSTOM0.xyz;
	piece=int(CUSTOM0.w*32.+.5);
}

void fragment(){
	mat3 axes=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec3 a=abs(face);
	vec3 world=(MODEL_MATRIX*vec4(pos,1.)).xyz;
	float px=length(fwidth(pos));
	float fade=1.-smoothstep(.008,.038,px);
	float rough=stock.r;
	float metal=stock.g;
	float occlusion=1.;
	vec3 base=ink;
	vec3 glow=vec3(0.);
	if(piece==1){
		// Pressed glass, frosted edges under a dark retaining ring.
		float side=clamp(dot(NORMAL,VIEW),.0,1.);
		float ridges=cos((pos.y-2.434)*527.);
		float band=smoothstep(-.034,.014,pos.y-2.409);
		float halo=exp2(-1220.*(pos.y-2.371)*(pos.y-2.371));
		glow=ink*stock.b*12.*(.39+.33*side+.142*ridges*fade+halo*1.41*side)*(1.-.58*band);
		base*=.11;
	}else{
		bool up=a.y>max(a.x,a.z);
		bool front=a.z>=a.x;
		vec2 m=up ? pos.xz : (front ? pos.xy : pos.zy);
		vec3 u=up||front ? axes[0] : axes[2];
		vec3 v=up ? axes[2] : axes[1];
		if(piece==2){
			m=vec2(UV.y,UV.x);
			u=axes*vec3(face.z,.0,-face.x);
		}
		float age=fract(ink.r*5.41+ink.b*1.735);
		float wetfoot=1.-smoothstep(.0,.47,pos.y);
		float cut=max(.0,min(UV2.x-abs(UV.x),UV2.y-abs(UV.y)));
		float edge=1.-smoothstep(.0,.017,cut);
		vec2 slope=vec2(.0);
		float stain=.0;
		if(piece==5){
			// Corrugation follows the travelled distance of the hose.
			vec3 along=normalize(axes*vec3(.0,-1.,.0));
			float ripple=UV.x*437.;
			float close=1.-smoothstep(.003,.013,px);
			float lip=cos(ripple);
			NORMAL=normalize(NORMAL+.67*sin(ripple)*along*close);
			base*=.68+.38*lip*close;
			rough+=.14*(1.-lip*close);
			occlusion*=.68+.32*smoothstep(-.78,.06,lip)*close;
		}
		if(piece==6){
			float weave=cos(pos.x*2300.)*sin(pos.y*2067.);
			float stain_band=texture(scale_rough,m*7.4).r;
			base*=.27+.89*stain_band+.34*weave*(1.-smoothstep(.0005,.002,px));
		}else if(piece!=4 && fade>.0){
			vec2 atlas=m*vec2(1.94,1.42)+age;
			float grain=texture(scale_rough,atlas).r;
			vec3 peeling=texture(enamel,atlas).rgb;
			float pitting=smoothstep(.101,.38,peeling.r-.84*peeling.g);
			float patina=clamp(.29+.67*pitting+.39*wetfoot,.0,1.);
			if(piece==3){
				float film=texture(scale_rough,m*.64).r;
				base*=.49+1.1*grain+.32*film;
				if(UV2.x>.19 && UV2.x<.219 && UV2.y>.291 && face.z>.98){
					// Rain visor shadows the upper return. Each of the
					// four hinge screws leaves a run on the zinc below.
					float dx=abs(UV.x)-.179;
					float stream=abs(dx+.008*(grain-.53));
					float trail=max(.0,.281-UV.y);
					float halo=length(vec2(dx,abs(UV.y)-.281));
					stain=exp2(-81.*stream-4.*trail)*(.4+1.3*(1.-grain));
					stain+=.8*exp2(-83.*halo);
					occlusion*=1.-.57*smoothstep(.172,.31,UV.y)-.18*exp2(-59.*halo);
					occlusion*=1.-.31*exp2(-12.*max(.0,.16-abs(UV.y-.081)))*exp2(-98.*abs(UV.y+.027))*(1.-smoothstep(.12,.16,abs(UV.x)));
				}
			}
			if(piece==2){
				float seam=min(abs(pos.y-1.57),min(abs(pos.y-.87),abs(pos.y-.23)));
				stain=(1.-smoothstep(.023,.078,seam))*(.35+.61*grain);
				occlusion*=1.-.56*exp2(-81.*max(.0,seam-.034));
				base*=.72+.55*grain;
			}
			if(piece==7){
				// The cast ferrule traps oxidation around the gasket.
				float seal=min(abs(pos.z-.296),abs(pos.z-.286));
				occlusion*=1.-.52*exp2(-166.*seal);
				stain=max(stain,.77*exp2(-36.*seal));
			}
			worn_coat(atlas,age,fade,edge,wetfoot,.0,.85,base,slope,rough,metal);
			float rust=clamp(.49*pitting+.53*stain+.54*wetfoot*patina,.0,1.)*fade;
			base=mix(base,vec3(.156,.052,.019)*(.41+1.4*grain),rust);
			base*=.66+.73*grain;
			metal*=1.-.84*rust;
			rough=mix(rough,.58+.26*grain,rust);
			slope+=(texture(scale_normal,atlas).rg-.5)*(.27+.68*rust)*fade;
			NORMAL=normalize(NORMAL+wet_tilt(NORMAL,u,v,slope));
		}
		if(piece!=6 && px<.009 && face.y>-.33){
			rain_contact(m,world.xz,u,v,VIEW,mat3(INV_VIEW_MATRIX),px,TIME,.88,.11+.25*stain,
				max(.0,face.y),base,NORMAL,rough,glow);
		}
		float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
		occlusion*=.48+.52*smoothstep(.0,.041,pos.y);
		if(piece==3)occlusion*=.68+.32*smoothstep(.12,.203,pos.z);
		glow+=nearby_strips(VERTEX,VIEW,NORMAL,INV_VIEW_MATRIX,base,rough,metal);
		glow+=night_reflection(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL),world,rough)
			*(.027+.27*rim+.093*metal)*(1.-.78*rough);
	}
	ALBEDO=base*occlusion;
	ROUGHNESS=clamp(rough,.12,.91);
	METALLIC=metal;
	AO=occlusion;
	AO_LIGHT_AFFECT=.61;
	EMISSION=glow*occlusion;
}
