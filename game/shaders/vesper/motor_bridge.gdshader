// West and east halves use the same local chart. The centre joint and
// double lining therefore meet at the crest, independent of city rebases.
shader_type spatial;
#include "res://shaders/planet_weather.gdshaderinc"
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/horizon_surface.gdshaderinc"
uniform sampler2D tar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D binder : filter_linear_mipmap, repeat_enable;
uniform sampler2D worn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Divider, edge stripe, concrete toe and recessed rail light in deck metres.
uniform vec4 section;
varying vec3 metres;

void vertex(){
	metres=VERTEX;
	TANGENT=normalize(vec3(NORMAL.y,-NORMAL.x,0.));
	BINORMAL=vec3(0.,0.,-1.);
}

float stripe(float distance_m,float half_width,float aa){
	return 1.-smoothstep(half_width-aa,half_width+aa,abs(distance_m));
}

void fragment(){
	float x=metres.x;
	float z=abs(metres.z);
	vec2 uv=metres.xz*vec2(.241,-.241);
	float px=max(.0001,length(fwidth(metres.xz))*.54);
	float near=1.-smoothstep(.02,.43,px);
	vec3 tar_col=texture(tar,uv).rgb;
	vec3 grain=texture(worn,metres.zx*.0613).rgb;
	float patina=texture(binder,uv).r;
	// Match the four lanes and stripe phase of the adjoining avenue.
	float lane=.5*(section.x+(z<section.x ? .144 : section.y));
	float wheel=abs(z-lane+.039*sin(x*.339)+.038*sin(x*.141))-.786;
	float tracks=1.-smoothstep(.19,.42,abs(wheel));
	float crown=1.-smoothstep(.20,.94,z);
	float to_wall=section.z-z;
	float shoulder=smoothstep(.060,.142,z-section.y);
	float contact=1.-smoothstep(-.009,.295,to_wall);
	float joint=stripe(mod(x+12.,24.)-12.,.082,px);
	float rivet=stripe(mod(z+.117,.234)-.117,.024,px)*stripe(abs(mod(x+12.,24.)-12.)-.057,.018,px);
	float scoring=clamp((patina-.42)*.031,-.011,.011);
	float yellow=stripe(z-.144,.047+scoring,px);
	float edge=stripe(z-section.y,.076+scoring,px);
	float cadence=mod(min(x,192.-x)-1.7,6.)-3.;
	float dash=stripe(z-section.x,.064+scoring,px)*stripe(cadence,1.3,px);
	float hatch=stripe(mod(z-x*.49+1.5,3.)-1.5,.105,px)*smoothstep(84.,96.,x)*stripe(z-.50,.24,px);
	// Advance chevrons before the expansion joint. Direction follows
	// the right-hand lane after rotating the opposite approach by pi.
	float arrow=mod(x*sign(metres.z)+3.,48.)-24.;
	float barb=stripe(arrow+1.42*abs(z-lane)-1.73,.17,px*1.7)*stripe(z-lane,.73,px);
	float shaft=stripe(arrow,1.63,px)*stripe(z-lane,.115,px);
	float white=max(max(edge,dash),max(barb,shaft));
	float mask=clamp((white+yellow+.7*hatch)*near,0.,1.);
	float adhesion=smoothstep(.13,.62,patina+grain.r*.89-.15*tracks);
	vec3 asphalt=tar_col*(.83+grain*.82)*(1.-.28*tracks+.07*crown);
	vec3 paint=mix(vec3(.75,.819,.835),vec3(1.,.48,.024),min(1.,yellow+hatch));
	float ink=mask*(.28+.69*adhesion);
	// Inset reflectors sit between broken stripes, never below a tyre.
	float stud=stripe(z-section.x,.069,px)*stripe(abs(cadence)-2.28,.08,px)*near;
	float frame=stripe(z-section.x,.107,px)*stripe(abs(cadence)-2.28,.117,px)*near;
	float iron=max(frame,joint*near);
	float crack=stripe(z-section.x+.065+.16*(grain.r-.5)+scoring,.016,px)*near;
	asphalt*=1.-.47*crack-.23*tracks*stripe(mod(wheel,.083)-.041,.015,px)*near;
	// Lightly trafficked edge, collected silt along the toe and a sealed
	// gutter seam. Inlets sit between expansion joints, not on the stripe.
	float gutter=stripe(to_wall-.151,.154,px);
	float spout=mod(x,12.)-6.;
	float lid=stripe(to_wall-.158,.118,px)*stripe(spout,.421,px)*near;
	float grille=stripe(to_wall-.158,.088,px)*stripe(spout,.358,px)
		*stripe(mod(spout+.033,.066)-.033,.018,px)*lid;
	float seam=stripe(to_wall-.304+scoring,.013,px)*near;
	asphalt*=1.+shoulder*(.12+.43*(patina-.46)+.4*grain.g)-.58*seam;
	asphalt=mix(asphalt,asphalt*.67+vec3(.019,.017,.013)*patina,gutter*near);
	iron=max(iron,lid);
	vec3 base=mix(asphalt,paint,ink);
	ALBEDO=mix(base,vec3(.049,.064,.076)+.18*rivet,iron)*(1.-.57*contact)*(1.-.87*grille);
	NORMAL_MAP=texture(grit,uv).rgb;
	NORMAL_MAP_DEPTH=(.48-.27*tracks)*(1.-.82*iron);
	METALLIC=.66*iron;
	ROUGHNESS=clamp(.175+.19*patina-.096*tracks+.054*ink-.068*iron+.086*shoulder-.155*gutter,.126,.52);
	float drying=(1.-planet_weather.y)*(1.-.75*iron);
	ROUGHNESS+=.23*drying;
	ALBEDO*=1.+.21*drying;
	SPECULAR=.46;
	AO=(1.-.68*contact)*(1.-.77*grille);
	// Weak reflections of recessed lights on the wet shoulder. Reflections
	// slide with the eye and stay attached to the actual four-metre rail bays.
	vec3 eye=normalize(VIEW*(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)));
	float reach=(section.w-z)*sign(metres.z);
	float path=-reach*sign(eye.z)/max(abs(eye.z),.009);
	float ahead=x-eye.x*path;
	float reveal=smoothstep(.0,.14,path);
	float glint=exp2(-6.3*abs(path*eye.y-.36))*reveal;
	float lens=stripe(mod(ahead,4.)-2.,.366,.239);
	vec3 lamp=mod(ahead,16.)<4.?vec3(.77,.48,.22):vec3(.22,.62,.66);
	EMISSION=lamp*glint*lens*(.19+.45*grain.r)*(1.-.7*ink)*(.12+.88*planet_weather.y);
	// The two staggered rows share the lantern stations in bridge_roses.
	float first=metres.z>.0?46.:54.;
	float dx=x-first-clamp(round((x-first)/24.),.0,2.)*24.;
	float pool=exp2(-.074*dx*dx-.148*(z-6.43)*(z-6.43));
	EMISSION+=vec3(.083,.054,.031)*pool*(.36+patina+.23*ink);
	EMISSION+=vec3(.58,.88,.91)*stud*(.27+.88*abs(eye.x));
	horizon_surface(VERTEX,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,iron>.25?3.:1.,NORMAL,ROUGHNESS);
}
