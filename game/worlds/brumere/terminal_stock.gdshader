shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D weather : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 p;
varying vec2 hem;

void vertex(){
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 local = VERTEX*scale;
	p = abs(NORMAL.x)>.5 ? local.zy : local.xy;
	hem = scale.y*.5+vec2(local.y,-local.y);
}

void fragment(){
	// Soot under cornices and vertical moisture staining down the brickwork.
	vec2 brick = p*vec2(3.65,10.5);
	brick.x += floor(brick.y)*.5;
	vec2 edge = min(fract(brick),1.-fract(brick));
	float px = max(.0001,length(fwidth(p)));
	float fade = 1.-smoothstep(.062,.23,px);
	float seam = smoothstep(.011,.04+min(.16,px),min(edge.x,edge.y*.42));
	float grain = texture(weather,p*.48).r;
	float stain = vnoise2(p*vec2(1.35,.19))*.41+texture(weather,p*vec2(.68,.045)).r;
	float soot = 1.-smoothstep(.05,2.61+3.*stain,min(hem.x,hem.y));
	float firing = hash12(floor(brick));
	float grime = clamp(1.12-.6*stain-.37*soot,.24,.98);
	float bevel = mix(1.,seam,fade);
	float height = fade*(.005*seam + .003*grain + .002*firing);
	vec3 base = COLOR.rgb*(.64+1.77*grain)*(1.+fade*(firing-.5)*.72);
	ALBEDO = mix(vec3(.118,.107,.092),base,bevel)*grime;
	ROUGHNESS = .84-.49*stain;
	NORMAL = bump_dd(VERTEX,NORMAL,height,.81);
}
