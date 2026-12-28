shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha, shadows_disabled;
#include "res://shaders/relay_reflect.gdshaderinc"
uniform sampler2D street_scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 strike;
uniform vec2 neighbour=vec2(10.);
uniform float entry_side=1.;
uniform float release=1.;
varying vec2 footprint;
varying vec3 plane_normal;
varying float side_weight;
varying float height;

void vertex(){
	footprint=VERTEX.xy;
	float side=sign(dot(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz,MODEL_MATRIX[2].xyz));
	side_weight=mix(1.,.86,step(0.,entry_side*side));
	float flex=side_weight*smoothstep(.0,1.,release);
	height=(VERTEX.z-.0305)*flex;
	VERTEX.z=(.0305+height)*side;
	NORMAL.z*=side;
	plane_normal=normalize(mat3(MODELVIEW_MATRIX)*vec3(0.,0.,side));
}
vec2 project_bend(vec3 v,vec3 n,float length_mm){
	vec3 inside=refract(-v,n,.657);
	vec3 travel=(inside+v)*length_mm*.001/max(.38,-dot(n,inside));
	return travel.xy+travel.z*v.xy/max(.25,v.z);
}
void fragment(){
	vec2 q=footprint+strike;
	float r=length(footprint);
	if(abs(q.x)>.982 || abs(q.y)>1.307 || (q.x<-.821 && abs(q.y+.55)<.074) || r>length(q-neighbour))discard;
	float fade=smoothstep(.027,.054,r)*(1.-smoothstep(.31,.476,r));
	fade*=smoothstep(.0,.29,release-r*.28);
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<0.)n=-n;
	NORMAL=n;
	float wall=step(.75,UV.x);
	float bevel=step(.25,UV.x)-wall;
	float grit=UV2.x;
	float facing=clamp(dot(n,VIEW),0.,1.);
	float fresnel=.047+.953*pow(1.-facing,5.);
	float facet=1.-clamp(dot(plane_normal,n),.0,1.);
	float tilt=smoothstep(.0004,.036,facet);
	float contact=(1.-smoothstep(.0004,.0028,UV.y))*(1.-wall-bevel);
	float depth=clamp(height*105.,0.,1.);
	// A lifted point acts like a prism. Subtract the parent pane's
	// deflection so seated pieces have no discontinuity in the view.
	float path=mix(49.+47.*depth,19.+18.*grit,wall+bevel);
	vec2 shift=project_bend(VIEW,n,path)-project_bend(VIEW,plane_normal,path);
	shift*=vec2(PROJECTION_MATRIX[0][0],-PROJECTION_MATRIX[1][1])*.5/max(.14,-VERTEX.z);
	float abrasion=wall*(.12+.32*grit)+bevel*.22;
	vec2 sample_uv=clamp(SCREEN_UV+shift,vec2(.001),vec2(.999));
	vec3 behind=textureLod(street_scene,sample_uv,.12+abrasion*1.38).rgb;
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,n));
	vec3 env=skylight(reflected,.18+abrasion);
	// Striae on the exposed cross section run along the cut. Attenuate
	// the tiny highlights at distance to prevent subpixel shimmer.
	float band=height*2020.+dot(footprint,vec2(59.,-73.))+grit*22.;
	float wave=.5+.5*sin(band+1.3*sin(.47*band));
	float detail=1.-smoothstep(.6,3.,fwidth(band));
	float glint=smoothstep(.74,.99,wave)*detail;
	float rim=smoothstep(.79,.99,UV.y)*wall;
	float incision=wall*(.16+.65*UV.y);
	vec3 ice=vec3(.59,.89,.94);
	float fold=clamp(.08+fresnel+.115*tilt+.24*bevel,.06,.95);
	vec3 through=behind*mix(vec3(.49,.56,.59),vec3(.28,.55,.56),wall);
	vec3 glass=mix(through,env*(.56+.55*tilt),fold);
	vec3 scatter=ice*((.006+.042*glint)*incision+.13*rim+.096*bevel);
	float occlusion=1.-.53*contact-.72*wall*(1.-UV.y);
	ALBEDO=ice*(.004+.011*abrasion);
	SPECULAR=.135;
	ROUGHNESS=.06+.15*abrasion;
	METALLIC=.018;
	EMISSION=(glass+scatter)*occlusion;
	float coverage=.34+.44*tilt+.31*fresnel;
	coverage=mix(coverage,.29+.19*fresnel+.1*glint+.14*rim,wall);
	coverage=mix(coverage,.59+.33*fresnel,bevel);
	ALPHA=clamp(coverage*fade,.0,.968);
}
