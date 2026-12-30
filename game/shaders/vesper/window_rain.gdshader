shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
varying vec2 metres;
varying flat vec3 eye;
varying flat float lights;
void vertex(){
	metres = VERTEX.xy*vec2(37.66,3.8);
	vec3 sight = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	eye = vec3(dot(sight,normalize(MODEL_MATRIX[0].xyz)),sight.y,dot(sight,normalize(MODEL_MATRIX[2].xyz)));
	lights = COLOR.a;
}
// Intersect the reflected sightline with the two real diffuser strips.
// Account for the 38 mm offset between the pane centre and the inside face.
float ceiling(vec2 p) {
	vec3 ray = vec3(p,-.038)-eye;
	vec2 hit = vec2(p.x,-.038)+ray.xz*((1.83-p.y)/max(.001,ray.y));
	float dx = hit.x;
	float dz = hit.y;
	float offset = min(abs(dz+2.9),abs(dz+5.86));
	return smoothstep(.013,.15,ray.y)*(1.-smoothstep(15.38,15.54,abs(dx)))*
			(.78*(1.-smoothstep(.021,.103,offset))+.22*exp(-4.2*offset));
}
void fragment(){
	float d = length(VERTEX);
	float close = 1.-smoothstep(3.7,14.,d);
	vec2 p = metres*vec2(11.4,9.9);
	vec2 tile = floor(p);
	vec2 jitter = hash22(tile);
	vec2 dot_uv = fract(p)-.5+(jitter-.5)*.72;
	float aa = clamp(length(fwidth(p))*.33,.005,.11);
	float dist = length(dot_uv);
	float bead = (1.-smoothstep(.041-aa,.067+aa,dist))*smoothstep(.27,.78,jitter.y);
	vec2 run = metres*vec2(7.75,.89);
	float h = hash12(vec2(floor(run.x),.345));
	run.y += TIME*(.036+.167*h);
	float x = fract(run.x)-.5+sin(metres.y*18.+h*43.)*.044+(.5-h)*.52;
	float y = fract(run.y+h*13.);
	float stream = (1.-smoothstep(.002,.018+aa*.55,abs(x)))*smoothstep(.26,.82,h)*exp(-6.*y);
	float drop = max(bead,stream)*close;
	float fresnel = pow(1.-abs(dot(VIEW,NORMAL)),3.);
	float joint = min(1.63-abs(metres.y),abs(fract(metres.x/3.76+.5)-.5)*3.76-.071);
	float mist = (1.-smoothstep(0.,.24,joint))*(.63+.37*sin(83.*metres.x+sin(31.*metres.x)));
	vec2 slope = dot_uv*bead*3.1+vec2(x*stream*6.,0.);
	float strip = ceiling(metres+slope*.079)*lights;
	float glint = smoothstep(-.026,.04,dot_uv.y-dot_uv.x)*bead;
	ALBEDO = vec3(.063,.126,.155);
	EMISSION = vec3(.46,.66,.81)*(.54*glint+.18*stream+.21*fresnel+.1*mist)+vec3(.94,.79,.62)*strip;
	ROUGHNESS = .18+.21*mist;
	SPECULAR = .14;
	ALPHA = clamp(.088+.33*fresnel+.46*drop+.25*mist+.27*strip,.04,.71);
}
