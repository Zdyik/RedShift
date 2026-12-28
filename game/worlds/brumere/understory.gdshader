shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D clumps : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D clumps_cut : filter_linear_mipmap, repeat_disable;
uniform sampler2D blades : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D blades_cut : filter_linear_mipmap, repeat_disable;
uniform sampler2D dock : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D dock_cut : filter_linear_mipmap, repeat_disable;
uniform vec2 origin;
uniform float reach = 66.;

varying flat float family;
varying vec3 lightness;
varying vec2 tip_lod;
varying vec3 soft;

void vertex(){
	// Every vertex in a crown shares UV2, so drift and rotation keep the
	// crown intact even when its anchor wraps to the other side of a cell.
	vec2 cell = MODEL_MATRIX[3].xz+origin;
	vec2 offset = hash22(round(cell*.25));
	vec2 root = fract(UV2+offset);
	vec2 seed = hash22(root*47.13);
	vec2 p = cell+4.*root;
	float angle = offset.y*TAU;
	mat2 turn = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
	float size = INSTANCE_CUSTOM.w;
	if(COLOR.b>.0){
		float d = distance(root,COLOR.ba*2.-.5);
		size *= smoothstep(.103,.358,d+.036*seed.y);
	}
	float floor_y = dot(INSTANCE_CUSTOM.xy,root) + INSTANCE_CUSTOM.z * max(0.,root.x+root.y-1.);
	float radius = length(MODEL_MATRIX[3].xyz+vec3(root.x*4.,floor_y,root.y*4.)-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	family = round(COLOR.r*3.);
	float end = reach * (family==0. ? 1. : (family==1. ? .34 : .46));
	if(IN_SHADOW_PASS) end = min(end,32.);
	float fade = 1.-smoothstep(end*.41,end,radius);
	// Patch interiors keep their height. Sparse edges have fewer plants,
	// rather than a carpet of uniformly stunted blades.
	size *= fade*smoothstep(seed.x*.67-.12,seed.x*.67+.06,size);
	// Near the eye let curved individual leaves form the silhouettes.
	// The coarser clump remains as a lower mat at their roots.
	if(family<.5) size *= mix(.62,1.,smoothstep(.66,2.83,radius));
	float t = COLOR.g;
	VERTEX.xz = turn*VERTEX.xz;
	NORMAL.xz = turn*NORMAL.xz;
	// Two views of the same tussock should share the sky-facing normals
	// baked into its crown. Flipping a whole strip on back faces would
	// turn half of each crossed pair into a black silhouette.
	soft = MODELVIEW_NORMAL_MATRIX*NORMAL;
	VERTEX *= size*(.72+.51*seed.y);
	float sway = .65*sin(dot(p,vec2(.61,.32))+TIME*1.6)+.35*sin(dot(p,vec2(-1.2,1.8))+TIME*3.2);
	VERTEX.xz += vec2(.15,.071)*sway*t*VERTEX.y;
	VERTEX += vec3(4.*root.x,floor_y-.012,4.*root.y);
	float dry = smoothstep(.58,.98,seed.y*.66+offset.x*.34);
	lightness = mix(vec3(.93,1.13,.88),vec3(1.15,.92,.76),dry)*(.76+.37*seed.x);
	tip_lod = vec2(t,clamp(radius/26.,0.,1.));
}

void fragment(){
	vec3 a;
	float mask;
	if(family<.5 || family>2.5){
		a = texture(clumps,UV).rgb;
		mask = texture(clumps_cut,UV).r;
	} else if(family<1.5){
		a = texture(blades,UV).rgb;
		mask = texture(blades_cut,UV).r;
	} else {
		a = texture(dock,UV).rgb;
		mask = texture(dock_cut,UV).r;
	}
	if(mask < mix(.43,.19,tip_lod.y)+.12*(1.-smoothstep(.018,.105,tip_lod.y))){discard;}
	// The scans have a black surround. Compensate for its contribution
	// to the outermost filtered texels, especially at grazing angles.
	float t = tip_lod.x;
	NORMAL = normalize(soft);
	float mid = smoothstep(.04,.79,t);
	vec3 leaf = min(a/max(.27,mask),vec3(.39));
	// Keep thin backlit blades readable when the scan is subpixel.
	vec3 tint = family < .5 ? vec3(.086,.107,.048) : vec3(.066,.084,.028);
	ALBEDO = mix(leaf*1.22,tint,.31+.18*tip_lod.y)*lightness*mix(.41,1.18,mid);
	BACKLIGHT = ALBEDO*vec3(.78,.84,.46)*t;
	AO = mix(.59,1.,smoothstep(.0,.56,t));
	ROUGHNESS = .72+.18*(1.-t);
	SPECULAR = .21;
}
