shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "spring_domain.gdshaderinc"
uniform sampler2D bank_light : hint_screen_texture,repeat_disable,filter_linear;
uniform float sky_energy=1.;
varying vec3 state;
varying vec2 screen_axis;
varying vec2 phase_uv;
void vertex(){
	float id=VERTEX.z;
	bool finger=id<384.;
	bool falls=mod(id,4.)<1.5 || id>=6208.;
	vec3 seed=hash33(vec3(id,.712,stream.w));
	float lifetime=falls?mix(.66,2.14,seed.z):mix(.21,.57,seed.z);
	float cycle=TIME/lifetime+seed.y;
	float age=fract(cycle)*lifetime;
	vec3 rnd=hash33(vec3(id*.77,stream.w,floor(cycle)));
	vec3 salt=hash33(rnd+52.8);
	// Pick a patch of the flowing surface. Retain collisions with high
	// compression / vorticity rather than emitting from the entire mesh.
	vec2 p=vec2((rnd.x-.5)*2.29,falls?-.047:-7.2*rnd.y);
	vec4 flow=section(p);
	vec4 air=entrainment(p);
	float force=clamp(air.g*1.53+.74*air.r,.0,1.);
	float amount=smoothstep(.008,.074,flow.w);
	if(!falls) amount*=smoothstep(.075,.42,force);
	vec2 foot=chart_to_site(p);
	if(falls) foot.y+=.071*sin(8.7*p.x+stream.w)+.036*sin(18.2*p.x);
	float level=spur_height(p,flow,air,TIME-age);
	float upward=falls?.21+.87*rnd.z:(.79+1.71*rnd.z)*(.61+.57*force);
	vec2 dir=flow.yz*vec2(stream.y,stream.z/7.5);
	dir.y=falls?lip_speed(flow.z):dir.y;
	vec2 spill=(salt.xy-.5)*vec2(2.06,1.24);
	dir+=spill*(.49+.72*force);
	// Capillary time of a ligament (seconds). Thin tips bead up sooner.
	float r=(.0022+.0092*salt.z*salt.z)*(falls?.77:1.);
	float cap_time=sqrt(998.2*r*r*r/.07274);
	float flight=age;
	if(finger){
		float span=clamp(1.1*cap_time,.012,.048);
		flight=max(.0,age-(1.-UV.y)*span);
		amount*=(1.-smoothstep(.044,.14+3.1*cap_time,age));
	}
	vec3 pos=vec3(foot.x,level,foot.y)+flight*vec3(dir.x,upward-4.905*flight,dir.y);
	if(!falls){
		vec2 end=site_to_chart(pos.xz);
		float h=spur_height(end,section(end),entrainment(end),TIME);
		amount*=mix(smoothstep(-.058,.012,pos.y-h),1.,smoothstep(-.18,.0,end.y));
	}
	float life=age/lifetime;
	amount*=smoothstep(.0,.025,age)*(1.-smoothstep(.58,.99,life));
	vec3 v=mat3(MODELVIEW_MATRIX)*vec3(dir.x,upward-9.81*flight,dir.y);
	vec3 centre=(MODELVIEW_MATRIX*vec4(pos,1.)).xyz;
	vec2 axis=normalize(v.xy+vec2(.00003));
	vec2 tangent=vec2(axis.y,-axis.x);
	float radius=finger?r*1.57*(1.-.71*UV.y):r*.56;
	float streak=min(.048,.0031*length(v.xy));
	if(!finger) radius*=.68+.32*sqrt(max(.0,1.-life));
	float visible=smoothstep(.14,.67,-centre.z)*(1.-smoothstep(26.,56.,-centre.z));
	amount*=visible;
	vec2 sheet=tangent*VERTEX.x*radius*2.;
	if(!finger)sheet+=axis*(UV.y-.5)*(2.*radius+streak);
	centre.xy+=sheet*smoothstep(.0,.13,amount);
	VERTEX=centre;
	MODELVIEW_MATRIX=mat4(1.);
	state=vec3(amount,float(finger),life);
	screen_axis=axis;
	phase_uv=vec2(id*.64+UV.x,flight*37.);
}
void fragment(){
	if(state.x<.005)discard;
	vec2 d=UV*2.-1.;
	float rr=dot(d,d);
	float mask=1.-smoothstep(.31,1.,rr);
	if(state.y>.5){
		float gap=vnoise2(phase_uv*vec2(3.,1.6));
		mask=(1.-smoothstep(.3,1.,abs(d.x)))*smoothstep(.01,.34,gap-.12*UV.y);
	}
	if(state.y>.5) mask*=smoothstep(.0,.39,d.y+1.)*(1.-smoothstep(.37,1.,d.y));
	if(mask<.01)discard;
	vec2 norm=d.x*vec2(screen_axis.y,-screen_axis.x)+d.y*screen_axis*(1.-state.y);
	NORMAL=normalize(vec3(norm,sqrt(max(.001,1.-dot(norm,norm)))));
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.);
	// A transparent core transmits the bank behind it. Shorter ligaments
	// scatter more light than individual droplets of clear water.
	float edge=smoothstep(.18,.86,rr);
	vec2 bend=norm*.0046*(1.-.69*state.y);
	vec3 bank=textureLod(bank_light,SCREEN_UV-bend,0.).rgb;
	float sky=smoothstep(-.26,.67,dot(reflect(-VIEW,NORMAL),VIEW_MATRIX[1].xyz));
	ALBEDO=mix(vec3(.11,.17,.19),vec3(.38,.49,.51),.33*edge+.19*state.y);
	EMISSION=min(bank,vec3(2.))*(.47-.19*edge)+sky_energy*vec3(.54,.71,.74)*(.094+.63*sky+.21*rim);
	BACKLIGHT=vec3(.16,.31,.33)*(.33+.67*edge);
	SPECULAR=.47;
	ROUGHNESS=.105+.06*state.y;
	ALPHA=mask*state.x*mix(.52+.35*edge,.57,state.y);
}
