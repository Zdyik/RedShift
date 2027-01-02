shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled;
#include "res://shaders/local_air.gdshaderinc"
#include "res://worlds/jing/soil_pressure.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform int layer = 0;
uniform sampler2D sorrel : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sorrel_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sorrel_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fallen : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fallen_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fallen_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D blade_scan : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D blade_straw : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D blade_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 cuticle;
varying vec3 facing;
uniform sampler2D woodland : hint_default_black, repeat_enable, filter_linear;
uniform vec2 wood_center;
varying vec3 sap;
varying float height;
varying vec3 floor_shade;

void vertex() {
	// Floor sampling follows the same diagonal as Terrain.height(). Rebase
	// by whole 512 m offsets without shifting a root or flipping the wind.
	vec2 cell=mod(MODEL_MATRIX[3].xz,vec2(512.));
	vec2 seed=fract(cell*mat2(vec2(.3397,.7121),vec2(.5831,.3767)));
	vec2 root=fract(UV2+seed);
	vec2 p=cell+root*2.;
	float grade=dot(root,INSTANCE_CUSTOM.xy)+max(0.,root.x+root.y-1.)*INSTANCE_CUSTOM.z;
	float density=.48+.24*sin(dot(p,vec2(39.,13.)*.01227185))
		+.19*sin(dot(p,vec2(-18.,43.)*.01227185))+.14*sin(dot(p,vec2(81.,-103.)*.01227185));
	float soil=round(INSTANCE_CUSTOM.w*1024.);
	float damp=mod(soil,16.)/15.;
	float vigor=floor(soil/16.)/63.*smoothstep(-.18,.55,density+seed.y*.16);
	vec3 base=vec3(root.x*2.,grade,root.y*2.);
	float distance_m=length(MODEL_MATRIX[3].xyz+base-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float fade=1.-smoothstep(13.+COLOR.b*4.,21.+COLOR.b*4.,distance_m);
	// Layer 0 draws *and* casts with the rolled, multi-section blade.
	// Both simplified passes grow out of the same roots once it recedes.
	if (layer!=0) fade=smoothstep(13.,23.,distance_m)*(1.-smoothstep(38.+COLOR.b*9.,56.+COLOR.b*6.,distance_m));
	if (layer==1) fade*=1.-smoothstep(29.+COLOR.b*5.,41.,distance_m);
	// Taller grass shares moisture in shallow troughs. Keep the low
	// stratum even on thin ground, where the seed stalks die back.
	float shelter=clamp(.27+.46*damp+.19*sin(dot(p,vec2(-33.,19.)*.01227185))
		+.17*sin(dot(p,vec2(117.,51.)*.01227185)),0.,1.);
	// Troughs carry lush clumps; sun-baked humps break the silhouette.
	// Keep the variation coherent across each blade and its shadow.
	float cliff=smoothstep(.82,1.78,length(INSTANCE_CUSTOM.xy));
	float stand=(mix(.74,1.52,shelter)+.21*seed.x)*(1.-.32*cliff);
	vec2 aspect=INSTANCE_CUSTOM.xy/max(length(INSTANCE_CUSTOM.xy),.01);
	stand*=.85+.34*fract(seed.y+COLOR.b*.71);
	float cover=fade*sqrt(vigor)*(.91+.135*shelter);
	// The atlas is a 256 m torus. Sample the root, so an overhanging
	// blade and its shadow receive the same shelter through the wind.
	vec2 floor_uv=(MODEL_MATRIX[3].xz+base.xz)/256.+vec2(.5/1024.);
	vec4 meadow = textureLod(woodland,floor_uv,0.);
	float near_field = 1.-smoothstep(26.,43.,distance_m);
	floor_shade=meadow.rgb*near_field;
	float grove=floor_shade.r;
	float patch=smoothstep(.19,.82,.39+.29*sin(dot(p,vec2(117.,283.)*.01227185))
		+.19*sin(dot(p,vec2(-336.,81.)*.01227185))+.16*seed.y);
	bool fallen_leaf=COLOR.a>.89 && COLOR.a<.96;
	bool floor_leaf=COLOR.a>.59 && COLOR.a<.89;
	if(floor_leaf){
		cover*=1.-smoothstep(3.12,5.45,distance_m);
		stand*=1.05+.38*shelter;
	}else if(!fallen_leaf){
		// Long pasture grasses retreat in damp shade. Short tufts
		// spread out across the light gaps instead of forming a fence.
		float under=clamp(grove+.26*damp+.19*shelter,0.,1.);
		float tall=1.-smoothstep(.10,.30,COLOR.a);
		stand*=mix(1.,mix(.39,.81,patch),under*tall);
		stand*=mix(.71,1.10,patch);
		stand*=1.-.32*floor_shade.g;
	}else{
		float drift=clamp(.24*damp+.79*floor_shade.b+.37*grove+.39*patch-.17,0.,1.);
		cover=fade*(1.-smoothstep(3.7,6.6,distance_m))*smoothstep(.001,.18,drift-.57*COLOR.b);
		// Only this 2 m cell's two gradients are available. Shrink leaves
		// touching an outer wall to avoid extrapolating over a crest.
		vec2 rim=2.*min(root,vec2(1.)-root);
		cover*=clamp((min(rim.x,rim.y)-.009)*7.1,0.,1.);
		stand=1.;
	}
	cover *= mix(1.,smoothstep(.53,.96,meadow.a),near_field);
	float lever=COLOR.r;
	if(floor_leaf)lever*=smoothstep(.0,.055,VERTEX.y);
	float flex=fallen_leaf ? 0. : lever*lever*(COLOR.a>.74 && COLOR.a<.86 ? .061 : UV.y);
	flex*=1.-grove*.64;
	vec3 plant=MODEL_MATRIX[3].xyz+base;
	vec3 flow=air_wind(plant.xz,TIME-.12*COLOR.r-.08*COLOR.b,0.);
	float flutter=sin(TIME*5.32-dot(p,vec2(39.,82.)*.01227185)+COLOR.b*6.-COLOR.r*1.3);
	vec2 lean=flow.xy*(.099+.042*flutter)*flex;
	lean+=(vec2(.092,-.045)*(1.-shelter)-aspect*cliff*.108)*flex;
	// The passing leg parts the blades before the sole presses them.
	// Keep rooted collars fixed and allow the print to override springback.
	if(layer==0 && !fallen_leaf && distance_m<10.){
		vec2 wake=air_wake3(plant,TIME).xz;
		lean+=wake*(.205*lever*smoothstep(.0,.31,VERTEX.y));
		stand*=1.-.39*dot(wake,wake);
	}
	if (print_frame.w>0. && layer==0 && distance_m<10.) {
		vec3 foot = pressed_cover(MODEL_MATRIX[3].xz+base.xz,damp);
		foot *= 1.-smoothstep(7.5,10.,distance_m);
		stand *= 1.-(fallen_leaf ? .71 : .91)*foot.z;
		lean = lean*(1.-foot.z)+foot.xy*(fallen_leaf ? .04 : lever);
	}
	vec2 mirror=step(vec2(.5),seed)*2.-1.;
	NORMAL.xz*=mirror;
	vec2 dxz=((VERTEX.xz-UV2*2.)*mirror+lean)*cover;
	if(!fallen_leaf) dxz*=1.21+.21*shelter;
	VERTEX.xz=base.xz+dxz;
	VERTEX.y=grade+VERTEX.y*cover*stand-.013*(1.-cover);
	if(fallen_leaf){
		// Project the *whole* leaf onto the terrain triangles. A single
		// height per plant leaves a floating uphill/downhill edge.
		vec2 contact=root+dxz*.5;
		VERTEX.y+=dot(dxz*.5,INSTANCE_CUSTOM.xy)+INSTANCE_CUSTOM.z*
			(max(0.,contact.x+contact.y-1.)-max(0.,root.x+root.y-1.));
	}
	NORMAL=normalize(NORMAL+vec3(-INSTANCE_CUSTOM.x,.2,-INSTANCE_CUSTOM.y)*.29+vec3(lean.x,0.,lean.y)*2.);
	// Shade the collars where neighbours intercept the sky. A few long
	// amber leaves remain amongst the darker low, broad-leafed rosettes.
	facing=MODELVIEW_NORMAL_MATRIX*NORMAL;
	height=COLOR.r;
	float dry=smoothstep(.65,1.08,COLOR.g+.19*(1.-vigor)+.37*(.48-shelter)+.11*height);
	vec3 green=mix(vec3(.024,.063,.013),vec3(.147,.21,.031),COLOR.b);
	green=mix(green,vec3(.056,.089,.017),COLOR.a*.61);
	green*=mix(vec3(1.24,1.02,.82),vec3(.74,.90,.81),shelter);
	vec3 straw=mix(vec3(.087,.053,.018),vec3(.265,.196,.076),COLOR.b);
	float senescent=smoothstep(.65,.92,COLOR.g+.17*height);
	float brittle=max(dry,senescent*.79);
	float fresh=clamp(.55*grove+.46*damp+.36*shelter,0.,1.);
	brittle*=1.-.66*fresh;
	green=mix(green,mix(vec3(.018,.071,.011),vec3(.119,.219,.031),COLOR.b),.62*fresh);
	cuticle=vec3(brittle,COLOR.b,COLOR.a);
	if(COLOR.a>.74 && COLOR.a<.86) green=mix(vec3(.026,.071,.014),vec3(.094,.162,.018),COLOR.b);
	sap=mix(green,straw,brittle)*(.185+.89*smoothstep(0.,.79,height))*(.77+.32*vigor);
	if(fallen_leaf) cuticle.x=COLOR.g;
}

void fragment() {
	// A folded cross-section catches thin bands of light on the rolled
	// edge. At distance the analytic rib is filtered out before aliasing.
	vec3 n=normalize(facing);
	float width=max(.10,1.-height*height);
	float x=clamp(UV.x/width,-1.,1.);
	float grad=fwidth(x);
	float chance=1.-smoothstep(.29,1.16,grad);
	float edge=abs(x);
	float rib=(1.-smoothstep(.012,.115+grad*.34,edge))*chance;
	float detail=1.-smoothstep(2.25,7.7,length(VERTEX));
	float relief=0.;
	float hue=1.;
	bool oxalis=cuticle.z>.74 && cuticle.z<.86;
	bool fallen_leaf=cuticle.z>.89 && cuticle.z<.96;
	if(layer==0 && detail>.001 && !oxalis && !fallen_leaf) {
		// Two straight lengths within the grass scan. Both channels track
		// the centre line rather than crossing neighbouring blades.
		float stripe=step(.49,cuticle.y);
		vec2 chart=vec2(mix(829.5+1.5*height,802.5+2.*height,stripe)+x*2.93,
			524.-height*186.+(cuticle.y-.5)*31.)/1024.;
		vec3 tissue=mix(texture(blade_scan,chart).rgb,texture(blade_straw,chart).rgb,cuticle.x);
		vec2 fold=texture(blade_n,chart).rg*2.-1.;
		relief=fold.x*.62+fold.y*.28;
		hue=mix(1.,clamp(.49+dot(tissue,vec3(1.25,3.05,.39)),.52,1.71),detail);
		vec3 side=dFdx(VERTEX)*dFdx(x)+dFdy(VERTEX)*dFdy(x);
		n=normalize(n+side/max(length(side),.000001)*detail*(.36*x+relief+.22*sin(x*PI)));
	}
	NORMAL=n;
	ALBEDO=sap*hue*(.91+.39*rib+.16*chance*smoothstep(.62,.97,edge));
	if(oxalis) {
		if(texture(sorrel_a,UV,-.19).r<.46) discard;
		vec3 blade=texture(sorrel,UV).rgb;
		ALBEDO=(.65+cuticle.y*.43)*blade*(.38+height*.69)+sap*.18;
		NORMAL=relief_normal(VERTEX,n,UV,texture(sorrel_n,UV).rg,.89);
	}
	vec2 shade=floor_shade.rg;
	ALBEDO*=mix(vec3(1.),vec3(.65,.83,.74),shade.r)*(1.-shade.g*(.54-.36*height));
	AO=(.39+.61*height)*(1.-.23*shade.g);
	AO_LIGHT_AFFECT=.39;
	ROUGHNESS=.61+.16*cuticle.x+.065*relief;
	// Suppress blue sky reflection on the dark collars and leave just
	// a low sheen on pale new tips. Indirect specular also needs masking.
	SPECULAR=.067+.149*height;
	BACKLIGHT=ALBEDO*vec3(1.04,1.08,.62)*(.19+.67*height)*(.78+.31*edge);
	if(fallen_leaf){
		float alpha=texture(fallen_a,UV,-.19).r;
		if(alpha<.47) discard;
		vec3 plate=texture(fallen,UV,-.19).rgb;
		float vein=dot(plate,vec3(.32,.61,.07));
		vec3 dry=mix(vec3(.19,.101,.029),vec3(.071,.027,.01),cuticle.x);
		ALBEDO=dry*clamp(.19+vein*6.2,.28,1.74)*(.73+.47*cuticle.y)*(1.-.34*shade.x);
		NORMAL=relief_normal(VERTEX,n,UV,texture(fallen_n,UV).rg,.89);
		BACKLIGHT=vec3(0.);
		AO=.66-.24*shade.y;
		ROUGHNESS=.68-.19*shade.r;
		SPECULAR=.16;
	}
	float wet_tip = planet_weather.y*(.34+.66*height);
	ALBEDO *= 1.-.22*wet_tip;
	ROUGHNESS *= 1.-.27*wet_tip;
	float frost = smoothstep(.19,.82,planet_wind.z)*smoothstep(.61,.96,height+.11*cuticle.y);
	ALBEDO = mix(ALBEDO,vec3(.35,.416,.45),frost*(1.-.68*shade.x));
}
