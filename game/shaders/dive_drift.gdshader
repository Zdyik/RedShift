shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Sparse, world-space particles suspended in the sunlit column. The actual
// water surface and opaque geometry have already written their depth.
uniform vec2 dive_offset;
uniform vec4 dive_light;
uniform float dive_profile;
varying float exposure;
varying float softness;
varying vec3 pigment;

void vertex(){
	float seed=float(INSTANCE_ID)+1.;
	vec3 id=fract(seed*vec3(.75487767,.56984029,.41421356));
	id=fract((id.yzx+id)*id.zxy*89.314);
	float rate=.55+.92*id.y;
	vec3 drift=vec3(.032,.014,.047)*rate*TIME;
	drift.y+=sin(id.x*59.+TIME*rate*.62)*.096;
	drift.x+=cos(id.z*82.+TIME*.46)*.122;
	vec3 rel=mod(id*11.+drift-mod(CAMERA_POSITION_WORLD+vec3(dive_offset.x,.0,dive_offset.y),11.)+5.5,11.)-5.5;
	float z=length(rel);
	float wet=MODEL_MATRIX[3].y-CAMERA_POSITION_WORLD.y;
	float day=smoothstep(.19,3.32,dive_light.w);
	float glint=smoothstep(.38,1.,sin(170.*id.z+TIME*rate));
	float size=fract(seed*.61803399);
	float bright=(.14+.56*size*size+.71*glint)*(.27+.73*day);
	exposure=bright*smoothstep(.0,.27,wet)*smoothstep(.07,.32,wet-rel.y)
		*smoothstep(.09,.45,z)*(1.-smoothstep(1.22,5.35,z));
	pigment=mix(vec3(.54,.85,.72),vec3(.42,.82,1.),min(1.,dive_profile));
	softness=1.-smoothstep(.36,1.48,z);
	float diameter=max(.0022+.006*size*size,.0041*z)+.006*softness;
	vec3 centre=mat3(VIEW_MATRIX)*rel;
	POSITION=PROJECTION_MATRIX*vec4(centre+vec3(VERTEX.xy*diameter,.0),1.);
}

void fragment(){
	vec2 p=UV*2.-1.;
	float r2=dot(p,p);
	float dot_light=exp(-r2*mix(5.7,2.86,softness));
	ALBEDO=pigment;
	ALPHA=exposure*dot_light*(.73-.61*softness);
}
