shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float r0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 params;

void vertex(){
	float age = INSTANCE_CUSTOM.x;
	float k = INSTANCE_CUSTOM.y;
	float freq = INSTANCE_CUSTOM.z;
	bool vapor = k<.36;
	vec3 p = MODELVIEW_MATRIX[3].xyz;
	vec3 axis = MODELVIEW_MATRIX[2].xyz;
	vec2 drift = axis.xy*p.z-p.xy*axis.z;
	vec2 dir = normalize(drift+vec2(.00001));
	float tilt = length(drift)/max(length(p),.01);
	float width = r0*(vapor ? (.62+1.93*age) : (.037+.047*k));
	float height = vapor ? width*1.42 : width+r0*tilt*(.46+.67*freq);
	p.xy += dir*VERTEX.y*height+vec2(-dir.y,dir.x)*VERTEX.x*width;
	POSITION = PROJECTION_MATRIX*vec4(p,1.);
	params=vec3(k,age,-p.z);
}
void fragment(){
	vec2 uv = UV*2.-1.;
	float depth = texture(depth_tex,SCREEN_UV).r;
	vec4 hit = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float softness = clamp((-hit.z/max(hit.w,.0000001)-params.z)/r0,0.,1.);
	float shape;
	if(params.x<.36){
		float crease=sin(uv.x*10.+params.y*9.+params.x*114.)*cos(uv.y*8.+params.y*5.);
		shape=exp(-dot(uv,uv)*4.1)*(.77+.23*crease);
	}else{
		shape=exp(-uv.x*uv.x*5.)*(1.-abs(uv.y));
	}
	ALBEDO=COLOR.rgb*(params.x<.36?1.:2.8);
	ALPHA=COLOR.a*softness*shape;
}
