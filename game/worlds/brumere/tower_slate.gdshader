shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D mineral : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying flat vec2 extent;
varying flat float cut;
varying vec3 up;

void vertex() {
	local = VERTEX;
	extent = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	cut = INSTANCE_CUSTOM.z;
	up = normalize(MODELVIEW_MATRIX[1].xyz);
}

void fragment() {
	float a = atan(local.x,local.z+.000001)/TAU+.5;
	float radius = length(local.xz)*extent.x;
	float height = local.y*extent.y;
	float px = max(.001,length(fwidth(local*extent.xyx)));
	float detail = 1.-smoothstep(.047,.158,px);
	// Reduce the slate count in steps as the circumference contracts.
	// Courses lap by half a slate. Scalloped cuts mark the dressed bands.
	float course = height/.236;
	float row = floor(course);
	float rows = extent.y/.236;
	float count = 8.*max(1.,floor((1.-row/rows)*extent.x*1.035));
	float across = a*count+.5*mod(row,2.);
	float tile = hash12(vec2(mod(floor(across),count),row)+cut);
	float x = abs(fract(across)-.5);
	float dressed = step(4.,mod(row,7.));
	float lap = fract(course)-.046-.87*x*x*dressed;
	float aa = clamp(px/.32,.016,.38);
	float shadow = 1.-smoothstep(.025,.095+aa,abs(lap));
	float joint = smoothstep(.49-aa,.51,x);
	float lip = 1.-smoothstep(.012,.061+aa,abs(lap-.11));
	float rib = abs(fract(a*8.)-.5)*radius*.7854;
	float seam = 1.-smoothstep(.031,.049+px,rib);
	float collar = max(step(.889,local.y),max(1.-step(.023,local.y),
		step(.385,local.y)*(1.-step(.412,local.y))));
	float lead = max(collar,seam*smoothstep(.08,.36,radius));
	float rain = texture(mineral,vec2(a*19.+cut,height*.074)).r;
	float grain = texture(mineral,vec2(a*14.,height*.6)+cut).r;
	// Cooler replacement courses and copper wash below the standing seams.
	float wash = (1.-smoothstep(.03,.166+rain*.46,rib))*(1.-lead);
	vec3 slate = COLOR.rgb*mix(vec3(1.29),vec3(1.86,1.94,2.24),dressed);
	slate *= (.88+grain*1.6)*mix(1.,.51+tile*1.02,detail);
	slate *= 1.+(.36*lip-.49*shadow-.42*joint)*detail;
	slate += vec3(.018,.059,.046)*wash;
	vec3 copper = mix(vec3(.32,.161,.069),vec3(.065,.161,.14),smoothstep(.09,.245,rain));
	ALBEDO = mix(slate,copper*(.69+grain*1.74),lead);
	METALLIC = lead*.57;
	ROUGHNESS = clamp(.68+grain*.47-rain*.79-lead*.15,.28,.94);
	NORMAL = normalize(NORMAL+up*detail*(lip-shadow)*.43*(1.-lead));
}
