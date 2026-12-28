shader_type spatial;
render_mode unshaded, blend_mul, fog_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/contact_receiver.gdshaderinc"
varying flat vec4 foot;
varying vec2 metres;
varying flat vec2 cast_offset;
void vertex(){
	foot=INSTANCE_CUSTOM;
	// A consumed slot no longer touches colour or depth, even in HDR.
	if(foot.w<=0.) VERTEX=vec3(0.);
	vec2 halfsize=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	metres=VERTEX.xz*halfsize;
	float reach=max(0.,halfsize.x-foot.x-clamp(min(foot.x,foot.y)*1.18,.026,.168));
	float yaw=COLOR.a*TAU-PI;
	cast_offset=vec2(cos(yaw),sin(yaw))*reach;
}
void fragment(){
	vec3 pt=supported_point(metres,VERTEX,NORMAL,SCREEN_UV,INV_PROJECTION_MATRIX,.009);
	float d=edge_distance(pt.xy,foot.xy,foot.z);
	float distance_m=length(VERTEX);
	float spread=clamp(min(foot.x,foot.y)*.89,.019,.126);
	float loss=seat_visibility(d,spread,foot.w,0.);
	// Mild diffuse falloff below the lip, including the space under a
	// shallow plate. The foot itself remains sharp.
	float skirt=1.-smoothstep(0.,spread*1.32,max(0.,d));
	loss+=foot.w*.16*skirt;
	// The lamp projects a softer, wider lobe with increasing height.
	// Do not pile this on top of the darkest part of the contact.
	if(dot(cast_offset,cast_offset)>.000016){
		float projected=0.;
		for(int i=1;i<=4;i++){
			float t=float(i)*.25;
			float edge=edge_distance(pt.xy-cast_offset*t,foot.xy,foot.z);
			float width=spread*(.28+.59*t);
			projected=max(projected,(1.-smoothstep(-width,width,edge))*(1.-.67*t));
		}
		loss+=projected*.31*(1.-loss)*smoothstep(.004,.028,length(cast_offset));
	}
	loss*=pt.z*(1.-smoothstep(7.,14.,distance_m));
	ALBEDO=seat_filter(loss,COLOR.rgb);
	ALPHA=1.;
}
