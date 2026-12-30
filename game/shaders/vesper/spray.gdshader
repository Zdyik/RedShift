shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 hits[2];
uniform vec4 motion[2];
varying float shine;

void vertex(){
	int k=INSTANCE_ID/20;
	vec4 source=hits[k];
	vec4 movement=motion[k];
	float index=float(INSTANCE_ID%20)+dot(movement.xy,vec2(3.1,7.3));
	vec3 random=fract(sin(vec3(12.71,35.97,74.31)*(index+.83))*4187.31);
	float t=source.w;
	float impulse=clamp(.12+movement.z*movement.w,.0,1.2);
	float angle=index*2.4+.49*random.z;
	vec2 radial=vec2(cos(angle),sin(angle));
	vec2 vel=radial*(.41+random.x*1.34)+movement.xy*.41;
	float rise=(.87+1.15*random.y)*sqrt(impulse);
	float height=t*(rise-4.905*t);
	vec3 p=source.xyz;
	p.xz+=radial*.074+vel*t*impulse;
	p.y+=height+.008;
	vec3 centre=(MODELVIEW_MATRIX*vec4(p,1.)).xyz;
	float radius=(.007+.013*random.z)*sqrt(impulse)*step(.0,height);
	vec2 speed=(VIEW_MATRIX*vec4(vel.x*impulse,rise-9.81*t,vel.y*impulse,0.)).xy;
	vec2 along=speed/max(.002,length(speed));
	centre.xy+=radius*(VERTEX.x*vec2(along.y,-along.x)+VERTEX.y*along*(1.+.53*length(speed)));
	POSITION=PROJECTION_MATRIX*vec4(centre,1.);
	shine=.64+.36*random.x;
}

void fragment(){
	float radial=length(UV*2.-1.);
	float glint=1.-smoothstep(.06,.36,length(UV-vec2(.39,.32)));
	ALBEDO=vec3(.23,.44,.52)+glint*vec3(3.1,3.74,4.03);
	ALPHA=(1.-smoothstep(.45,1.,radial))*shine*.92;
}
