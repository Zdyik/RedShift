shader_type spatial;
#include "res://shaders/emitter.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/lamp_return.gdshaderinc"

uniform sampler2D plinth_stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D masonry_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D masonry_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
uniform sampler2D micro : hint_normal, filter_linear_mipmap, repeat_enable;
instance uniform float overhaul = 0.;

varying vec3 p;
varying vec3 axis;
varying flat vec4 stock;
varying flat vec3 tint;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	stock=CUSTOM0;
	tint=pow(COLOR.rgb,vec3(2.2));
}

// Match the smooth approach of motor_bridge.gd. Local coordinates survive
// floating origin shifts and the 180 degree turn of the opposite half.
float grade(float x){
	if(x<48.){float a=max(x-16.,0.);return 6.4-.00125*a*a;}
	if(x<96.)return 1.28+.08*(96.-x);
	return .00125*(128.-x)*(128.-x);
}

float line(float d,float radius,float px){
	return (1.-smoothstep(radius*.38,radius+px,d))*radius/(radius+.48*px);
}

void fragment(){
	int role=int(.5+32.*stock.w);
	float px=max(.00012,.71*length(fwidth(p)));
	float near=1.-smoothstep(.054,.27,px);
	float seed=fract(.61*COLOR.a+.31*overhaul+.13);
	float rough=stock.x;
	float metal=stock.y;
	vec3 base=tint;
	float occ=1.;
	vec3 energy=vec3(0.);
	if(stock.z>0.){
		energy=led_lens(tint*stock.z*12.,UV,UV2,px,dot(VIEW,NORMAL),seed);
		base*=.13;
	}else if(role==10){
		// Retroreflective sheeting. A broad, dim return at the wheel
		// angle and three pools under the actual overhead luminaires.
		vec2 face=abs(axis.x)>.66 ? p.zy : p.xy;
		vec2 meter=face+overhaul*8.;
		float mottle=texture(brush,meter*vec2(.82,.58)).r;
		float grime=texture(scale_rough,meter*vec2(.733,.121)).r;
		float chip=texture(enamel,meter*vec2(.473,.791)).g;
		float grit=smoothstep(.28,.72,grime);
		float mu=clamp(dot(NORMAL,VIEW),.0,1.);
		float prism=pow(mu,8.)*(.61+.39*mottle);
		vec2 margin=UV2-abs(UV);
		float rim=line(min(margin.x,margin.y),.038,px);
		float tide=exp2(-8.*max(.0,UV.y+UV2.y));
		float dirt=clamp(.075+.21*grit+.156*tide+.094*rim,.0,.57);
		base=tint*(.79+.386*mottle)*(1.-dirt);
		base=mix(base,vec3(.091,.067,.048),rim*near*smoothstep(.019,.148,chip)*.25);
		// Pick up light across each 2.27 m bay without illuminating the
		// fasteners or making the route tab itself an emissive rectangle.
		float gap=abs(axis.x)>.66?2.27:2.382;
		float lamp=abs(mod(face.x+3.725+gap*.5,gap)-gap*.5);
		if(abs(axis.z)>.66)lamp=abs(mod(face.x-3.725+gap*.5,gap)-gap*.5);
		float wash=exp2(-1.813*lamp*lamp-.81*max(.0,6.54-p.y));
		if(UV2.x>2.7 && UV2.y>.23){
			// Adjacent rolls of film overlap by a few millimetres. Dirt
			// and wash paths are strongest below the light brackets.
			float joint=abs(UV.x)-UV2.x/3.;
			float seam=line(abs(joint),.008,px);
			float fold=line(abs(joint-.012),.008,px);
			float leak=texture(brush,meter*vec2(2.174,.192)).r;
			float water=exp2(-4.6*lamp)*smoothstep(.36,.88,1.-leak+.215);
			base*=1.+(.093*fold-.221*seam-.228*water-.094*tide)*near;
			float tack=line(length(vec2(lamp,margin.y-.093)),.016,px);
			base=mix(base,vec3(.16,.157,.134),tack*near);
		}
		energy=base*(.15+prism*.782+wash*.621);
		rough=.297+.157*grit;
		metal=.116;
		CLEARCOAT=.28;
		CLEARCOAT_ROUGHNESS=.189;
	} else {
		vec3 n=abs(axis);
		bool flat_top=n.y>max(n.x,n.z);
		vec2 m=flat_top?p.xz:(n.z>n.x?p.xy:p.zy);
		float h=p.y-grade(p.x);
		float z=abs(p.z);
		float bay=mod(p.x,4.);
		float joint=min(bay,4.-bay);
		float along=abs(bay-2.);
		float web=abs(mod(z,2.46)-1.23);
		vec2 chart=m+vec2(overhaul,seed)*1.796;
		vec2 slope=vec2(0.);
		vec2 edge=UV2-abs(UV);
		float lip=line(min(edge.x,edge.y),.016,px)*step(.073,COLOR.a);
		float rough_patch=texture(scale_rough,m*vec2(.239,.296)+overhaul).r;
		float stain=texture(enamel,chart*vec2(.836,flat_top?-.56:-.126)).g;
		float old=1.-smoothstep(.013,.151,stain);
		float grain=texture(brush,chart*vec2(.285,.806)).r;
		float underside=smoothstep(.38,.68,-h)*(1.-smoothstep(1.14,1.71,-h));
		float pier=min(abs(p.x-18.),abs(p.x-44.));
		float shoe=smoothstep(1.15,2.52,pier);
		// Weathered cast concrete. Exposed joints wick under the drip edge;
		// form tie plugs and horizontal scuffing belong on the curb only.
		if(role==3 || role==7 || role==8){
			vec2 stone=m*vec2(.48,-.53)+overhaul;
			vec3 rock=texture(plinth_stone,stone).rgb;
			slope=(texture(masonry_n,stone).rg*2.-1.)*.61*near;
			float pores=texture(masonry_ao,stone).r;
			float seam=line(joint,.021,px);
			float streak=old*(.31+.69*line(joint,.37,px));
			base*=clamp(.37+3.2*rock,.29,1.6)*(.59+.49*pores);
			base*=1.-.59*seam-.27*streak;
			rough+=.38*(grain-.57)-.17*streak;
			if(role==7){
				float dirt=1.-smoothstep(.024,.23+.07*old,h);
				float tie=length(vec2(abs(mod(p.x,2.)-1.)-.64,h-.436));
				float hole=line(tie,.029,px)*n.z;
				float drag=texture(scrapes,chart*vec2(.41,3.9)).r;
				float scuff=smoothstep(.013,.25,drag)*line(abs(h-.27),.15,px)*near;
				base*=1.-.56*hole-.36*scuff;
				base=mix(base,vec3(.083,.043,.019),(.31*streak+.28*dirt)*old);
				occ*=1.-.5*dirt-.22*line(abs(h-.66),.07,px);
				float pool=line(along,.67,px)*line(abs(h-.401),.182,px);
				if(p.z*axis.z<0.)energy+=pool*base*(mod(p.x,16.)<4.?vec3(.86,.49,.23):vec3(.18,.64,.57));
			}else if(role==3 && axis.y<-.64){
				occ*=.33+.67*smoothstep(.22,.957,web);
				occ*=1.-.4*line(abs(bay-.545),.413,px);
				occ*=1.-.5*line(z,.51,px)-.39*line(abs(z-4.92),.8,px);
				occ*=1.-.58*line(abs(z-2.46),.62,px)*line(along,1.38,px);
			}else if(role==8){
				occ*=.39+.61*smoothstep(.01,.81,p.y);
				occ*=.48+.52*smoothstep(1.73,2.87,-h);
			}
		}else{
			// Flatten the rolled texture along the grain. Flange runoff
			// pools at the bolted joints, leaving the middles less corroded.
			float salt=.22*old+.32*line(joint,.246,px)+.16*underside;
			base*=clamp(.06+1.07*grain+.62*rough_patch,.46,1.37);
			base*=1.-.29*old;
			rough+=.24*(grain-.48)+.14*old;
			slope=(texture(micro,chart*vec2(.56,-.87)).rg*2.-1.)*.263*near;
			if(near>.0)worn_coat(chart,seed,near,lip,salt,.0,.65,base,slope,rough,metal);
			if(role==4 || role==9){
				occ*=.28+.72*smoothstep(.0,.234,min(abs(h+.557),abs(h+1.034)));
				occ*=1.-.54*line(abs(bay-.545),.246,px);
			}
			if(role==5){
				float join=line(joint,.025,px);
				float splice=abs(mod(p.x,16.)-6.613);
				float weld=line(abs(web-.32),.014,px);
				float edge_oxide=smoothstep(.211,.386,web)*(.21+.74*old);
				base=mix(base,vec3(.126,.046,.024),edge_oxide*.55);
				base*=1.-.19*weld-.49*join;
				occ*=1.-.54*line(splice,.698,px);
				occ*=.6+.4*shoe;
			}
			if(role==6 && UV2.y>.18 && UV2.x>.23){
				// Washer / head / crevice on each splice. Restrict the
				// fasteners to the broad face and integrate subpixel edges.
				vec2 q=abs(UV)-UV2+vec2(.106,.073);
				q.x=min(abs(q.x),abs(q.x+.165));
				float r=length(q);
				float washer=line(r,.052,px);
				float head=line(r,.032,px);
				base=mix(base,vec3(.026,.019,.015),washer);
				base=mix(base,vec3(.26,.248,.209),head);
				occ*=1.-.42*line(r,.095,px);
				slope+=q*sign(UV)*(head*15.);
				rough=mix(rough,.268,head);
			}
		}
		vec3 bump=flat_top?vec3(slope.x,.0,slope.y):(n.z>n.x?vec3(slope,.0):vec3(.0,slope.yx));
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*bump);
		vec3 world=(MODEL_MATRIX*vec4(p,1.)).xyz;
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float film=.014+.094*fresnel+.053*metal;
		energy+=night_reflection(ray,world,rough)*film*(.49+.51*near)*(1.-.65*underside);
		if(underside>.0){
			// Indirect wash from finite lamps between adjacent steel webs.
			// Leave the unlit maintenance bays and rear of each web dark.
			float lane=abs(z-2.46);
			float lamp=step(2.,abs(mod(p.x,16.)-(p.z<0.?6.:14.)));
			float axial=max(.0,along-.83);
			float pool=lamp*exp2(-2.67*axial*axial-1.24*lane*lane);
			float face=clamp(.66-(z-2.46)*axis.z*sign(p.z)*.56,.08,1.);
			float outside=exp2(-3.1*abs(z-7.726)-1.38*abs(mod(p.x+1.11,8.)-4.));
			outside*=smoothstep(.13,3.73,abs(mod(p.x,24.)-18.89))*(1.-smoothstep(42.,46.,p.x));
			vec3 colour=mod(p.x,12.)<4.?vec3(.67,.874,1.):vec3(1.,.667,.329);
			vec3 bounce=colour*pool*face*1.42+vec3(.71,.382,.147)*outside;
			energy+=(base+.014)*bounce*underside*shoe;
			occ*=.79+.21*smoothstep(4.7,7.74,z);
		}
		occ=clamp(occ,.12,1.);
		energy+=nearby_strips(VERTEX,VIEW,NORMAL,INV_VIEW_MATRIX,base,rough,metal);
		energy*=occ;
		base*=mix(.48,1.,occ);
	}
	ALBEDO=base;
	ROUGHNESS=clamp(rough,.19,.92);
	METALLIC=metal;
	EMISSION=energy;
	AO=occ;
	AO_LIGHT_AFFECT=.51;
}
