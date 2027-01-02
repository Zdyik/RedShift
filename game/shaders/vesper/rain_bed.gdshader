shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/vesper/street_air.gdshaderinc"

// Kind numbers match rain_bed.gd. Opaque soil and clipped foliage share
// one draw per patch. No independent shadow light or transparency pass.
uniform bool near_only = false;
uniform bool roof_wind = false;
uniform sampler2D scallop : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D scallop_n : hint_normal,repeat_disable,filter_linear_mipmap;
uniform sampler2D scallop_a : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D thatch : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D thatch_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

// Droplets move outwards from fixed impacts on water, never on dry mulch.
vec2 shower(vec2 q, float timer) {
	vec2 ripple=vec2(0.);
	for (int i=0;i<2;i++){
		vec2 p=q*4.3+float(i)*.48;
		vec2 tile=floor(p);
		vec2 centre=fract(tile*.3137+tile.yx*.177+dot(tile,vec2(.233,.089)));
		float phase=fract(timer*(1.76+.23*centre.x)+centre.y);
		vec2 v=fract(p)-.31-.38*centre;
		float a=length(v)-phase*.31;
		ripple+=v*sin(a*93.)*(1.-smoothstep(.014,.069,abs(a)))*(1.-phase);
	}
	return ripple;
}
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D fern : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D fern_n : hint_normal, repeat_disable, filter_linear_mipmap;
uniform sampler2D fern_mask : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D leaf_n : hint_normal, repeat_disable, filter_linear_mipmap;
uniform sampler2D leaf_mask : repeat_disable, filter_linear_mipmap_anisotropic;
varying flat vec3 eye_in_pass;
varying flat int kind;
varying flat vec4 batch;
varying vec3 local;
varying vec3 dye;
varying vec3 canopy_ray;
varying float up;
varying vec3 local_normal;

void vertex(){
	// Keep the same blade height and coverage threshold in every cascade.
	eye_in_pass=IN_SHADOW_PASS ? (VIEW_MATRIX*MAIN_CAM_INV_VIEW_MATRIX[3]).xyz : vec3(0.);
	kind=int(UV2.x+.5);
	batch=INSTANCE_CUSTOM;
	local=VERTEX;
	up=NORMAL.y;
	local_normal=NORMAL;
	// The edge strip crosses the entire plot. Transform its transverse
	// offset along with the planting so neighbouring mirrored plots agree.
	float direction=1.-2.*batch.a;
	vec3 line=vec3(0.,2.95-VERTEX.y*length(MODEL_MATRIX[1].xyz),direction*1.33-VERTEX.z);
	canopy_ray=mat3(VIEW_MATRIX)*vec3(MODEL_MATRIX[2].x*line.z,line.y,MODEL_MATRIX[2].z*line.z);
	dye=pow(max(COLOR.rgb,vec3(0.)),vec3(2.2));
	if(near_only){
		float d=distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,MODEL_MATRIX[3].xyz);
		VERTEX.y-=smoothstep(13.,23.,d)*.52;
	}
	if(kind>=2 && kind!=6 && UV2.y>.0) {
		vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		vec2 w=street_phase(p.xz);
		float flex=clamp(UV2.y,0.,1.);
		vec3 flow=air_wind(p.xz,TIME-.07-.16*flex,3.);
		float sway=sin(dot(w,vec2(37.,21.))-2.71*TIME+batch.b*TAU);
		float ripple=sin(dot(w,vec2(45.,97.))-6.24*TIME+VERTEX.y*2.2);
		float exposure = roof_wind ? 1.38+.59*batch.g : mix(.86,1.,1.-abs(2.*batch.a-1.));
		float strain=(kind==10 || kind==11 || kind==12)?1.21:1.;
		vec2 wind=flow.xy*(.047+.025*sway)+vec2(-flow.y,flow.x)*(.021*flex*ripple);
		vec2 bend=wind*flex*exposure*strain;
		// Walkable beds can lie beneath an elevated street or canopy.
		// Compute the pressure at the plant's foot in this bed's plane.
		if(!roof_wind && distance(p,MAIN_CAM_INV_VIEW_MATRIX[3].xyz)<18.){
			vec3 foot=vec3(p.x,MODEL_MATRIX[3].y,p.z);
			vec2 push=air_wake3(foot,TIME).xz;
			float h=clamp(VERTEX.y,.0,.55);
			bend+=push*(.56*h*flex);
			VERTEX.y-=h*.34*flex*min(1.,dot(push,push));
		}
		vec2 travel=street_plane(MODEL_MATRIX,bend);
		VERTEX.xz+=travel;
		vec2 tilt=travel*min(3.,.76/max(.16,VERTEX.y));
		NORMAL=normalize(NORMAL+vec3(tilt.x*NORMAL.y,-dot(tilt,NORMAL.xz),tilt.y*NORMAL.y));
	}
}

void fragment(){
	float dist=distance(VERTEX,eye_in_pass);
	float detail=1.-smoothstep(7.,23.,dist);
	float rim=pow(1.-abs(clamp(dot(NORMAL,VIEW),-1.,1.)),3.);
	vec3 c=dye;
	vec3 glow=vec3(0.);
	float moisture=.52+.25*batch.g+.13*sin(local.z*7.+local.x*3.);
	float cavity=COLOR.a;
	float rough=.65;
	float scatter=0.;
	if(kind==0){
		vec2 q=UV+batch.rb;
		vec2 controls=texture(earth_arm,q).rg;
		vec3 mulch=texture(earth,q).rgb;
		vec2 mat_uv=mat2(vec2(.856,.516),vec2(-.516,.856))*q*1.58;
		vec3 litter=texture(thatch,mat_uv).rgb;
		float moss=smoothstep(.31,.95,moisture*.57+1.-cavity+.16*batch.r);
		float water=smoothstep(.17,.85,UV2.y+.28*(controls.r-.49))*sqrt(planet_weather.y);
		c=mix(mulch*vec3(1.58,1.46,1.36),litter*vec3(1.29,1.67,1.31),moss*.9);
		c*=1.-.41*water;
		cavity*=mix(.54,1.,controls.r);
		rough=mix(.33+.34*controls.g,.147,water);
		vec2 xy=mix(texture(earth_n,q).rg,texture(thatch_n,mat_uv).rg,moss);
		NORMAL=relief_normal(VERTEX,NORMAL,q,xy,(.39+.54*detail)*(1.-.94*water));
		if(water>.01){
			// Clamp impacts under the 3.9 m awning and keep its dripping
			// edge. Climate alpha is 0/1 under cover, .5 on open beds.
			float roof=abs(2.*batch.a-1.);
			float edge=local.z*(1.-2.*batch.a);
			float exposure=1.-roof*(1.-smoothstep(-.46,.56,edge));
			vec2 p=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
			vec2 ripple=shower(local.xz+batch.rb,TIME)*detail*planet_weather.x;
			if(dist<16. && planet_weather.x>.001) ripple+=.163*shower_slope(p,TIME,.0011*dist,water,vec2(.0));
			rough+=rain_blur(.0011*dist)*water*exposure;
			vec3 wet_n=normalize(mat3(VIEW_MATRIX)*vec3(ripple.x*exposure,1.,ripple.y*exposure));
			NORMAL=normalize(mix(NORMAL,wet_n,water));
			glow=water*pow(max(0.,1.-abs(dot(VIEW,NORMAL))),3.)*vec3(.13,.22,.32);
		}
	}else if(kind==1){
		vec2 q=(local.xz+local.y*vec2(.44,-.72))*.86+batch.rb;
		vec2 cut=local_chart(local,local_normal)*.92+batch.rg;
		vec3 stone=texture(mineral,cut).rgb;
		float moss=smoothstep(.45,.92,moisture*.56+.26*up+.29*texture(rock,q).r);
		float water=1.-smoothstep(.028,.085,local.y);
		c=mix(stone*vec3(1.09,1.13,1.19),texture(rock,q).rgb*vec3(.77,1.13,.73),moss)*dye*1.54;
		c*=1.-.39*water;
		cavity=.36+.64*smoothstep(.026,.103,local.y);
		rough=.55-.17*moisture-.21*water;
		NORMAL=relief_normal(VERTEX,NORMAL,cut,texture(mineral_n,cut).rg,.83*detail);
		NORMAL=relief_normal(VERTEX,NORMAL,q,texture(rock_n,q).rg,.34*detail);
	}else if(kind==2 || kind==10 || kind==11){
		// A pale raised rib and a dark folded edge run the length of a blade.
		float middle=abs(UV.x-.5);
		float pixel=fwidth(UV.x);
		float rib=(1.-smoothstep(.0,.041+pixel,middle))*detail;
		float curl=UV.x+.035*sin(UV.y*3.+local.x*8.);
		float fibre=sin(73.*curl+UV.y*2.)*(1.-smoothstep(.003,.043,pixel));
		float edge=smoothstep(.31,.49,middle);
		float tip=smoothstep(.79,.99,1.-UV.y+.07*sin(23.*local.x+local.z*6.));
		float gold=kind==10 ? .67*edge+.097*sin(UV.y*2.) : .39*tip;
		c*=.57+.43*(1.-UV.y)+.22*rib+.081*fibre;
		c=mix(c,vec3(.41,.39,.125),gold*.64);
		c*=1.-.31*UV.y*UV.y;
		if(detail>.05){
			vec2 q=vec2(curl*.006,UV.y*.18)+vec2(.083,.139);
			vec3 tissue=texture(leaf,q).rgb;
			c*=.81+.19*clamp(5.3*tissue.g,.06,1.58);
			NORMAL=relief_normal(VERTEX,NORMAL,q,texture(leaf_n,q).rg,.39*detail);
		}
		rough=.53-.21*moisture+.051*fibre;
		scatter=.49;
	}else if(kind==12){
		// Bristles follow the arched flowering culm up to its tip.
		c*=.79+.24*UV.y;
		c+=vec3(.15,.089,.034)*pow(1.-abs(dot(NORMAL,VIEW)),3.);
		rough=.63-.12*moisture;
		scatter=.69;
	}else if(kind==14){
		if(texture(scallop_a,UV,-.31).r<mix(.47,.26,smoothstep(3.,19.,dist))) discard;
		vec3 tissue=texture(scallop,UV).rgb;
		c*=tissue*vec3(1.29,1.47,1.38)*(.63+.61*cavity);
		NORMAL=relief_normal(VERTEX,NORMAL,UV,texture(scallop_n,UV).rg,detail*.87);
		rough=.48-.22*moisture;
		scatter=.53;
	}else if(kind==13){
		vec2 q=vec2(.042+.083*UV.x,.27-.2*UV.y);
		vec3 tissue=texture(leaf,q).rgb;
		float mid=1.-smoothstep(.006,.068+fwidth(UV.x),abs(UV.x-.5));
		float lateral=sin(47.*(UV.y-.43*abs(UV.x-.5)));
		c*=.61+.29*UV.y+.17*mid+.081*lateral*detail+.58*tissue.g;
		NORMAL=relief_normal(VERTEX,NORMAL,q,texture(leaf_n,q).rg,.71*detail);
		rough=.49-.17*moisture;
		scatter=.54;
	}else if(kind==3 || kind==4 || kind==6 || kind==7){
		bool is_fern=kind==3;
		float mask=is_fern?texture(fern_mask,UV,-.31).r:texture(leaf_mask,UV,-.28).r;
		if(mask<mix(.48,.26,smoothstep(3.,33.,dist))) discard;
		vec3 ink=is_fern?texture(fern,UV).rgb:texture(leaf,UV).rgb;
		vec2 xy=is_fern?texture(fern_n,UV).rg:texture(leaf_n,UV).rg;
		vec3 pigment=is_fern?vec3(1.28,1.71,1.45):vec3(1.34,1.53,1.28);
		c=ink*dye*pigment;
		if(kind==3 || kind==4){
			// The fractional part is signed distance to each local central
			// vein. It survives the eight nonuniform regions of the atlas.
			float s=(UV2.x-float(kind))/.36;
			float width=max(.015,fwidth(s));
			float mid=(1.-smoothstep(.008,.031+width,abs(s)))*detail;
			float u=UV.y*(is_fern?31.:26.)-.69*abs(s)-.15*s*s;
			float lateral=1.-smoothstep(.01,.078+fwidth(u),abs(fract(u)-.5));
			lateral*=1.-smoothstep(.073,.41,fwidth(u));
			c*=.86+.17*cavity+.09*mid+.13*lateral*detail;
			c+=vec3(.068,.083,.021)*mid;
			c*=mix(vec3(.74,.89,1.03),vec3(1.25,1.01,.73),.5+.5*sin(local.x*7.3+.8*local.y));
		}
		if(kind==6){
			c=vec3(.59,.24,.074)*dot(ink,vec3(.83,1.27,.46));
			rough=.54;
		}else{
			rough=.56-.29*moisture;
			scatter=is_fern?.45:.32;
		}
		NORMAL=relief_normal(VERTEX,NORMAL,UV,xy,.73*detail);
		if(kind!=6){
			vec2 beads=UV*vec2(43.,97.);
			vec2 offset=fract(beads)-.5;
			float grain=hash12(floor(beads));
			offset+=(hash22(floor(beads))-.5)*.42;
			vec2 drop=offset*vec2(1.12,.81);
			float dew=(1.-smoothstep(.055,.163,length(drop)))*smoothstep(.59,.91,grain)*detail;
			dew*=1.-smoothstep(.14,.65,length(fwidth(beads)));
			NORMAL=relief_normal(VERTEX,NORMAL,UV,.5+offset,dew*2.41);
			rough=mix(rough,.12,dew);
			glow+=vec3(.32,.43,.49)*dew*max(.0,up)*(.11+.31*max(.0,offset.x-offset.y));
		}
	}else if(kind==5){
		float throat=smoothstep(.37,.96,UV.y);
		float stria=sin(UV.x*41.+UV.y*2.4)*(1.-smoothstep(.002,.06,fwidth(UV.x)));
		c=mix(c,vec3(.64,.21,.042),throat*.82)*(.91+.082*stria);
		float ridges=sin(UV.x*82.+UV.y*3.)*(1.-smoothstep(.009,.049,fwidth(UV.x)));
		c*=.86+.26*UV.y+.088*ridges;
		rough=.38-.085*moisture;
		scatter=.64;
	}else if(kind==9){
		glow=c*.23;
	}
	if(kind==7){
		cavity*=.63+.37*smoothstep(1.,6.,local.y);
	}else if(kind>=2 && kind!=8){
		c*=mix(vec3(.79,.98,1.18),vec3(1.11,1.05,.81),batch.r);
	}
	// The cool night sky fills the wet surfaces; waxy foliage transmits
	// the neighbouring lamps. Keep the darkest values under the leaves.
	glow+=c*(.041+.17*rim)*cavity;
	float ceiling=abs(1.-2.*batch.a);
	if(kind!=7 && kind!=8){
		// Indirect blue-hour light and a local warm line reflection. The
		// baked root occlusion dampens this light under dense leaf clusters.
		glow+=c*vec3(.18,.24,.32)*(.61+.39*abs(up))*cavity;
		if(ceiling>.5 && local.y<1.52){
			float energy=(roof_wind?4.21:7.6)/(2.3+dot(canopy_ray,canopy_ray));
			vec3 l=normalize(canopy_ray);
			float diffuse=dot(NORMAL,l);
			float wrap=max(0.,diffuse)+max(-diffuse,0.)*scatter+.19;
			float highlight=pow(max(dot(reflect(-l,NORMAL),VIEW),0.),mix(69.,14.,rough));
			glow+=vec3(1.,.76,.49)*energy*cavity*(c*wrap+highlight*(1.-rough)*.19);
		}
	}else if(kind==7){
		glow+=c*vec3(.09,.21,.22)*(.45+.52*abs(up))*cavity;
	}
	ALBEDO=c;
	EMISSION=glow;
	AO=cavity;
	AO_LIGHT_AFFECT=.72;
	BACKLIGHT=c*scatter;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	SPECULAR=.39;
}
