shader_type spatial;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "skyline_filter.gdshaderinc"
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
	// A wrapped atan jumps by a full turn at the back. Differentiate in
	// metric space first, including the narrower slates at the finial.
	vec2 azimuth=vec2(local.z,-local.x)/(TAU*max(.000001,dot(local.xz,local.xz)));
	vec2 ax=vec2(dot(azimuth,dFdx(local.xz)),dFdx(height));
	vec2 ay=vec2(dot(azimuth,dFdy(local.xz)),dFdy(height));
	vec2 footprint=max(vec2(.00001),abs(ax)+abs(ay));
	// Reduce the slate count in steps as the circumference contracts.
	// Courses lap by half a slate. Scalloped cuts mark the dressed bands.
	float course = height/.236;
	float row = floor(course);
	float rows = extent.y/.236;
	float count = 8.*max(1.,floor((1.-row/rows)*extent.x*1.035));
	vec2 cells=footprint*vec2(count,1./.236);
	float detail = 1.-smoothstep(.14,.68,max(cells.x,cells.y));
	float across = a*count+.5*mod(row,2.);
	float tile = hash12(vec2(mod(floor(across),count),row)+cut);
	float x = abs(fract(across)-.5);
	float dressed = step(4.,mod(row,7.));
	float lap = fract(course)-.046-.87*x*x*dressed;
	float width=max(.064,cells.y+1.74*x*dressed*cells.x);
	float shadow = brume_strip(lap,.06,width);
	float joint = brume_strip(.5-x,.012,max(.024,cells.x));
	float lip = brume_strip(lap-.11,.036,width);
	float rib = abs(fract(a*8.)-.5)*radius*.7854;
	float seam = brume_strip(rib,.0405,max(.018,TAU*radius*footprint.x));
	float collar = max(step(.889,local.y),max(1.-step(.023,local.y),
		step(.385,local.y)*(1.-step(.412,local.y))));
	float lead = max(collar,seam*smoothstep(.08,.36,radius));
	vec2 run=vec2(19.,.074), scale=vec2(14.,.6);
	float rain = textureGrad(mineral,vec2(a,height)*run+vec2(cut,0.),ax*run,ay*run).r;
	float grain = textureGrad(mineral,vec2(a,height)*scale+cut,ax*scale,ay*scale).r;
	// Cooler replacement courses and copper wash below the standing seams.
	float wash = (1.-smoothstep(.03,.166+rain*.46,rib))*(1.-lead);
	float dress_filter = bay_coverage(vec2((course-4.)/7.),vec2(3./7.),vec2(cells.y/7.)).x;
	vec3 slate = COLOR.rgb*mix(vec3(1.29),vec3(1.86,1.94,2.24),dress_filter);
	slate *= (.88+grain*1.6)*mix(1.,.51+tile*1.02,detail);
	slate *= 1.+(.36*lip-.49*shadow-.42*joint)*detail;
	slate += vec3(.018,.059,.046)*wash;
	vec3 copper = mix(vec3(.32,.161,.069),vec3(.065,.161,.14),smoothstep(.09,.245,rain));
	ALBEDO = mix(slate,copper*(.69+grain*1.74),lead);
	METALLIC = lead*.57;
	ROUGHNESS = clamp(.68+grain*.47-rain*.79-lead*.15,.28,.94);
	NORMAL = normalize(NORMAL+up*detail*(lip-shadow)*.43*(1.-lead));
	if(finish_detail && detail>0.){
		// Integer wraps join at the back of the cone. Each course has a
		// different offset but keeps the scan continuous across each slate.
		float wraps=max(4.,count*.875);
		vec2 chart=vec2(a*wraps+row*.423,height*2.53+cut);
		float runoff=smoothstep(.04,.34,rain+wash*.16);
		float buffed=lead*.36+(1.-lead)*lip*.23;
		tooling(VERTEX,chart,lead>.5 ? 3. : 4.,detail,buffed,runoff,NORMAL,ROUGHNESS);
	}
	ROUGHNESS=filtered_roughness(ROUGHNESS,NORMAL);
}
