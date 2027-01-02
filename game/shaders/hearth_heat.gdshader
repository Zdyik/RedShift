shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
#include "res://shaders/hearth_ray.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 convection=vec4(1.);
uniform float heat_refraction : hint_range(0.,1.5,.01)=1.;

// At approximately constant pressure the fractional density deficit is
// 1 - T_ambient/T. Use relative excess heat, not a calibrated thermometer.
float deficit(vec3 p){
	float rise=max(0.,.54+2.2*eddy(p));
	return rise/(1.+rise);
}
// Centred transverse differences in the camera basis. Equal-temperature
// stretches have no effect. Derivatives never straddle a scene depth edge.
vec2 gradient(vec3 p,vec3 dx,vec3 dy){
	return vec2(deficit(p+dx)-deficit(p-dx),deficit(p+dy)-deficit(p-dy));
}
float history(float u){
	vec3 k=smoothstep(vec3(0.,1.,2.),vec3(1.,2.,3.),vec3(u*3.));
	return convection.x+dot(convection.yzw-convection.xyz,k);
}

void fragment(){
	if(heat_refraction<=.001)discard;
	vec3 ray=normalize(local-viewer);
	float scale=length(mat3(MODEL_MATRIX)*ray);
	float scene=opaque_distance(SCREEN_UV,INV_PROJECTION_MATRIX)/scale;
	vec2 cut=limits(ray,scene);
	if(cut.y<=cut.x)discard;
	bool oven=enclosed&&!grill;
	float dist=(cut.x+cut.y)*.5;
	float fade=1.-smoothstep(grill?5.:13.,grill?10.:27.,dist);
	if(fade<.001)discard;
	// Step in metres. The sheet of exhaust across the oven mouth is thin
	// along Z. Outdoor wind carries a full column in world space.
	vec3 axis=oven?vec3(1.39,1.04,.74):(grill?vec3(1.45,.94,.93):vec3(1.12,.78,1.12));
	float t=burn.x+phase;
	mat3 view_to_local=transpose(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX));
	vec3 eye_x=normalize(view_to_local[0]);
	vec3 eye_y=-normalize(view_to_local[1]);
	float pixel=2.*dist/(VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]);
	float eps=clamp(pixel*2.3,.029,.061);
	vec3 dx=eye_x*axis*eps,dy=eye_y*axis*eps;
	const int N=10;
	float ds=(cut.y-cut.x)/float(N);
	vec3 p=viewer+ray*(cut.x+.5*ds)+vec3(0.,bounds.y*.5,0.);
	vec2 warp=vec2(0.);
	float mass=0.,soot=0.;
	float micro=1.-smoothstep(.004,.017,pixel);
	float travel=(grill?.29:(oven?.44:.49))*t;
	vec3 sweep=vec3(.043*t,travel,.031*t);
	float wake=0.;
	for(int i=0;i<N;i++){
		vec3 q=p/span;
		vec2 edge=abs(p.xz/bounds.xz);
		p+=ray*ds;
		float u=q.y*span.y/bounds.y;
		float plume_heat=history(u);
		float lift=smoothstep(.04,.44,u);
		vec2 centre=bend(q.y,t);
		if(oven)centre.y+=.26*smoothstep(.42,.94,u)-.11;
		q.xz-=centre;
		vec3 metres=q*span;
		vec3 flow=metres*axis-sweep;
		// The large lobe transports the finer folds. No random frame noise.
		float curl=eddy(flow*.54+vec3(.16,.27,.43));
		q.x+=.17*curl*lift;
		float mask;
		if(grill){
			mask=(1.-smoothstep(.38,.524,abs(q.x)))*(1.-smoothstep(.17,.53,abs(q.z)));
			mask*=smoothstep(.06,.28,u)*(1.-smoothstep(.49,.95,u));
		}else if(oven){
			mask=(1.-smoothstep(.18,.513,abs(q.x)))*(1.-smoothstep(.17,.544,abs(q.z)));
			mask*=smoothstep(.035,.46,u)*(1.-smoothstep(.755,.99,u));
		}else{
			mask=(1.-smoothstep(.159,.558,length(q.xz)))*smoothstep(.025,.29,u)*(1.-smoothstep(.48,.97,u));
		}
		// Wind can push the upper plume sideways. Fade it before the
		// bounding volume ends, even under peak gusts.
		mask*=1.-smoothstep(.426,.499,max(edge.x,edge.y));
		if(mask<.001)continue;
		flow.xz+=vec2(.106,-.052)*curl;
		flow.y+=.043*curl+.029*(plume_heat-1.);
		vec2 slope=gradient(flow,dx,dy);
		if(micro>.001){
			vec3 detail=flow*2.17+vec3(.064,.235,-.058)*t;
			slope+=.205*micro*gradient(detail,dx*2.17,dy*2.17);
		}
		// A ray bent close to the receiver has less remaining distance
		// to travel. The square root keeps shallow, recessed ovens readable.
		float here=cut.x+(float(i)+.5)*ds;
		float lever=sqrt(clamp((scene-here)/max(scene,.001),0.,1.));
		float path=mask*ds;
		warp+=path*lever*slope*clamp(plume_heat,.68,1.36);
		wake+=path*here;
		mass+=path;
		if(!enclosed)soot+=path*smoothstep(.09,.345,curl)*smoothstep(.15,.55,u);
	}
	if(mass<.002)discard;
	float focus=PROJECTION_MATRIX[1][1]*.5;
	float gain=oven?.037:(grill?.0046:.0121);
	vec2 pixels=-warp*(.5/eps)*gain*focus*VIEWPORT_SIZE.y*heat_refraction;
	float cap=min((oven?7.3:(grill?5.1:6.6))*VIEWPORT_SIZE.y/720.,.022*span.y/max(.00001,pixel));
	pixels*=cap*inversesqrt(cap*cap+dot(pixels,pixels));
	vec2 offset=pixels/VIEWPORT_SIZE;
	vec2 uv=SCREEN_UV+offset;
	vec2 border=min(uv,1.-uv)*VIEWPORT_SIZE;
	float keep=smoothstep(0.,3.,min(border.x,border.y));
	// Check both ends and the middle of a displacement so a foreground
	// silhouette cannot be pulled across a narrow strip of hot background.
	float guard=mix(cut.x,wake/mass,.62);
	float end=opaque_distance(uv,INV_PROJECTION_MATRIX)/scale;
	float mid=opaque_distance(SCREEN_UV+.5*offset,INV_PROJECTION_MATRIX)/scale;
	keep*=smoothstep(.0,.045,min(end,mid)-guard);
	float strength=fade*smoothstep(.006,.084,mass);
	vec3 back=textureLod(screen_tex,SCREEN_UV+offset*keep*strength,0.).rgb;
	ALBEDO=mix(back,vec3(.175,.131,.102),min(soot*.155,.105));
	ALPHA=strength;
}
