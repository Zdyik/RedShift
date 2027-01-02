shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/local_air.gdshaderinc"
#include "res://shaders/common.gdshaderinc"

uniform sampler2D clumps : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D clumps_cut : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D blades : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D dock : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D dock_cut : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec2 patch_corner;
uniform float reach = 66.;

varying flat float family;
varying vec3 lightness;
varying vec2 tip_lod;
varying vec3 soft;

void vertex(){
	// Every vertex in a crown shares UV2, so drift and rotation keep the
	// crown intact even when its anchor wraps to the other side of a cell.
	// The 96 m tile has a fixed atlas corner. Unwrap both current and
	// previous MultiMesh transforms against it. A uniform holding only the
	// latest render origin would reseed the previous frame at each rebase.
	vec2 cell = MODEL_MATRIX[3].xz;
	cell += 512.*round((patch_corner-cell)/512.);
	vec2 offset = hash22(round(cell*.25));
	vec2 root = fract(UV2+offset);
	vec2 seed = hash22(root*47.13);
	vec2 p = cell+4.*root;
	float angle = offset.y*TAU;
	mat2 turn = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
	float habitat = floor(INSTANCE_CUSTOM.w/3.);
	float size = INSTANCE_CUSTOM.w-3.*habitat;
	bool woods = habitat==1.;
	bool ridge = habitat==2.;
	bool shore = habitat==3.;
	if(COLOR.b>.0){
		float d = distance(root,COLOR.ba*2.-.5);
		size *= smoothstep(.103,.358,d+.036*seed.y);
	}
	float floor_y = dot(INSTANCE_CUSTOM.xy,root) + INSTANCE_CUSTOM.z * max(0.,root.x+root.y-1.);
	// The anchor of a 4 m cell can be dry while most of it is submerged.
	// Keep pasture grass above the wash. Rushes have their own root mesh.
	float waterline = mix(.105,.38,smoothstep(22900.,23900.,p.y));
	size *= smoothstep(waterline-.06,waterline+.19,MODEL_MATRIX[3].y+floor_y+.12*(seed.y-.5));
	float radius = length(MODEL_MATRIX[3].xyz+vec3(root.x*4.,floor_y,root.y*4.)-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	family = round(COLOR.r*8.);
	float end = reach * (family==0. ? 1. : (family>3.5 ? .23 : .30));
	float fade = 1.-smoothstep(end*.41,end,radius);
	// Match the visible silhouettes through the entire individual blade
	// range. Retire only the longer-lived coarse clumps beyond it.
	if(IN_SHADOW_PASS && family==0.) fade *= 1.-smoothstep(26.,32.,radius);
	// Patch interiors keep their height. Sparse edges have fewer plants,
	// rather than a carpet of uniformly stunted blades.
	size *= fade*smoothstep(seed.x*.67-.12,seed.x*.67+.06,size);
	// Near the eye let curved individual leaves form the silhouettes.
	// The coarser clump remains as a lower mat at their roots.
	if(family<.5) size *= mix(.63,1.,smoothstep(.94,4.85,radius));
	// Keep roots and collision grades unchanged. Reduce the height of
	// wind-pruned pasture, widen the wetland sedges, and favour sorrel
	// over seed heads in canopy shade.
	if(family==5.) size*=woods?1.32:(ridge||shore?.0:step(.73,seed.y));
	if(family==4. || family==3.) size*=woods?step(.57,seed.x):1.;
	if(family==2.) size*=ridge?.48:(shore||woods?1.15:.82);
	if(ridge) VERTEX.y*=.72;
	if(shore && family==1.) VERTEX.y*=1.41;
	float t = COLOR.g;
	VERTEX.xz = turn*VERTEX.xz;
	NORMAL.xz = turn*NORMAL.xz;
	// Two views of the same tussock should share the sky-facing normals
	// baked into its crown. Flipping a whole strip on back faces would
	// turn half of each crossed pair into a black silhouette.
	VERTEX *= size*(.72+.51*seed.y);
	vec3 plant=MODEL_MATRIX[3].xyz+vec3(4.*root.x,floor_y,4.*root.y);
	vec3 flow=air_wind(plant.xz,TIME-.14*t-.09*seed.x,1.);
	float flutter=sin(seed.y*TAU+TIME*5.47-t*2.8);
	vec2 bend=flow.xy*(.189+.084*flutter*t)*(woods?.53:(ridge?1.52:1.));
	if(radius<10.)bend+=air_wake3(plant,TIME).xz*.94;
	bend*=t;
	VERTEX.y*=inversesqrt(1.+dot(bend,bend));
	VERTEX.xz += bend*max(0.,VERTEX.y);
	NORMAL=normalize(NORMAL+vec3(bend.x,-dot(NORMAL.xz,bend),bend.y)*.42);
	soft = MODELVIEW_NORMAL_MATRIX*NORMAL;
	VERTEX += vec3(4.*root.x,floor_y-.012,4.*root.y);
	float dry = smoothstep(.58,.98,seed.y*.66+offset.x*.34);
	lightness = mix(vec3(.93,1.13,.88),vec3(1.15,.92,.76),dry)*(.76+.37*seed.x);
	if(shore)lightness*=vec3(.81,1.11,.93);
	if(woods)lightness*=vec3(.78,.96,.84);
	if(ridge)lightness*=vec3(1.19,.94,.86);
	tip_lod = vec2(t,clamp(radius/26.,0.,1.));
}

void fragment(){
	vec3 a;
	float mask;
	float t=tip_lod.x;
	float closeup=1.-smoothstep(.051,.26,tip_lod.y);
	float sheen=.0;
	if(family==1.) {
		// Two measured channels through unpadded parts of the grass
		// photograph. Crease and edge fibres follow the bent spline.
		float crossway=UV.x;
		vec2 chart=UV.y<.5 ? vec2(.042+.012*sin(PI*t)+.006*crossway,.93-.67*t)
			: vec2(.931+.006*crossway,.89-.57*t);
		a=texture(blades,chart).rgb*vec3(.72,.87,.68);
		float rib=1.-smoothstep(.025,.153,abs(crossway));
		float fibres=cos(33.*crossway+sin(t*4.))*cos(13.*crossway);
		a*=1.+(.31*rib+.11*fibres+.17*abs(crossway))*closeup;
		sheen=.16+.086*rib;
		mask=1.;
	} else if(family==4.) {
		a=mix(vec3(.117,.148,.046),vec3(.39,.27,.087),smoothstep(.42,.89,t));
		a*=.74+.23*UV.y+.17*abs(UV.x);
		mask=1.;
	} else if(family==5.) {
		float veins=1.-smoothstep(.0,.09,abs(UV.x));
		a=mix(vec3(.072,.094,.031),vec3(.072,.201,.047),smoothstep(.48,.84,t));
		a*=.78+.19*UV.y+.33*veins+.087*sin(UV.x*68.-UV.y*21.);
		sheen=.13;
		mask=1.;
	} else if(family<.5 || family>2.5){
		a = texture(clumps,UV).rgb;
		mask = texture(clumps_cut,UV).r;
	} else {
		a = texture(dock,UV).rgb;
		mask = texture(dock_cut,UV).r;
	}
	if(mask < mix(.43,.19,tip_lod.y)+.12*(1.-smoothstep(.018,.105,tip_lod.y))){discard;}
	// The scans have a black surround. Compensate for its contribution
	// to the outermost filtered texels, especially at grazing angles.
	NORMAL = normalize(soft);
	float mid = smoothstep(.04,.79,t);
	vec3 leaf = min(a/max(.27,mask),vec3(.39));
	// Keep thin backlit blades readable when the scan is subpixel.
	vec3 tint = family < .5 ? vec3(.086,.107,.048) : vec3(.066,.084,.028);
	ALBEDO = mix(leaf*1.22,tint,(family>3.5?.086:.26)+.18*tip_lod.y)*lightness*mix(.36,1.23,mid);
	float film=planet_weather.y*(.37+.63*mid);
	ALBEDO *= 1.-.113*film;
	BACKLIGHT = ALBEDO*vec3(.78,.84,.46)*t*(1.+.47*sheen);
	AO = mix(.59,1.,smoothstep(.0,.56,t));
	ROUGHNESS = .72+.18*(1.-t)-sheen-.171*film*(1.-tip_lod.y);
	SPECULAR = .21;
}
