shader_type spatial;
uniform float anchor_plane;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/horizon_surface.gdshaderinc"
#include "res://shaders/emitter.gdshaderinc"
#include "res://shaders/vesper/wear.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"

// Steelwork is one mesh per half span. Both the rolled chord and the
// bolted splice plates are shaded in local metres, including the wash from
// the socket lights. No additional light or shadow map per hanger.
instance uniform bool stayed = false;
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
void fragment(){
	vec3 a=abs(axis);
	vec3 base=tint;
	float rough=stock.x;
	float metal=stock.y;
	float px=max(.0001,.71*length(fwidth(p)));
	float seed=fract(.85*COLOR.a+.13);
	vec3 energy=vec3(0.);
	float contact=0.;
	if(stock.z>.0){
		energy=led_lens(tint*stock.z*12.,UV,UV2,px,dot(VIEW,NORMAL),seed);
		// Fixed obstruction markers on the bridge arch, separate from signals.
		if(stock.w>.05)energy*=.37;
		base*=.12;
	} else {
		bool flat_top=a.y>max(a.x,a.z);
		vec2 m=flat_top?p.xz:(a.z>a.x?p.xy:p.zy);
		float near=1.-smoothstep(.04,.23,px);
		float edge=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
		float seam=1.-smoothstep(.0,.033+px,edge);
		vec2 slope=vec2(.0);
		float age=texture(scale_rough,m*vec2(.61,.123)).r;
		float stain=texture(enamel,m*vec2(1.96,-.24)).g;
		base*=(.62+.65*age)*(.81+.19*smoothstep(.01,.16,stain));
		worn_coat(m+seed,seed,near,seam,.0,.0,.94,base,slope,rough,metal);
		if(!stayed && p.x<14.42 && p.y<8.52){
			// Inboard nut seats, water running down from the washers and
			// the paired cable collars on top of the bowstring anchor.
			vec3 q=vec3(mod(p.x,3.)-1.5,p.y-7.204,abs(p.z)-anchor_plane);
			vec2 stud=abs(q.xy)-vec2(.313,.26);
			float seat=length(stud);
			float plate=1.-smoothstep(.407,.43,-q.z);
			float washer=(1.-smoothstep(.042,.105+px,seat))*plate;
			float track=(1.-smoothstep(.005,.062,abs(stud.x)))*smoothstep(.004,.056,.26-q.y);
			float stain_run=track*(1.-smoothstep(.011,.163,stain))*plate;
			float socket=length(q.xz-sign(q.x)*vec2(.245,.15));
			float ring=(1.-smoothstep(.165,.255+px,socket))*(1.-smoothstep(.0,.065,abs(q.y-.535)));
			float rail=length(vec2(q.z+.217,q.y-.153));
			float seal=(1.-smoothstep(.066,.156+px,rail))*(1.-smoothstep(.045,.106,abs(abs(q.x)-.533)));
			float foot=1.-smoothstep(-.16,.102,q.y);
			contact=near*max(max(.67*washer,.74*ring),max(.82*seal,.58*foot));
			base*=1.-.34*stain_run*near-.51*contact;
			rough+=.12*contact;
		}
		vec3 bumps=flat_top?vec3(slope.x,.0,slope.y):(a.z>a.x?vec3(slope,.0):vec3(.0,slope.yx));
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*bumps*.58);

		// Hanger bases are spaced at 1.5, 7.5 and 13.5 m. At height
		// the warm cones broaden into one another on the web. The far
		// side of the arch only receives the cool light over the lanes.
		float h=max(.0,p.y-7.37);
		float anchor=clamp(round((p.x-1.5)/6.),.0,2.)*6.+1.5;
		if(stayed){
			anchor=p.x<18.?clamp(round((p.x-2.)/3.5),.0,3.)*3.5+2.:
				clamp(round((p.x-24.)/5.5),.0,3.)*5.5+24.;
		}
		float d=(p.x-anchor)/(.41+.182*h);
		float outer=smoothstep(-.705,.205,abs(p.z)-anchor_plane);
		float facing=clamp(.37+.57*axis.z*sign(p.z)-.44*axis.y,.09,1.);
		float wash=exp2(-1.48*d*d)*smoothstep(.0,.61,h)*outer*facing/(1.+.019*h*h);
		float view_angle=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 world=(MODEL_MATRIX*vec4(p,1.)).xyz;
		float film=clamp(.031+.16*pow(view_angle,3.)+.073*metal,0.,.25);
		rough+=.19*(age-.49);
		energy=night_reflection(ray,world,rough)*film*(.54+.46*near);
		energy+=(base+.027)*vec3(1.56,1.08,.64)*wash*(.63+.61*age);
		energy+=base*(.057+.073*max(.0,-axis.y));
	}
	AO=1.-contact;
	AO_LIGHT_AFFECT=.67;
	ALBEDO=base;
	EMISSION=energy*(1.-contact);
	horizon_surface(VERTEX,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,3.,NORMAL,rough);
	ROUGHNESS=clamp(rough,.18,.91);
	METALLIC=metal;
}
