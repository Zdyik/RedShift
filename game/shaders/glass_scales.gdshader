shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha, shadows_disabled;
#include "res://shaders/relay_glass_optics.gdshaderinc"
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
void fragment(){
	vec2 q=footprint+strike;
	float r=length(footprint);
	if(abs(q.x)>.982 || abs(q.y)>1.307 || (q.x<-.821 && abs(q.y+.55)<.074) || r>length(q-neighbour))discard;
	float fade=smoothstep(.027,.054,r)*(1.-smoothstep(.31,.476,r));
	fade*=smoothstep(.0,.29,release-r*.28);
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<0.)n=-n;
	float wall=step(.75,UV.x);
	float bevel=step(.25,UV.x)-wall;
	float side=wall+bevel;
	float grit=UV2.x;
	float depth=clamp(height*106.,0.,1.);
	// Changes in the slope of an exposed break are small, local and
	// fixed to the glass. Filter them out once a ripple is subpixel.
	float band=height*1450.+dot(footprint,vec2(91.,-54.))+grit*24.;
	float detail=1.-smoothstep(.52,3.,fwidth(band));
	float stria=sin(band+.64*sin(.55*band));
	n=normalize(n+plane_normal*(.038*stria*detail*side));
	if(dot(n,VIEW)<0.)n=-n;
	NORMAL=n;
	float facing=clamp(dot(n,VIEW),.0,1.);
	float fresnel=sheet_fresnel(facing);
	float tilt=smoothstep(.0004,.036,1.-dot(plane_normal,n));
	float contact=(1.-smoothstep(.00039,.002,UV.y))*(1.-side);
	// A lifted wedge displaces the image relative to the still-seated
	// glass. Subtract the shift of the parent ply to keep the seam crisp.
	float path=mix(.052+.029*depth,.009+.019*grit,side);
	vec2 shift=glass_offset(VIEW,n,path)-glass_offset(VIEW,plane_normal,path);
	shift*=vec2(PROJECTION_MATRIX[0][0],-PROJECTION_MATRIX[1][1])*.5/max(.14,-VERTEX.z);
	float abrasion=wall*(.067+.18*grit)+bevel*.12;
	vec2 sample_uv=clamp(SCREEN_UV+shift,vec2(.001),vec2(.999));
	vec3 behind=textureLod(street_scene,sample_uv,.04+abrasion).rgb;
	vec3 bounced=reflect(-VIEW,n);
	vec3 inside=refract(-VIEW,n,AIR_TO_GLASS);
	float trapped=internal_return(inside,plane_normal)*side;
	// On the cut, light can make a second pass through the ply. Do not
	// add a constant coloured rim to faces which reflect a dark wall.
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,bounced);
	float field=clamp(log2(1.+length(fwidth(reflected))*94.),.0,3.1);
	vec3 env=glass_light(reflected,.07+abrasion+field*side);
	vec3 attenuation=cut_extinction(.008+.012*depth+side*(.011+trapped*.042));
	vec3 through=behind*attenuation*(.815-.075*contact);
	float fold=clamp(fresnel+.052*tilt+.38*trapped,.05,.985);
	vec3 light=mix(through,env*mix(vec3(1.),attenuation,trapped),fold);
	float lip=wall*smoothstep(.82,.998,UV.y);
	float glint=detail*smoothstep(.48,1.,stria);
	light+=env*(bevel*(.35+.68*glint)+lip*.45);
	light*=1.-.31*contact-.46*wall*(1.-UV.y);
	ALBEDO=vec3(.001,.003,.003)*(1.+abrasion);
	SPECULAR=.19;
	ROUGHNESS=.047+.36*abrasion;
	METALLIC=0.;
	EMISSION=light;
	float coverage=mix(.18+.71*tilt+.18*fresnel,.49+.095*trapped+.14*bevel+.075*glint,side);
	ALPHA=clamp(coverage*fade,.0,.977);
}
