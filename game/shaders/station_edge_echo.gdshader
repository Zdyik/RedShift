// Project the actual bank meshes through the local water plane. The
// submerged half is foreshortened, the emerged half is mirrored and
// scattered. Reject everything except the narrow band of water depth.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float line=.06;
uniform bool vegetation=false;
varying flat vec3 vertical;
varying flat float water_y;
varying float height;
varying float side;
varying vec3 tint;

void vertex(){
	float scale_y=length(MODELVIEW_MATRIX[1].xyz);
	vertical=MODELVIEW_MATRIX[1].xyz/scale_y;
	water_y=dot(vertical,MODELVIEW_MATRIX[3].xyz)+line;
	height=VERTEX.y*scale_y-line;
	float depth=abs(height);
	// A submerged object viewed from air appears shallower. The return
	// reflection above it fragments in proportion to distance from the lip.
	VERTEX.y=(line-depth*(height<0.?.68:1.))/scale_y;
	vec3 p=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 uv=VERTEX.xz+vec2(.3*TIME,.0);
	float scatter=sin(uv.y*13.+uv.x*7.-TIME*4.)+.53*sin(uv.x*21.+uv.y*8.+TIME*2.);
	p.x+=scatter*min(.081,depth*.152);
	p.y+=scatter*min(.017,depth*.059);
	POSITION=PROJECTION_MATRIX*vec4(p,1.);
	side=dot(normalize(MODELVIEW_NORMAL_MATRIX*NORMAL),vertical);
	tint=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,textureLod(scene_depth,SCREEN_UV,0.).r,1.);
	vec3 at=hit.xyz/hit.w;
	float delta=abs(dot(vertical,at)-water_y);
	float limit=line<.04?.020:.043;
	float weight=(1.-smoothstep(limit*.54,limit,delta))*(1.-smoothstep(8.,14.,length(at)));
	if(weight<.002) discard;
	float grazing=1.-clamp(abs(dot(normalize(at),vertical)),.0,1.);
	float d=abs(height);
	float corrugation=.54+.29*sin(179.*d+TIME*6.)+.15*sin(227.*d+TIME*3.);
	float shadow=exp(-d*15.);
	float fold=height>.0?mix(.35,.74,grazing)*exp(-2.19*d):.55*exp(-5.1*d);
	vec3 water=vegetation?vec3(.025,.077,.041):vec3(.038,.073,.068);
	ALBEDO=(water+.18*tint)*(.82+.23*side+.21*corrugation)*(1.-.39*shadow);
	ALPHA=weight*(.26*shadow+fold*(.22+.71*corrugation));
}
