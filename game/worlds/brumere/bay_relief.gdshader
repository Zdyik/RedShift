// The central opening has no triangles. It sees the actual town room shader
// behind the jambs. The raised piers reuse the very same slice and lot UV.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "street_weather.gdshaderinc"
#include "wall_bond.gdshaderinc"
uniform sampler2DArray town_fronts : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray town_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_r : repeat_enable, filter_linear_mipmap_anisotropic;

varying flat float edition;
varying flat float property;
varying flat float seed;
varying flat int part;
varying flat vec2 span;
varying flat vec2 address;
varying flat float lamp;
varying flat float order_width;
varying vec2 metres;
varying vec3 local;
varying vec2 chart;
varying float spall;

void vertex() {
	int code=int(round(INSTANCE_CUSTOM.w));
	int side=code/2048;
	edition=float((code/512)%4);
	bool gallery=INSTANCE_CUSTOM.z>1.;
	property=fract(INSTANCE_CUSTOM.z);
	part=int(round(UV2.x));
	float row=float((code/32)%16);
	float col=float(code%32);
	vec3 outward=side==0 ? vec3(0.,0.,1.) : (side==1 ? vec3(1.,0.,0.) :
			(side==2 ? vec3(0.,0.,-1.) : vec3(-1.,0.,0.)));
	vec3 size=vec3(INSTANCE_CUSTOM.x,COLOR.a,INSTANCE_CUSTOM.y);
	span=vec2(side%2==0 ? size.x : size.z,size.y);
	seed=hash13(size+outward*1.28+COLOR.rgb*73.)*371.;
	address=floor(4.*hash22(vec2(property*17.83,floor(seed))))+vec2(col,-1.-row);
	lamp=night_watch(address,seed,hash22(address+seed).x);
	float bay=length(MODEL_MATRIX[0].xyz);
	order_width=bay;
	spall=0.;
	if (part==2 && abs(UV2.y)>.01) {
		// Only the two exposed lips have signed wear weights. Vertices on
		// both sides of a cut read the same sample, including the end caps.
		float impact=hash13(vec3(address+seed,VERTEX.x*143.+sign(UV2.y)*17.));
		spall=smoothstep(.74,1.,impact)*abs(UV2.y);
		float cut=(VERTEX.y<.3 ? .011 : .023)*spall;
		VERTEX.z-=cut+.0028*impact*abs(UV2.y);
		VERTEX.y-=sign(UV2.y)*cut*.57;
	}
	metres=vec2((VERTEX.x+.5+col)*bay,4.*row+VERTEX.y);
	local=VERTEX;
	chart=local_chart(vec3(metres,VERTEX.z),NORMAL)*vec2(.73,-.73)+property;
	// Collapse into the original continuous wall outside walking distance.
	// Use the player camera in both colour and shadow passes.
	vec3 base=(MODEL_MATRIX*vec4(VERTEX.xy,0.,1.)).xyz;
	float fade=smoothstep(25.,37.,distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,base));
	if (part==12) {
		// Keep the face continuous around the chamfer. A mill has a thinner
		// brick skin, and less room between the corner and the first arch.
		chart=vec2(local.x-local.z,-metres.y)*.66+property;
		float inset=edition==2. ? .74 : 1.;
		VERTEX.xz*=inset;
		VERTEX.xz=mix(VERTEX.xz,vec2(.012,-.012),fade);
	} else if (gallery && (part==4 || part==5 || (part>=8 && part<=11))) {
		VERTEX=vec3(0.,.5,-.018);
	} else if (part>=6 && part<=11) {
		ivec2 bay_id=ivec2(mod(address,vec2(4.)));
		bool shutters=bay_id.y==1 ? (bay_id.x==0 || bay_id.x==3) :
			bay_id.x==(bay_id.y==2 ? 2 : 1);
		bool planter=(bay_id.y==0 && bay_id.x==1) ||
				((bay_id.y==1 || bay_id.y==3) && bay_id.x==3);
		if (!(part>=8 ? planter : shutters)) VERTEX=vec3(0.,.5,-.018);
	}
	if (part!=12) VERTEX.z=mix(VERTEX.z,-.018,fade);
}

void fragment() {
	float grit=texture(grime,metres*.234+fract(seed)).r;
	float wash=texture(grime,metres*vec2(.123,.031)+property*16.).g;
	float age=.76+.56*grit+.57*wash+.18*property;
	float damp=(1.-smoothstep(.08,1.1+wash,min(metres.x,span.x-metres.x)))*.28;
	float eave=1.-smoothstep(.03,1.36,span.y-metres.y);
	vec3 tint=mix(vec3(.84,.86,.91),COLOR.rgb*3.4,.30);
	vec3 grain=texture(ashlar,chart).rgb;
	vec2 n=texture(ashlar_n,chart).rg;
	vec3 c;
	vec3 glow=vec3(.0);
	// Follow the same room seed and lamp position as the transmitting
	// curtain. Only the inside reveal and upper lip face this source.
	vec2 room=hash22(address+seed);
	vec2 delta=(vec2(local.x+.5,1.-.25*local.y)-vec2(.36+.28*room.y,.43+.26*room.x))*vec2(3.2,2.5);
	float return_light=lamp*(.52+1.61*exp(-dot(delta,delta)));
	float rough=.8;
	float metal=.0;
	float ao=1.-.18*eave-.21*damp;
	float height=.0035*grit;
	float loss=texture(grime,chart*2.7).g;
	float strength=.42;
	float depth=edition==2. ? .148 : .209;
	vec3 limestone=vec3(.22,.19,.154)*(.57+1.43*grain+.52*grit);
	limestone*=tint*age*(1.-damp-.31*eave);
	if (edition==3.) limestone*=.74;
	if (part==13 || part==14) {
		// Projecting mouldings and darker recessed stone beds use the same
		// quarry as the sill. The dry faces retain their dressing marks.
		vec3 plane=mat3(INV_VIEW_MATRIX)*NORMAL;
		float sheltered=1.-smoothstep(depth+.014,depth+.115,local.z);
		float patina=smoothstep(.13,.32,loss+.27*grain.b);
		float exposed=part==13 ? 1. : .0;
		float under=max(-plane.y,0.);
		c=limestone*mix(.68,1.24,exposed)*(.88+.37*patina+.15*grit);
		c*=1.-.19*sheltered-.23*under;
		ao*=1.-.21*sheltered-.18*under-.14*(1.-exposed);
		height+=.011*loss-.002*patina;
		rough=.72+.09*patina+.06*(1.-exposed);
		strength=.61;
	} else if (part==12) {
		float stone_id=floor(metres.y*2.);
		float batch=hash13(vec3(property,stone_id,seed));
		float from_bed=abs(fract(metres.y*2.+.5)-.5)*.5;
		float joint=1.-smoothstep(.006,.032,from_bed);
		float rim=1.-smoothstep(.006,.049,from_bed);
		float chip=rim*smoothstep(.12,.26,loss+.21*grain.g);
		// A darker mortar bed remains visible behind the broken edge.
		c=limestone*(.84+.34*batch+.25*chip-.44*joint);
		c*=mix(vec3(1.),clamp(COLOR.rgb*4.,vec3(.46),vec3(1.13)),.32);
		height+=.008*loss-.005*joint-.004*chip;
		ao*=.91-.35*joint;
		strength=.71;
		rough=.76+.13*chip+.07*grit;
	} else if (part==8) {
		c=vec3(.255,.083,.043)*(.49+grit+grain.r)*age;
		c*=.67+.44*smoothstep(.92,1.12,local.y)+.51*loss;
		c*=.58+.53*smoothstep(.94,1.15,local.y);
		rough=.81;
	} else if (part==10 || part==11) {
		float patches=texture(grime,metres*4.1+local.z).r;
		float sun=smoothstep(1.18,1.38,local.y);
		c=mix(vec3(.016,.044,.012),vec3(.058,.116,.018),sun);
		if (part==11) {
			c=mod(address.y,4.)==1. ? vec3(.74,.249,.311) : vec3(.518,.027,.021);
		}
		c*=(.46+1.49*patches+.65*grit)*(.53+.63*UV.x+.19*UV.y);
		glow=c*(.145+.117*sun);
		ao*=.52+.44*sun;
		rough=.68;
		strength=.09;
	} else if (part==6) {
		vec2 wood=vec2(local.x+.5,1.-.25*local.y);
		vec3 paint=texture(town_fronts,vec3((address+wood)*.25,edition)).rgb;
		c=paint*tint*age*(.56+.53*smoothstep(.21,.31,local.z));
		rough=.67+.14*grit;
		strength=.22;
	} else if (part==0) {
		vec3 uvw=vec3((address+UV)*.25,edition);
		vec3 plate=texture(town_fronts,uvw).rgb;
		vec2 grooves=texture(town_relief,uvw).rg;
		if (edition==1.) tint*=.72;
		if (edition==3.) tint*=.80;
		// Scan the flat wythe continuously across neighbouring bays. The
		// photographed arch remains on the raised voussoirs, never printed
		// again on the brickwork directly beneath the projecting sill.
		float fine=1.-smoothstep(13.,30.,length(VERTEX));
		float face=1.-smoothstep(.003,.029,abs(local.z-depth));
		float r=edition==2. ? .325 : .249;
		float below=(1.-smoothstep(r+.046,r+.095,abs(local.x)))*(1.-smoothstep(.55,.70,local.y));
		float blend=fine*face;
		vec3 skin;
		vec2 bed;
		rough=.79-.13*damp;
		bool sandstone=edition==1. || edition==3.;
		vec2 uv=metres*vec2(1.,-1.)*(sandstone ? .365 : .815)+fract(seed);
		if (!sandstone) {
			// Five bricks by fourteen courses, same scale as the lower wall.
			skin=texture(brick,uv).rgb;
			bed=texture(brick_n,uv).rg;
			rough=mix(rough,.263+.72*texture(brick_r,uv).r-.11*damp,blend);
			blend*=.87+.13*below;
		} else {
			skin=texture(ashlar,uv).rgb;
			bed=texture(ashlar_n,uv).rg;
			blend*=.61+.39*below;
		}
		float width=length(fwidth(metres))*.5;
		BrumeBond bond=brume_bond(uv,skin,sandstone,property,width,grit,wash);
		bed+=bond.tilt;
		skin*=bond.tint;
		if(sandstone)skin*=edition==1. ? vec3(1.41,1.53,1.79) : vec3(.61,.65,.77);
		else if(edition==0.)skin*=vec3(1.52,1.39,1.34);
		height+=bond.height*blend;
		ao*=1.-.27*bond.cavity*blend;
		c=mix(plate,skin,blend)*tint*age*(1.-damp-.31*eave);
		float trails=texture(grime,metres*vec2(1.19,.082)+property).g;
		vec3 use_marks=brume_weather(metres,span,order_width,edition,grit,wash,trails,width);
		c*=1.-.33*use_marks.x-use_marks.y;
		rough-=use_marks.z*(.174+.104*bond.porosity*blend);
		rough=mix(rough,.817,bond.cavity*blend);
		c*=1.+fine*clamp((loss-.13)*.74+(grain.g-.17)*.39,-.145,.23);
		ao*=1.-.24*below*smoothstep(.36,.54,local.y);
		n=mix(mix(grooves,n,.22),bed,blend);
		strength=.85+.36*blend;
	} else if (part<=2) {
		float reveal=smoothstep(.024,depth+.036,local.z);
		c=limestone;
		if (part==1) {
			c*=.29+.55*reveal;
			ao*=.46+.47*reveal;
			glow=vec3(.072,.036,.014)*return_light*(1.-.76*reveal);
		} else {
			// Dark bed below the projecting lip, washed upper stone.
			ao*=.58+.42*reveal;
			float chip=spall*smoothstep(.068,.25,loss+.32*grain.r);
			c*=.81+loss*.74+.32*chip;
			float upward=max((mat3(INV_VIEW_MATRIX)*NORMAL).y,0.);
			glow=vec3(.048,.025,.009)*return_light*upward*(1.-.74*reveal);
			height-=.0037*chip;
			strength+=.34*chip;
		}
		rough=.76+.13*grit+.096*spall;
		height+=.009*loss;
	} else if (part==3 || part==15) {
		vec3 paint=edition==1. ? vec3(.244,.218,.181) : vec3(.042,.038,.036);
		c=mix(paint,vec3(.112,.062,.027),smoothstep(.24,.5,loss)*.41)*(.56+1.59*grit);
		ao*=.74;
		rough=.57+loss*.53;
		glow=vec3(.044,.021,.009)*return_light;
		strength=.16;
		if (part==15) {
			// Worn high points of a raised staff bead expose rubbed oak.
			float wear=smoothstep(.085,.245,loss+.21*grit);
			c=mix(c*1.54,vec3(.204,.115,.061),wear*.47);
			rough=.42+.19*wear;
			ao=.94;
		}
	} else if (part==4 || part==5) {
		// The crown is rubbed bright by hands. Patina stays in its lower
		// return, while the black enamel wears through on the iron hoops.
		float up=(mat3(INV_VIEW_MATRIX)*NORMAL).y;
		float scour=texture(grime,chart*vec2(3.7,21.)+property).g;
		float oxide=smoothstep(.16,.37,loss+.23*grit+.18*scour);
		if (part==5) {
			float rubbed=smoothstep(-.16,.84,up)*smoothstep(1.42,1.49,local.y);
			float stain=clamp(.11+.65*oxide-.35*rubbed-.12*up,0.,.88);
			c=mix(vec3(.65,.363,.113),vec3(.07,.09,.055),stain);
			metal=.86-.63*stain;
			rough=.254-.067*rubbed+.28*stain+.11*scour;
		} else {
			float nick=smoothstep(.19,.37,scour+.072*up)*(1.-oxide);
			c=mix(vec3(.022,.029,.035),vec3(.13,.051,.024),.64*oxide);
			c=mix(c,vec3(.218,.202,.174),.61*nick);
			metal=.08+.71*nick;
			rough=.28+.16*oxide+.16*loss-.06*nick;
		}
		height=.00067*loss+.00022*scour;
		strength=.077;
	} else {
		float rust=smoothstep(.24,.44,loss+.18*grit);
		c=mix(vec3(.054,.061,.059),vec3(.126,.063,.031),rust*.72);
		if (part==7) c=mix(vec3(.095,.061,.042),vec3(.27,.104,.042),rust);
		metal=.49-.31*rust;
		glow=vec3(.016,.009,.004)*return_light;
		rough=.49+.19*rust;
		strength=.16;
		height=.0012*loss;
	}
	float glaze=rain_on_wall(mat3(INV_VIEW_MATRIX)*NORMAL);
	c*=1.-.161*glaze;
	rough=mix(rough,min(rough,.28),.63*glaze);
	NORMAL=relief_normal(VERTEX,NORMAL,chart,n,strength);
	NORMAL=bump_dd(VERTEX,NORMAL,height,.57);
	ALBEDO=c;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	METALLIC=metal;
	AO=ao;
	AO_LIGHT_AFFECT=.16;
	EMISSION=glow;
}
