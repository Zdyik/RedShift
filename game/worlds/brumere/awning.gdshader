shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"

uniform sampler2D oilcloth : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D heavy : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fine : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D thread : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying flat int bolt;
varying vec2 cloth;
varying vec2 yarn;

void vertex(){
	int id = int(round(COLOR.a*64.));
	bolt = id/8;
	// Four sewn strips make one bay. Alternate the cut at the supporting
	// ribs to align the outer stripes and avoid a repeating cut edge.
	float u = (float(id%8)+UV.x)*.25;
	cloth = vec2(1.-abs(1.-u),UV.y);
	yarn = vec2(u*3.25,UV.y*2.37)+INSTANCE_CUSTOM.z;
}

void fragment(){
	vec2 tile = vec2(float(bolt%2),float((bolt/2)%2));
	vec2 guard = min(fwidth(cloth)*.8+vec2(.009,.014),vec2(.18));
	vec2 st = (tile+clamp(cloth,guard,1.-guard))*.5;
	vec2 dx = dFdx(cloth)*.5, dy = dFdy(cloth)*.5;
	vec3 dyed;
	if(bolt<4) dyed = textureGrad(heavy,st,dx,dy).rgb;
	else dyed = textureGrad(fine,st,dx,dy).rgb;
	// Select the ground cloth under the existing print. Its warp follows
	// the whole curved bay, including the turn over the front roller.
	float page = 1.;
	float reference = .054;
	if(bolt==1 || bolt==4){ page = 0.; reference = .115; }
	else if(bolt==2 || bolt==6){ page = 2.; reference = .048; }
	else if(bolt==5){ page = 3.; reference = .355; }
	else if(bolt==3){ page = 4.; reference = .214; }
	vec2 weave = cloth*vec2(5.25,3.87);
	vec3 yarn_dye = patina_repeat(oilcloth,page,weave,max(length(dFdx(weave)),length(dFdy(weave))));
	float nap = clamp((dot(yarn_dye,vec3(.3,.6,.1))+.014)/(reference+.014),.45,1.89);
	// The fold below the last printed stripe shows the plain ground cloth.
	float tape = smoothstep(.973,.985,cloth.y);
	dyed = mix(dyed*(.44+.56*nap),yarn_dye,.14+.62*tape);
	vec2 fibre = texture(thread,yarn).rg;
	float damp = smoothstep(.61,.965,cloth.y+.08*(fibre.x-.5));
	// The fold holds water after the upper face has drained.
	float wet = planet_weather.y*(.39+.34*damp)+.23*planet_weather.x;
	ALBEDO = dyed*COLOR.rgb*(.95-.13*damp-.127*wet);
	NORMAL = relief_normal(VERTEX,NORMAL,yarn,fibre,.31);
	ROUGHNESS = filtered_roughness(.83-.21*damp+.079*(nap-1.)-.214*wet,NORMAL);
}
