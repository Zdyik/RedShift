shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/local_air.gdshaderinc"
#include "res://shaders/water_field.gdshaderinc"
#include "bank_contact.gdshaderinc"
uniform vec2 origin;
instance uniform vec2 patch_corner;
varying vec3 local;
varying vec3 pigment;
varying float growth;

void vertex(){
	float scale = INSTANCE_CUSTOM.w;
	float grade = dot(INSTANCE_CUSTOM.xy,UV2);
	float rise = (VERTEX.y-INSTANCE_CUSTOM.z)*scale;
	VERTEX.y += grade;
	local = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 base = (MODEL_MATRIX*vec4(UV2.x,grade+INSTANCE_CUSTOM.z,UV2.y,1.)).xyz;
	// Resolve the 512 m wrap from the transform of each motion-vector
	// sample, including the sample before a floating-origin handoff.
	vec2 p = base.xz+512.*round((patch_corner-base.xz)/512.);
	// Pin submerged roots. Wind at the tips and the pressure of the
	// passing long wave on the lower stalk share the stem's phase.
	vec3 flow=air_wind(base.xz,TIME-.19*max(rise,0.),1.);
	float tremor=sin(dot(p,vec2(1.4,-1.64))+3.82*TIME-rise*1.7);
	// The root and attached leaves have identical pressure for equal rise.
	vec2 bend=flow.xy*(.073+.028*tremor);
	bend+=air_wake3(base,TIME).xz*.49;
	bend*=max(rise,0.);
	if(base.y<.42 && distance(base.xz,MAIN_CAM_INV_VIEW_MATRIX[3].xz)<28.){
		float salt = smoothstep(22900.,23900.,p.y);
		float head = swell_height(p-jetty,TIME,0.,salt);
		float r = distance(base.xz,MAIN_CAM_INV_VIEW_MATRIX[3].xz);
		bend += vec2(-.029,-.049)*smoothstep(-.14,.26,head-base.y)*(1.-smoothstep(15.,28.,r))*rise;
	}
	local.xz += bend;
	VERTEX.xz += vec2(dot(MODEL_MATRIX[0].xz,bend),dot(MODEL_MATRIX[2].xz,bend))/(scale*scale);
	growth = smoothstep(.0,.68,rise);
	pigment = pow(COLOR.rgb,vec3(2.2))*(.39+.71*growth);
}

void fragment(){
	vec3 p = local;
	p.xz += origin;
	float r = distance(local.xz,CAMERA_POSITION_WORLD.xz);
	float blade = UV.y;
	float rib = (1.-smoothstep(.0,.21+fwidth(UV.x),abs(UV.x)))*blade;
	float side = smoothstep(.73,.98,abs(UV.x))*blade;
	vec2 flood = bank_contact(p,r,.44);
	ALBEDO = pigment*(1.+.23*rib-.17*side-.34*flood.y-.12*flood.x);
	AO = .66+.32*growth-.11*flood.y;
	ROUGHNESS = .73-.27*flood.y-.16*flood.x;
	SPECULAR = .23+.16*flood.x;
	BACKLIGHT = ALBEDO*vec3(.81,.72,.49)*blade*growth;
	if(!FRONT_FACING) NORMAL = -NORMAL;
}
