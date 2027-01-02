shader_type spatial;
#include "res://shaders/vesper/lamp_return.gdshaderinc"
#include "res://shaders/emitter.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_contact.gdshaderinc"
// The same metric face coordinates and material payload as the station props.
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
uniform sampler2D micro : hint_normal, filter_linear_mipmap, repeat_enable;
#include "res://shaders/vesper/wear.gdshaderinc"
#include "res://shaders/vesper/fitted_top.gdshaderinc"
#include "res://shaders/vesper/oxide_runoff.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"
varying float y;
varying flat vec2 mark;
varying vec3 stock;
varying vec3 pos;
varying vec3 tint;
varying vec3 n;
varying flat int kind;
void vertex(){
	stock = CUSTOM0.xyz;
	kind = int(CUSTOM0.w*32.+.5);
	pos = VERTEX;
	y = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
	mark = fract(vec2(.6197,.35993)*(float(INSTANCE_ID)+COLOR.r*23.7));
	n = NORMAL;
	tint = pow(COLOR.rgb,vec3(2.2));
	if(kind==10){
		float phase = TIME*1.29+VERTEX.z*.31+VERTEX.x*.34;
		VERTEX.xz += vec2(.097,.013)*sin(phase)*clamp(UV.y,0.,1.);
	}
}
void fragment(){
	vec3 a = abs(n);
	vec2 m = (a.y>max(a.x,a.z)) ? pos.xz : (a.z>a.x ? pos.xy : pos.zy);
	// Continuous circumference on turned stainless. Avoid a projection
	// seam across the pot where X and Z normals exchange dominance.
	if(kind==28) m=vec2(stock.g>.6?UV.x:UV.x/(.2*TAU),UV.y*1.73);
	float r = texture(brush,m*(kind==28?1.:.56)).r;
	float px = length(fwidth(pos));
	float close = 1.-smoothstep(.009,.073,px);
	float edge = min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
	float trim = (1.-smoothstep(.0,.012,edge))*close;
	float metal = stock.g;
	float rough = stock.r+(r-.47)*.16;
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 lit = tint*(stock.b*12.);
	vec3 base = tint;
	bool liquid=kind==0 && is_drink(UV2);
	if(liquid){
		vessel_surface(UV,UV2,mark.x,VERTEX,VIEW,NORMAL,base,rough);
	} else if(kind==10){
		vec2 uv = UV;
		float vein = (1.-smoothstep(.0,.065,abs(uv.x)))*close;
		float rib = pow(.5+.5*cos((uv.y-.14*abs(uv.x))*94.),5.)*close;
		base *= (.61+.39*uv.y+.21*rib+.36*vein);
		lit += base*(.23+.37*rim);
	} else if(kind==11 && abs(UV2.x-1010.)<.5) {
		// Dye over a translucent ribbed shade. The inner bulb lights the
		// belly most strongly. Folded paper and the end collars attenuate it.
		float radius=UV2.y;
		vec2 paper=UV/radius;
		float angle=paper.x;
		float h=sin(paper.y/1.09);
		float phase=angle*8.+.14*sin(4.*paper.y);
		float folds=cos(phase);
		float band=1.-smoothstep(.0,.036+px/radius,abs(mod(h*1.09+.172,.344)-.172));
		float rib=1.-smoothstep(.026,.162+px/radius,abs(mod(phase+PI,TAU)-PI));
		float join=1.-smoothstep(.002,.027+px/radius,abs(angle-PI*.5));
		float fringe=smoothstep(.56,.89,abs(h));
		float fibre=texture(brush,UV*vec2(1.67,3.14)).r;
		float crimp=cos(208.*paper.y+.63*folds+3.*fibre)*(1.-smoothstep(.005,.014,px));
		float density=clamp(.77+.53*(r-.45)+.68*(fibre-.55)+.042*crimp,.5,1.27);
		float thin=exp(-3.1*h*h)*(.48+.52*max(.0,dot(VIEW,NORMAL)));
		float transmit=(.39+1.17*thin)*density*(1.-.58*fringe);
		float cage=(1.-.54*band)*(1.-.31*rib)*(1.-.43*join);
		base*=.13*cage;
		rough=.49+.19*fibre;
		metal=.02;
		lit=mix(tint,sqrt(tint),.19*thin)*(stock.b*12.)*transmit*cage*(1.-.32*rim);
		// Let the paper, folds and cage modulate a steady lamp.
		lit*=.91;
	} else if(kind==1 || kind==2 || kind==11) {
		lit = led_lens(lit,UV,UV2,px*.71,dot(NORMAL,VIEW),mark.x);
		base *= .19;
		rough = .22+.15*r;
		if(kind==11)lit*=.62+.065*(r-.5)*close;
		if(kind==2)lit*=.45;
		lit *= 1.-.36*rim;
	} else {
		base = base*(.56+.64*r);
		lit += vec3(.009,.014,.021)*stock.g+rim*vec3(.017,.028,.036);
		vec2 ridge = (texture(micro,m*(kind==28?1.:.71)).rg*2.-1.)*.11*close;
		if(close>0. && stock.g>.14 && kind!=28){
			float splash = 1.-smoothstep(.09,.62,y);
			float grip = 1.-smoothstep(.08,.37,abs(y-1.13));
			float cut = max(trim,smoothstep(.024,.24,1.-max(a.y,max(a.x,a.z))));
			worn_coat(m+mark,mark.x,close,cut,splash,grip,smoothstep(.14,.52,metal),
					base,ridge,rough,metal);
		}
		vec3 bump = a.y>max(a.x,a.z) ? vec3(ridge.x,0.,ridge.y) :
					(a.z>a.x ? vec3(ridge,0.) : vec3(0.,ridge.y,ridge.x));
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*bump);
	}
	// The receiver is at 120 mm. Wet deposits and reflected sky fade
	// up the vertical side of the foot, without darkening the top plate.
	float height=max(0.,y-.12);
	float damp_foot=(1.-smoothstep(.0,.094+max(.0,r-.52)*.11,height))*(1.-a.y)*close*step(.105,y);
	float seal=(1.-smoothstep(.0,.023,height))*damp_foot;
	base*=1.-.21*damp_foot-.19*seal;
	rough=mix(rough,.43,.56*damp_foot);
	float local_shadow=0.;
	if(close>0. && kind>=26 && kind<=29){
		if((kind==26 || kind==27) && n.y>.78){
			vec3 eye=VIEW*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
			local_shadow=booth_top(pos.xz,eye,kind==27,px,close,base,lit,rough);
		}else if(kind==28){
			// The same receiver darkens the foot of the glazed cup.
			local_shadow=.53*(1.-smoothstep(.0,.039,pos.y-1.066));
			if(metal>.6){
				// Cool reflections above the burner, amber at its skirt.
				float low=1.-smoothstep(.078,.19,pos.y-1.066);
				float brushed=texture(brush,m*vec2(1.,4.01)).r;
				base*=.78+.49*brushed;
				lit+=vec3(.26,.047,.011)*low*close;
				rough=.25+.194*brushed;
			}
		}else if(kind==29 && n.y>.8){
			local_shadow=cabinet_top(pos.xz,int(UV2.x+.5),px);
		}
		local_shadow*=close;
		rough=mix(rough,max(rough,.75),local_shadow);
		base*=1.-.57*local_shadow;
		metal*=1.-.51*local_shadow;
		lit*=1.-local_shadow;
	}
	if(close>0. && kind>=29 && kind<=31){
		vec3 flake=texture(enamel,m*vec2(1.14,.61)).rgb;
		float ink=clamp(.59*r+.34*smoothstep(.017,.132,flake.g)+.11,0.,1.);
		float graininess=clamp(.35+.55*r-1.9*flake.g+.71*flake.r,0.,1.);
		vec3 stain=vec3(0.);
		float film=.32;
		vec4 pulse=vec4(0.);
		if(kind==29 && pos.z>.254){
			// Fixing -> horizontal apron -> chamfer -> exposed foundation
			// face. Carry the same path length into the paver field.
			int bay=clamp(int(round(pos.x/1.066))+1,0,2);
			float u=pos.x-float(bay-1)*1.066;
			bool large=(int(UV2.x+.5)&(1<<bay))!=0;
			float dx=abs(u)-(large?.412:.212);
			float age=fract(.267+.371*float(bay)+.697*step(0.,u));
			float path=pos.z-.331+.162-pos.y;
			stain=leach_trace(dx,path,.43+.56*age,.034+.013*age,px,ink,graininess,age)*(.40+.67*age);
			pulse=seep_at(path,age,stain,ink);
			film=.29+.33*(1.-smoothstep(.014,.088,pos.y));
		}else if(kind==30){
			// The grating drains between its bars. Tops stay polished,
			// only the lower bar returns and socket recesses hold sediment.
			float end=1.-smoothstep(.013,.061,abs(abs(pos.z)-.129));
			float bolts=1.-smoothstep(.017,.09,length(abs(pos.xz)-vec2(.988,.081)));
			float loss=max(end*(.19+.81*(1.-smoothstep(.012,.021,pos.y))),bolts);
			stain=vec3(loss*graininess,loss,loss*.28);
			vec2 grid=abs(mod(MODEL_MATRIX[3].xz+96.,192.)-96.);
			float seed=fract(floor((max(grid.x,grid.y)-14.)/12.)*.758+.134);
			float path=.657-pos.z+max(0.,1.16-abs(pos.x))*.26;
			pulse=stream_at(path,seed,.56+.44*end);
			film=.27+.49*end;
		}else if(kind==31){
			float turn=abs(pos.x)-1.56;
			float seed=fract(.47*sign(pos.x)+.72*sign(pos.z));
			float height_from_rail=.937-pos.y;
			stain=leach_trace(turn,height_from_rail,1.21,.064,px,ink,graininess,seed);
			// Water from behind the vertical ribs bleeds out at the sill.
			float ox=abs(pos.x)-.161*clamp(round(abs(pos.x)/.161),0.,9.);
			float sill=1.-smoothstep(.025,.153,abs(pos.y-.203));
			float bleed=(1.-smoothstep(.011,.052,abs(ox)+.017*(ink-.5)))*sill;
			stain=max(stain,vec3(.47,.57,.11)*bleed*graininess);
		}
		deposit_oxide(stain*(1.-.47*pulse.z),ink,film,close,base,rough);
		wet_return(pulse*close,base,rough);
		lit+=vec3(.069,.114,.143)*pulse.w*close;
		metal*=1.-.68*stain.x*close;
		if(px<.016 && n.y>-.05){
			bool horizontal=a.y>max(a.x,a.z);
			mat3 axes=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
			vec3 u=horizontal || a.z>a.x?axes[0]:axes[2];
			vec3 v=horizontal?axes[2]:axes[1];
			vec2 xz=(MODEL_MATRIX*vec4(pos,1.)).xz;
			float exposure=(1.-local_shadow)*(kind==30?.91:.71);
			rain_contact(m+mark,xz,u,v,VIEW,mat3(INV_VIEW_MATRIX),px*.57,TIME,exposure,.29+.31*stain.x,max(.0,n.y),base,NORMAL,rough,lit);
		}
	}
	AO=1.-max(.39*damp_foot+.16*seal,.85*local_shadow);
	AO_LIGHT_AFFECT=local_shadow>.0?.7:.32;
	SPECULAR=liquid ? .36 : .5*(1.-.84*local_shadow);
	ALBEDO = base;
	ROUGHNESS = clamp(rough,.11,.87);
	METALLIC = metal;
	if(stock.b<.001) lit+=nearby_strips(VERTEX,VIEW,NORMAL,INV_VIEW_MATRIX,ALBEDO,ROUGHNESS,METALLIC)*(1.-local_shadow);
	EMISSION = lit;
}
