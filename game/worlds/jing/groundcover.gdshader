shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled;
#include "res://worlds/jing/soil_pressure.gdshaderinc"
uniform int layer = 0;
uniform sampler2D woodland : hint_default_black, repeat_enable, filter_linear;
uniform vec2 wood_center;
varying vec3 sap;
varying float height;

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
	if (layer==1) fade*=1.-smoothstep(6.+COLOR.b*2.,12.,distance_m);
	if (layer==2) fade=smoothstep(13.,23.,distance_m)*(1.-smoothstep(38.+COLOR.b*9.,56.+COLOR.b*6.,distance_m));
	// Taller grass shares moisture in shallow troughs. Keep the low
	// stratum even on thin ground, where the seed stalks die back.
	float shelter=clamp(.27+.46*damp+.19*sin(dot(p,vec2(-33.,19.)*.01227185))
		+.17*sin(dot(p,vec2(117.,51.)*.01227185)),0.,1.);
	// Troughs carry lush clumps; sun-baked humps break the silhouette.
	// Keep the variation coherent across each blade and its shadow.
	float stand=mix(.74,1.61,shelter)+.19*seed.x;
	stand*=.85+.34*fract(seed.y+COLOR.b*.71);
	float cover=fade*sqrt(vigor)*(.95+.11*shelter);
	float flex=COLOR.r*COLOR.r*UV.y;
	float gust=sin(TIME*1.32+dot(p,vec2(27.,13.)*.01227185));
	float flutter=sin(TIME*2.83-dot(p,vec2(39.,82.)*.01227185)+COLOR.b);
	vec2 lean=vec2(.065,.031)*(gust+.24*flutter)*flex;
	lean+=vec2(.12,-.058)*(1.-shelter)*flex;
	if (print_frame.w>0. && layer!=2 && distance_m<10.) {
		vec3 foot = pressed_cover(MODEL_MATRIX[3].xz+base.xz,damp);
		foot *= 1.-smoothstep(7.5,10.,distance_m);
		stand *= 1.-.91*foot.z;
		lean = lean*(1.-foot.z)+foot.xy*COLOR.r;
	}
	vec2 mirror=step(vec2(.5),seed)*2.-1.;
	NORMAL.xz*=mirror;
	VERTEX.xz=base.xz+((VERTEX.xz-UV2*2.)*mirror+lean)*cover*(1.38+.29*shelter);
	VERTEX.y=grade+VERTEX.y*cover*stand-.013*(1.-cover);
	NORMAL=normalize(NORMAL+vec3(-INSTANCE_CUSTOM.x,.2,-INSTANCE_CUSTOM.y)*.29+vec3(lean.x,0.,lean.y)*2.);
	// Shade the collars where neighbours intercept the sky. A few long
	// amber leaves remain amongst the darker low, broad-leafed rosettes.
	height=COLOR.r;
	float dry=smoothstep(.56,1.06,COLOR.g+.23*(1.-vigor)+.38*(.52-shelter)+.17*height);
	vec3 green=mix(vec3(.036,.055,.009),vec3(.138,.19,.028),COLOR.b);
	green=mix(green,vec3(.056,.089,.017),COLOR.a*.61);
	green*=mix(vec3(1.24,1.02,.82),vec3(.74,.90,.81),shelter);
	vec3 straw=mix(vec3(.087,.053,.018),vec3(.265,.196,.076),COLOR.b);
	float senescent=smoothstep(.58,.85,COLOR.g+.21*height);
	sap=mix(green,straw,max(dry,senescent*.79))*(.151+.92*height)*(.71+.36*vigor);
}

void fragment() {
	// Both sides use the sky-facing tuft normal. An inverted normal
	// under the canopy would make half of the blades appear black.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float width=max(.06,1.-height);
	float chance=1.-smoothstep(.27,.93,fwidth(UV.x)/width);
	float edge=abs(UV.x)/width;
	float rib=(1.-smoothstep(.06,.25,edge))*chance;
	ALBEDO=sap*(.97+.26*rib+.11*chance*smoothstep(.64,1.,edge));
	vec2 floor_at=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
	vec2 floor_uv=floor_at/256.+vec2(.5/1024.);
	vec2 shade=textureLod(woodland,floor_uv,0.).rg*(1.-smoothstep(26.,43.,length(VERTEX)));
	shade*=1.-smoothstep(69.,92.,distance(floor_at,wood_center));
	ALBEDO*=mix(vec3(1.),vec3(.65,.83,.74),shade.r)*(1.-shade.g*(.54-.36*height));
	AO=(.39+.61*height)*(1.-.23*shade.g);
	AO_LIGHT_AFFECT=.39;
	ROUGHNESS=.78;
	BACKLIGHT=sap*vec3(.65,.62,.30)*height;
}
