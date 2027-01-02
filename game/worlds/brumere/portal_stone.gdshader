shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "workshop_sheet.gdshaderinc"

uniform sampler2D stone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D weather : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D chisel : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 n;
varying flat float seed;
varying float level;

void vertex(){
	local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	n=NORMAL;
	seed=INSTANCE_CUSTOM.z;
	// Only seated jambs and buttresses wick moisture from the pavement.
	// This is relative to the block's bed, independent of city elevation.
	level=INSTANCE_CUSTOM.w>.5 ? local.y : 99.;
}
void fragment(){
	// Colour in the carved profiles describes the sheltered seats between
	// orders. Add rain marks in stone space so they never drift on a rebase.
	vec2 p=local_chart(local,n)+vec2(seed,seed*.37);
	vec2 grain=p*vec2(.492,.541);
	vec3 limestone=workshop_sheet(stone,grain,vec2(seed*31.));
	float track=texture(weather,p*vec2(.841,.088)).g;
	float pits=texture(weather,grain*4.1).r;
	float run=smoothstep(.171,.337,track+.48*pits);
	float foot=1.-smoothstep(.06,.64+3.2*track+.32*pits,level);
	float soot=run*(1.-smoothstep(-.1,.56,n.y))*(.46+.54*track);
	float wet=clamp(.12+.14*passing_mist(.026)+.24*run+.44*foot+.18*n.y
		+planet_weather.y*(.32+.14*run)+planet_weather.x*.16*max(0.,n.y),0.,1.);
	float wear=1.-smoothstep(.011,.067,max(fwidth(grain.x),fwidth(grain.y)));
	float salt=smoothstep(.21,.36,pits)*(1.-smoothstep(.0,.19,abs(foot-.27)));
	vec3 hue=mix(vec3(1.),vec3(.64,.791,.768),foot);
	vec3 patina=mix(vec3(1.),limestone,.24+.48*wear);
	ALBEDO=COLOR.rgb*patina*hue*(1.08+.58*pits-.13*run-.36*wet-.36*soot)+salt*.034;
	NORMAL=relief_normal(VERTEX,NORMAL,grain,texture(chisel,grain).rg,.21+.34*wear);
	ROUGHNESS=filtered_roughness(.869+.116*pits-.415*wet,NORMAL);
	SPECULAR=.31;
}
