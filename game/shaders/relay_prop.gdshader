shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_prop.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform float air = 0.;                  // 1 on the trade canyon's street
uniform vec4 lamps[8];                   // the group's own lamps: place in the model, reach in metres
uniform vec3 lamp_c[8];                  // and colour times strength
uniform int lamp_n = 0;
uniform float lamp_soft = .10;           // how quickly a lamp falls off: small for floodlights
varying vec3 facing;
varying flat vec4 mine;                  // per instance: tint, and whether to use it
varying vec3 local;
void vertex(){
	mine=INSTANCE_CUSTOM;
	PROP_PAINT(fract(sin(dot(MODEL_MATRIX[3].xyz,vec3(1.7,9.2,3.1)))*43.7));
	prop_motion(kind,CUSTOM0.z,VERTEX,NORMAL,UV2,seed);
	local=VERTEX;
	facing=NORMAL;
}
void fragment(){
	Finish f=prop_finish(UV,UV2,clamp(dot(NORMAL,VIEW),0.,1.),mine.rgb,mine.a);
	// Roll highlights over a milled lip without subdividing every fitting.
	vec2 remain=UV2-abs(UV);
	float fine=1.-smoothstep(.01,.085,length(fwidth(at)));
	float edge=min(remain.x,remain.y);
	float size=min(UV2.x,UV2.y);
	float bevel=min(.014,max(.001,size*.19));
	float chamfer=clamp(1.-edge/bevel,0.,1.);
	float machining=vnoise2(UV*vec2(13.,129.));
	float brush=(machining-.5)*.00037*f.metal;
	float trim=(kind==0 || kind==1 || kind==3 || kind==6) && size>.002 ? fine : 0.;
	NORMAL=bump_dd(VERTEX,NORMAL,trim*(brush-.32*bevel*chamfer*chamfer),1.);
	ALBEDO=f.albedo;
	ROUGHNESS=clamp(f.rough+trim*(f.metal*(machining-.5)*.14-chamfer*.10),.055,1.);
	METALLIC=f.metal;
	AO=f.ao;
	AO_LIGHT_AFFECT=.3;
	SPECULAR=.45;
	// A shop's own lamps light it here, pixel by pixel, so the renderer never has to carry them.
	vec3 lit=vec3(0.);
	vec3 n=normalize(facing);
	for(int i=0;i<lamp_n;i++){
		vec3 d=lamps[i].xyz-local;
		float r=length(d);
		float fall=clamp(1.-r/lamps[i].w,0.,1.);
		lit+=lamp_c[i]*fall*fall/(1.+r*r*lamp_soft)*(.18+.82*clamp(dot(n,d/max(r,.01)),0.,1.));
	}
	EMISSION=f.glow/(1.+.056*f.glow)+f.albedo*(1.-f.metal*.6)*lit*f.ao*.86;
	// The canyon's own glow, off the cliffs and the wet deck. Keeps the backs of buildings from going to black.
	if(air>0.) EMISSION+=(f.albedo+.012)*mix(vec3(.30,.13,.30),vec3(.13,.20,.38),clamp(n.y*.5+.5+local.y*.012,0.,1.))*.62*f.ao*air;
	if(air>0.){
		vec3 w=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float thick=air_thick(length(VERTEX))*air;
		EMISSION=mix(EMISSION,air_tint(8.,w.x),thick);
		ALBEDO*=1.-thick;
	}

	vec2 scan_uv=UV*.47;
	float response=clamp((kind==0 || kind==14 || kind==12 ? .42+.53*f.metal : 0.),0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_02_d,scan_uv).g-0.064;
	ALBEDO*=1.+response*clamp(variation*2.9,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_02_n,scan_uv).rg,response*.19);
	float micro_r=texture(metal_plate_02_r,scan_uv).r-0.661;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.36*micro_r,NORMAL);
}
