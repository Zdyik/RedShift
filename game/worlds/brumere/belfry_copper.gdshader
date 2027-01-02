shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "skyline_filter.gdshaderinc"

uniform sampler2D scale_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pits : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D residue : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 sheet;
varying vec2 course;
varying flat float issue;
varying flat vec3 across;
varying flat vec3 uphill;

void vertex(){
	// Straight joints converge at the hip. Rolled lead and the support
	// beneath it use the same number of folds on each individual face.
	vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	bool end=abs(NORMAL.x)>abs(NORMAL.z);
	float span=end ? size.z : size.x;
	vec3 axis=end ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[0].xyz;
	across=normalize(axis)*sign(end ? -NORMAL.x : NORMAL.z);
	uphill=normalize(MODELVIEW_MATRIX[1].xyz);
	sheet=vec2((end ? VERTEX.z : VERTEX.x)*span,VERTEX.y*size.y);
	course=vec2(UV.x*max(4.,round(span/.825)),sheet.y/.753);
	issue=INSTANCE_CUSTOM.z;
}

void fragment(){
	vec2 footprint=fwidth(course);
	float resolved=1.-smoothstep(.18,.97,max(footprint.x,footprint.y));
	float seam=fract(course.x+.5)-.5;
	float pan=brume_strip(seam,.025,footprint.x);
	float folded=brume_strip(seam-.034,.014,footprint.x);
	float hem=brume_strip(fract(course.y+.5)-.5,.021,footprint.y);
	vec2 uv=sheet*vec2(.286,.133)+vec2(issue,5.7*issue);
	float rain=texture(residue,uv*vec2(1.7,.38)).r;
	vec3 scan=texture(scale_map,uv).rgb;
	float salts=smoothstep(.113,.38,scan.g+.27*rain);
	float drip=1.-smoothstep(.025,.17+.11*rain,abs(seam));
	float wash=clamp(.67*salts+.33*drip*resolved,.0,1.);
	float variation=mix(1.,.76+.43*hash12(floor(course)+issue),resolved);
	vec3 c=COLOR.rgb*variation*(.84+1.7*scan.g+.49*rain);
	c=mix(c,vec3(.04,.067,.061),wash*.64);
	c*=1.-.47*hem-.41*pan;
	c+=vec3(.029,.035,.031)*folded;
	NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(pits,uv).rg,.178+.34*wash);
	NORMAL=normalize(NORMAL+resolved*((folded-.41*pan)*.39*across+hem*.21*uphill));
	ALBEDO=c;
	ROUGHNESS=filtered_roughness(clamp(.361+.33*wash-.22*rain-.104*folded,.211,.76),NORMAL);
	METALLIC=clamp(.63-.47*wash+.16*folded,.18,.83);
	// Damp seams catch a narrow band of overcast sky. Break it where
	// salt blooms and grime interrupt the film rather than outlining panels.
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float skylight=smoothstep(-.12,.19,ray.y)*(1.-smoothstep(.51,.97,ray.y));
	float wet=clamp(.27+.77*rain-.35*salts,.0,1.);
	float grazing=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),4.);
	float drip_lip=brume_strip(fract(course.y+.456)-.5,.026,footprint.y);
	float wet_hem=drip_lip*resolved*(.36+.64*rain);
	EMISSION=vec3(.034,.044,.046)*skylight*wet*(.41+1.39*folded+.84*grazing+.97*wet_hem);
}
