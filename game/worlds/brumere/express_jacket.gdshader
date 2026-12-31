shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "condensation.gdshaderinc"

uniform sampler2D oxide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pitting : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D film : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D iron : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 drum;
varying flat float chamber;
varying flat vec3 axle;

void vertex() {
	// Cylinder Y is the longitudinal axis. Convert to unscaled train
	// coordinates here, keeping the texture fixed under track motion.
	float span = length(MODEL_MATRIX[1].xyz);
	chamber = 1.-step(3.,span);
	drum = vec3(VERTEX.x,-VERTEX.z,0.)*length(MODEL_MATRIX[0].xyz);
	drum.z = VERTEX.y*span+mix(.041,-4.89,chamber);
	axle=normalize(MODELVIEW_MATRIX[1].xyz);
}

void fragment() {
	// Hide the wrapping seam under the ashpan. Work in metres around
	// the jacket so weathering remains the same size on the smaller drum.
	float arc = atan(drum.x,drum.y+.00001)*mix(1.08,1.085,chamber);
	vec2 sheet = vec2(drum.z,arc);
	vec2 uv = sheet*.76;
	vec3 mill = texture(iron,uv).rgb;
	vec3 flake = texture(oxide,uv*.779).rgb;
	float lime = texture(film,sheet*vec2(1.93,.42)).r;
	float wrinkle = texture(film,sheet*vec2(4.81,.63)).r;
	float seam = abs(mod(drum.z+3.83+.626,1.252)-.626);
	if(chamber>.5) seam = min(abs(drum.z+3.83),abs(drum.z+5.843));
	float apron = 1.-smoothstep(.054,.174+.169*lime,seam);
	float stain = smoothstep(.025,.135,flake.r-flake.b);
	float heat = smoothstep(.06,.32,mill.r-mill.b);
	float oxide_layer = clamp(.25*heat+.45*apron*stain+.24*wrinkle,0.,.81);
	// Moisture at the pipe saddles descends with gravity. A distinct
	// streak starts at each ferrule rather than repeating a whole tile.
	// Evaluate the four saddles together without runtime vector indexing.
	vec4 d = abs(drum.z-vec4(-5.195,-4.173,-3.013,-2.053)+.018*(wrinkle-.24));
	vec4 slope = 1.-smoothstep(vec4(.006),vec4(.022+.122*lime),d);
	float streak = dot(slope,vec4(1.))*(1.-smoothstep(.321,.357,drum.y))*smoothstep(-.64,-.04,drum.y+lime*.36);
	vec4 dz = drum.z-vec4(-5.38,-4.42,-2.062,-.826);
	vec4 dy = drum.y+vec4(.596,.596,.022,.022);
	vec4 gaps = sqrt(dz*dz+dy*dy)/vec4(.186,.186,.11,.11);
	// The falloff extends past the cover rim. Do not clamp distances to
	// one radius, which would darken even the clean sheet between covers.
	float hole = min(min(gaps.x,gaps.y),min(gaps.z,gaps.w));
	float residue = 1.-smoothstep(.88,1.62+lime,hole);
	float salt = clamp(streak*(.28+wrinkle)+lime*.16+apron*.17,0.,.69);
	float dust = smoothstep(.38,1.04,drum.y)*(.19+chamber*.35);
	vec3 coat = COLOR.rgb*clamp(.76+1.14*mill.r+.52*lime,.56,1.43);
	coat = mix(coat,vec3(.176,.071,.025)*(.37+1.21*mill.r),oxide_layer);
	coat = mix(coat,vec3(.136,.142,.112),salt*.54);
	coat *= (1.-.64*residue)*(1.-dust)*(1.-.38*apron);
	// The shoulders shed water down the barrel. Lower streaks start at
	// lap joints and beneath inspection fittings, not at a world-space height.
	float run=texture(film,sheet*vec2(2.43,.196)).r;
	float damp=clamp(.23+.53*run+.31*lime+.39*streak+.18*residue,0.,1.);
	coat*=1.-damp*.28;
	NORMAL = relief_normal(VERTEX,NORMAL,uv*.779,texture(pitting,uv*.779).rg,.31+.9*oxide_layer);
	vec2 grad=fwidth(sheet);
	float px=max(grad.x,grad.y);
	vec4 bead=vec4(0.);
	if(px<.012){bead=pinned_water(sheet,.031,px,.36+.44*damp,.84);}
	NORMAL=normalize(NORMAL+.31*(bead.x*axle+bead.y*cross(axle,NORMAL)));
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float sky=smoothstep(-.07,.28,ray.y)*(1.-smoothstep(.45,.71,ray.y));
	EMISSION=.54*bead_glint(NORMAL,VIEW,mat3(INV_VIEW_MATRIX),bead)+vec3(.032,.038,.041)*sky*damp;
	ALBEDO = coat;
	METALLIC = clamp(.23+.36*chamber-oxide_layer*.57-dust*.37,.06,.59);
	ROUGHNESS = filtered_roughness(clamp(.314+.23*oxide_layer+.23*dust+.22*wrinkle+.12*residue-.194*damp,.17,.87),NORMAL);
}
