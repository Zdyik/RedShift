shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/kestrel_sheet.gdshaderinc"

instance uniform float fold = 0.0;
instance uniform float drive = 0.0;

float strip(float d, float w) {
	float a = max(fwidth(d),.0001);
	return 1.-smoothstep(w-a*.5,w+a*.5,abs(d));
}

void fragment(){
	float s = UV.x;
	float u = min(UV.y,1.-UV.y);
	float side = 0.5-0.5*cos(6.283185*UV.y);
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float phase = s*10.0 + 0.16*side;
	float seam = strip(abs(fract(phase+.5)-.5),.013);
	float dark = max(smoothstep(.68,.70,side), strip(s-.75,.043));
	dark = max(dark,step(.953,s));
	float trim = max(1.-smoothstep(.02,.045,side),strip(side-.68,.016));
	trim = max(trim,strip(abs(s-.75)-.046,.005));
	trim = max(trim,strip(s-.95,.007));
	// Preserve the shell finish as the individual ribs unfold. A rib's
	// tone follows its UV strip through the full hinge motion.
	float rib = fract(floor(phase+.5)*.618034)-.5;
	vec3 pearl = mix(vec3(.708,.709,.683),vec3(.618,.69,.779),rim)*(1.+.064*rib);
	ALBEDO = mix(mix(pearl,vec3(.023,.042,.077),dark),vec3(.52,.48,.43),trim);
	ALBEDO *= 1.-.77*seam;
	METALLIC = mix(.018+.14*dark,.945,trim);
	ROUGHNESS = mix(.379+.114*dark+.066*rib,.327,trim)+.18*seam;
	// The UVs belong to the bones of the flexible spar, so no panel
	// or fastener slides as the foil rises into its collar.
	vec2 skin=vec2(s*3.57+.14*side,side*(.947-.42*s)+.024);
	vec4 course=sheet_cut(skin,false);
	float relief=sheet_finish(course,false,.97-.52*max(trim,dark),ALBEDO,ROUGHNESS);
	NORMAL=bump_dd(VERTEX,NORMAL,relief-.012*seam,1.);
	AO=1.-.34*max(seam,course.a);
	ROUGHNESS=filtered_roughness(ROUGHNESS,NORMAL);
	CLEARCOAT = .263*(1.-max(max(trim,dark),seam));
	CLEARCOAT_ROUGHNESS = .264;
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float glint = exp(-abs(reflection.y-.09)*22.);
	float sky = smoothstep(-.15,.75,reflection.y);
	vec3 sheen = vec3(.1,.15,.23)*sky + vec3(.47,.68,.94)*glint;
	float moving = sin(3.141593*fold);
	float delta = (s-(fold*1.35-.18))*8.;
	float flux = exp(-delta*delta);
	float active = moving*.88 + drive;
	float rail = max(strip(u-.39,.026),strip(u-.076,.012));
	float contacts = max(strip(s-.98,.014),strip(s-.028,.012));
	float pulse = (rail*(.27+2.8*active+4.1*flux)+contacts*active*1.7+seam*flux*1.9+active*strip(u-.492,.022)*1.8);
	EMISSION = (.059+.17*rim+.29*trim)*sheen + .018*ALBEDO + vec3(.14,.73,1.)*pulse;
}
