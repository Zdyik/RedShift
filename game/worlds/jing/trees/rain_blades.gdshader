shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/air_field.gdshaderinc"

uniform int family = 0;
uniform sampler2D sheath : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plate_diff : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D plate_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D plate_alpha : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D plate_rough : filter_linear_mipmap, repeat_disable;
uniform sampler2D rind : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_light : filter_linear_mipmap, repeat_enable;
uniform sampler2D tissue : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fibre_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float daylight=1.;
varying vec3 outward;
varying float sun;


void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// COLOR.b is continuous along the petiole, keel and both laminae.
	// The midrib and sheath do not receive the independent edge torque.
	vec3 flow=air_wind(p.xz,TIME-.14*COLOR.g-.32*COLOR.b,0.);
	float recoil=sin(TIME*2.49+COLOR.g*TAU-2.1*COLOR.b);
	float bend=(family==1?.227:.118)*(.88+.38*recoil)*COLOR.b;
	vec2 drift=flow.xy*bend;
	vec3 shear=transpose(MODEL_NORMAL_MATRIX)*vec3(drift.x,-.24*bend*flow.z,drift.y);
	if(COLOR.a>.72){
		float turn=sin(4.38*TIME+COLOR.g*TAU-2.6*UV2.y+.77*VERTEX.y);
		float torsion=turn*(.21+.79*flow.z)*abs(UV2.y);
		vec3 across=vec3(VERTEX.z,0.,-VERTEX.x);
		across*=inversesqrt(.10+dot(across,across));
		VERTEX+=NORMAL*(UV2.x*torsion*(family==1?.079:.047));
		NORMAL=normalize(NORMAL-across*(.19*torsion));
	}
	VERTEX+=shear;
	outward=MODELVIEW_NORMAL_MATRIX*NORMAL;
	sun=.5+.5*sin(dot(MODEL_MATRIX[3].xz,vec2(255.,354.)*TAU/512.));
}
vec2 scatter(vec2 p){
	vec3 q=fract(p.xyx*vec3(.11369,.13787,.14369));
	q+=dot(q,q.yzx+19.19);
	return fract((q.xx+q.yz)*q.zy);
}
// Between the large vascular bundles, fine polygonal areoles are only
// resolved from arm's length. Filter them away before they span a pixel.
float reticulum(vec2 p){
	vec2 a=floor(p),q=fract(p);
	vec2 pair=vec2(5.);
	for(int i=-1;i<=1;i++){
		for(int j=-1;j<=1;j++){
			vec2 zone=vec2(float(i),float(j));
			vec2 delta=zone+.13+.74*scatter(a+zone)-q;
			float d=dot(delta,delta);
			pair=vec2(min(pair.x,d),min(pair.y,max(pair.x,d)));
		}
	}
	return 1.-smoothstep(.01,.092,pair.y-pair.x);
}
void fragment(){
	float x=UV2.x;
	float t=UV2.y;
	float edge=abs(x);
	float age=COLOR.g;
	float tone=COLOR.r;
	// Leaf anatomy is fixed. Only the lighting frame changes sides.
	vec3 normal=normalize(outward);
	float side=dot(VIEW,normal)<0.?-1.:1.;
	RADIANCE=vec4(0.);
	vec3 up=normalize(mat3(INV_VIEW_MATRIX)*normal);
	float sky=smoothstep(-.5,.7,up.y);
	if(COLOR.a<.72){
		float roll=COLOR.a<.28 ? .3:1.;
		float vein=UV.x+.017*sin(11.*UV.y+tone*6.)+.014*sin(18.*UV.x-UV.y*2.3);
		vec2 chart=vec2(vein*1.25,UV.y*.68+age);
		vec3 fibre=texture(sheath,chart).rgb;
		vec2 seam=texture(fibre_n,chart).rg*2.-1.;
		float streak=texture(sheath,vec2(vein*1.9,UV.y*.12+tone)).g;
		float grain=clamp(.54+fibre.r*4.8+1.4*streak,.6,1.34);
		vec2 grain_uv=vec2(vein,.92*UV.y)+vec2(tone*1.36,age*2.7);
		// The tight pale fibres run along the leaf sheath, while the wider
		// mottling spreads across it, strongest where the bases overlap.
		vec3 ridges=texture(rind,grain_uv*vec2(1.6,.24)).rgb;
		vec3 freckles=texture(sheath,grain_uv*vec2(.64,2.6)).rgb;
		float veins=clamp((ridges.g-.137)*3.4,-.44,.63);
		float mottles=smoothstep(.065,.16,freckles.g+.023*veins);
		vec3 fibrous=mix(vec3(.061,.118,.037),vec3(.218,.29,.118),tone);
		float scar=smoothstep(.152,.242,streak+fibre.r*.87+.02*veins);
		vec3 across=dFdx(VERTEX)*dFdx(UV.x)+dFdy(VERTEX)*dFdy(UV.x);
		vec3 crease=across/max(.000000001,length(across));
		if(COLOR.a<.28){
			float dry=1.-smoothstep(.09,.62,UV.y+.14*sin(26.*vein+age*3.)+.34*streak-.12);
			if(tone<.22)dry=.91;
			float stripe=.5+.5*cos(TAU*vein+6.*age);
			fibrous=mix(vec3(.15,.236,.083),vec3(.264,.103,.033),dry);
			fibrous*=1.-.27*stripe;
			fibrous=mix(fibrous,vec3(.039,.019,.009),scar*.7);
			grain=clamp(.24+4.4*fibre.r+1.68*streak+veins,.22,1.75);
			float stains=smoothstep(.07,.135,texture(sheath,chart*vec2(.7,1.9)).r+.036*veins);
			fibrous=mix(fibrous,vec3(.038,.021,.012),.53*stains*dry);
			fibrous+=vec3(.131,.093,.043)*max(0.,veins)*(.2+dry);
			seam.x+=veins*.68;
			if(COLOR.a>.19){
				float lip=smoothstep(.68,.995,edge+.13*veins);
				fibrous=mix(fibrous,vec3(.31,.206,.085),lip*(.32+dry*.41));
			}
		}else{
			float base=1.-smoothstep(.04,.37,t+.05*grain);
			fibrous=mix(fibrous,vec3(.171,.074,.026),base*.73);
			fibrous*=.86+.17*cos(6.28*(vein*3.+tone+.13*t));
			if(COLOR.a>.58)fibrous=vec3(.228,.315,.102);
			fibrous=mix(fibrous,vec3(.035,.014,.008),scar*.42);
			float moss=clamp(1.-t,.0,1.);
			fibrous=mix(fibrous,vec3(.284,.326,.135),mottles*(.13+.26*moss));
			grain*=.99+.62*veins+.39*(mottles-.46);
			seam.x+=veins*.52;
			float discolor=smoothstep(.66,.88,moss+.18*veins-.18*mottles);
			fibrous=mix(fibrous,vec3(.134,.046,.028),discolor*.52);
		}
		ALBEDO=fibrous*(.75+.29*t)*grain;
		BACKLIGHT=ALBEDO*.27;
		ROUGHNESS=clamp(.46+.27*(1.-roll)+seam.g*.27+.16*veins,.34,.83);
		SPECULAR=.26;
		NORMAL=normalize(normal+crease*seam.x*(.34-.14*roll))*side;
	}else{
		// Use the original UV slopes for tangent directions, even when
		// a blade has been rolled or the image chart is rotated.
		vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
		vec2 u=dFdx(UV),v=dFdy(UV);
		vec3 tx=cross(dy,normal)*u.x+cross(normal,dx)*v.x;
		vec3 ty=cross(dy,normal)*u.y+cross(normal,dx)*v.y;
		float norm=inversesqrt(max(1.e-15,max(dot(tx,tx),dot(ty,ty))));
		tx*=norm;
		ty*=norm;
		float alpha=texture(plate_alpha,UV,-.32).r;
		vec3 scan=texture(plate_diff,UV,-.28).rgb;
		vec2 relief=texture(plate_nor_gl,UV,-.22).rg*2.-1.;
		float wax=texture(plate_rough,UV).r;
		float near_fade=1.-smoothstep(2.,8.,length(VERTEX));
		float line=1.-smoothstep(.003,.014+min(.024,fwidth(x)),edge);
		float groove=sin((t-.058*edge)*369.+.5*sin(31.*t)+.73*edge)*near_fade;
		if(family!=1 && alpha<.47)discard;
		if(family==0){
			// Opposite leaf tips also occupy the corners of the atlas.
			if(t>.71 && edge>1.12-1.76*(t-.71))discard;
			if(t<-.03 && abs(x)<.118*(1.-t*2.))discard;
			if(t<-.12 && edge>.76 && UV.y<.69 && UV.x>.424)discard;
		}
		if(family==1){
			// A tear begins at the edge, narrowing towards the midrib.
			float rib=(t-.053*edge+.004*sin(9.*x+tone*6.))*23.+tone*4.;
			vec2 randomness=scatter(vec2(floor(rib),sign(x)+floor(19.*tone)));
			float torn=smoothstep(.28+.46*randomness.y,1.,edge);
			float tip=min(smoothstep(.07,.19,t),1.-smoothstep(.88,.98,t));
			float gap=(.024+.149*randomness.x)*torn*tip;
			if(randomness.x>.48 && abs(fract(rib)-.51)<gap)discard;
			relief.x+=.19*torn*cos(6.283*rib);
		}
		vec3 pigment=scan;
		if(family==0){
			// Shield leaves retain the yellow lateral veins. Cool the
			// intervening lamina, with more chlorophyll in older leaves.
			pigment*=vec3(.46,.636,.472);
			pigment+=smoothstep(.29,.8,scan.g)*vec3(.056,.083,.035);
		}else if(family==1){
			pigment=scan*vec3(1.59,2.36,1.32)+vec3(.022,.058,.012);
			pigment*=.96+.069*groove;
			relief.y+=.11*groove;
		}else if(family==2){
			pigment=pigment*vec3(.97,1.59,.79)+vec3(.008,.026,.005);
		}else{
			pigment*=vec3(1.28,1.68,1.22);
		}
		pigment=mix(pigment,vec3(.30,.405,.107),line*(family==1?.59:.15));
		float fine_width=max(length(u),length(v))*256.;
		if(near_fade>.05 && family!=1){
			vec3 soft=texture(plate_diff,UV,2.3).rgb;
			pigment+=.38*clamp(scan-soft,vec3(-.07),vec3(.12))*near_fade;
			if(fine_width<.46){
				float lace=reticulum(UV*vec2(318.,265.)+3.5*relief);
				float amount=(1.-smoothstep(.14,.46,fine_width))*(lace-.13);
				pigment+=amount*vec3(.018,.021,.009);
				wax+=amount*.11;
			}
		}
		pigment*=mix(vec3(1.10,1.12,.77),vec3(.68,.79,.86),age)*(.79+.32*tone+.14*sun);
		// Pool rain on the upper surface. Perturb the normal inside each
		// bead and leave small, irregular specular highlights at grazing angles.
		// Preserve the low frequencies of the broad leaf, borrow only
		// small mesophyll changes from an independently scanned lamina.
		float bead=0.;
		if(near_fade>.01){
			vec2 patch_uv=vec2(.164,.158)+vec2(.069*x,.092*(.43-t))+.008*relief;
			vec3 leaf_plate=texture(tissue,patch_uv,-.6).rgb;
			vec3 average=texture(tissue,patch_uv,2.8).rgb;
			float mottling=clamp((leaf_plate.g-average.g)*2.5,-.21,.23);
			float wax_diff=texture(plate_rough,UV,1.8).r-wax;
			pigment*=1.+near_fade*(mottling-.24*wax_diff);
			float dry_edge=smoothstep(.70,.95,edge+.64*mottling+.22*age+.18*relief.x);
			float old=age*age*dry_edge*smoothstep(.23,.77,wax+.52*mottling);
			pigment=mix(pigment,vec3(.215,.122,.029)*(.67+leaf_plate.r),old*.83*near_fade);
			wax+=.21*old-.21*mottling;
		}
		if(near_fade>.01){
			float age_noise=texture(plate_rough,UV*vec2(.21,.18)+vec2(.13,.104)).r;
			float patch=smoothstep(.82,.98,age+.13*sin(t*37.+x*3.1));
			float margin=smoothstep(.65,.99,edge+.45*(age_noise-.5));
			pigment=mix(pigment,pigment*vec3(1.62,1.01,.67),near_fade*patch*margin);
		}
		if(near_fade>.01 && sky>.01 && side>.0){
			vec2 cell=UV*vec2(385.,411.);
			vec2 seed=scatter(floor(cell));
			vec2 q=(fract(cell)-.21-.58*seed)*vec2(1.,.94);
			float r=.058+.194*seed.x*seed.x;
			float dew = smoothstep(.0,.06,seed.y-.93+.29*planet_weather.y);
			bead=(1.-smoothstep(.68,1.,length(q)/r))*dew*near_fade*sky;
			relief+=q*(bead*.89/r);
			pigment*=1.-bead*.26;
			pigment+=vec3(.29,.33,.36)*bead*smoothstep(.63,1.,dot(q/r,vec2(.92,-.64)));
		}
		vec3 bump=tx*relief.x+ty*relief.y;
		NORMAL=normalize(normal+bump*(.69+.52*near_fade))*side;
		if(side<0.)pigment=mix(pigment,vec3(dot(pigment,vec3(.28,.58,.14)))*vec3(.91,1.18,.83),.36);
		ALBEDO=pigment*(.99+.17*sky);
		ROUGHNESS=mix(clamp(.236+.48*wax+(side<0.?.104:0.),.344,.735),.138,bead);
		SPECULAR=.29+.23*bead;
		if(daylight>.01 && near_fade>.002){
			// The wax reflects the canopy, rather than unoccluded sky.
			vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
			vec2 probe=vec2(atan(ray.x,ray.z)/TAU+.5,acos(clamp(ray.y,-1.,1.))/PI);
			vec3 radiance=textureLod(forest_light,probe,1.2+6.1*ROUGHNESS).rgb;
			RADIANCE=vec4(min(radiance,vec3(2.4)),.64*daylight*near_fade*(1.-.64*planet_weather.z));
		}
		BACKLIGHT=pigment*vec3(1.02,1.,.55)*(.68+.19*sky)*(1.-.6*line);
		AO=.75+.25*smoothstep(-.35,.64,t);
		AO_LIGHT_AFFECT=.21;
	}
}
