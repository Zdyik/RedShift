shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 chart;
varying float exposure;
varying flat float tone;
varying flat vec2 chip_uv;

void vertex(){
	// All vertices of one chip share an id. Slide each cluster along its
	// own sleeper, keeping the bottom of the chip inside the ballast.
	float distance_m = length(MODEL_MATRIX[3].xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float fade = 1.-smoothstep(15.,28.,distance_m);
	if (UV.x<0.) {
		chip_uv=vec2(0.);
		float wobble=hash13(vec3(VERTEX.xz*13.,INSTANCE_CUSTOM.z));
		VERTEX.y+=.016*(wobble-.5);
		tone=.98;
		chart=VERTEX.xz*.36+INSTANCE_CUSTOM.zz;
	} else {
		vec2 random=hash22(vec2(INSTANCE_CUSTOM.z*71.,UV.x*3.4));
		chip_uv=random;
		float side=mod(UV.x,2.)<1.?-1.:1.;
		vec2 centre=vec2(side*(.143+.113*random.y),((floor(UV.x*.5)+random.x)/34.-.5)*2.79);
		if(UV.x>=68.) centre=vec2((random.x-.5)*.365,side*(1.403+.117*random.y));
		float gap=length(max(vec2(0.),abs(centre)-vec2(.108,1.37)));
		// The loose chips are faceted, not horizontal. Project the scan
		// on each fracture plane before placement or a vertical facet
		// samples a single row and turns into a striped extrusion.
		chart=local_chart(VERTEX,NORMAL)*.182+random;
		VERTEX.xz+=centre;
		VERTEX.y+=mix(.087,.010,smoothstep(.0,.21,gap));
		tone=.74+.85*random.y;
	}
	VERTEX.y=mix(.012,VERTEX.y,fade);
	vec2 inset = abs(VERTEX.xz)-vec2(.114,1.38);
	float contact = 1.-smoothstep(.0,.095,max(inset.x,inset.y));
	exposure = (1.-.67*contact)*(.48+.52*smoothstep(.028,.11,VERTEX.y));
}

void fragment(){
	vec3 sample_colour = texture(aggregate,chart).rgb;
	if(UV.x>=0.) {
		// Grain on a single chip is subtler than the seams between stones.
		vec3 mineral=textureLod(aggregate,chip_uv,4.).rgb;
		sample_colour=mix(mineral,sample_colour,.43);
	}
	float damp=smoothstep(.31,.73,vnoise2(chart*7.4)+.17*(tone-1.));
	ALBEDO = sample_colour*vec3(1.31,1.2,1.09)*tone*(.66+.56*exposure)*(1.-.14*damp);
	NORMAL = relief_normal(VERTEX,NORMAL,chart,texture(aggregate_n,chart).rg,.83);
	AO = .46+.54*exposure;
	AO_LIGHT_AFFECT = .32;
	ROUGHNESS = .72-.39*damp+.06*(1.-exposure);
}
