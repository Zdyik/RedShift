// Canonical reach in metres. X = transverse, Y = distance from the brink
// (negative upstream). One texel per 31.25 mm. The second half is the
// entrainment history, its source, stream function and channel floor.
uniform sampler2D reach_map : filter_linear, repeat_disable;
uniform sampler2D pressure_map : hint_default_black,filter_linear,repeat_disable;
instance uniform vec4 stream = vec4(60.,1.,7.5,0.);

vec2 section_uv(vec2 p) {
	return clamp(vec2(p.x*.25+.5,.5+p.y/15.),vec2(.5/128.,.5/480.),vec2(1.-.5/128.,.5-.5/480.));
}
vec4 section(vec2 p){
	return textureLod(reach_map,section_uv(p),0.);
}
vec4 entrainment(vec2 p){
	return textureLod(reach_map,section_uv(p)+vec2(.0,.5),0.);
}
float channel_bend(float t){
	return .45*t*sin(6.1*t+stream.w);
}
vec2 chart_to_site(vec2 p){
	float t=-p.y/7.5;
	float apron=clamp(1.+p.y/.82,.0,1.);
	return vec2((p.x+channel_bend(t))*stream.y,-t*stream.z+.61*apron*apron*(2.25-1.25*apron));
}
vec2 site_to_chart(vec2 xz){
	float s=xz.y*7.5/stream.z;
	if(s>-.82){
		s=clamp(s,-.82,.0);
		for(int i=0;i<3;i++){
			float a=1.+s/.82;
			float z=s*stream.z/7.5+.61*a*a*(2.25-1.25*a);
			s=clamp(s-(z-xz.y)/(stream.z/7.5+.61/.82*a*(4.5-3.75*a)),-.82,.0);
		}
	}
	float t=-s/7.5;
	return vec2(xz.x/stream.y-channel_bend(t),-7.5*t);
}
float lip_speed(float downstream){
	// Derivative of the surface map at y=0. A short, outward sloping
	// apron speeds up the core, the side trickles stay close to the rock.
	return max(1.74,downstream*(stream.z/7.5+.61*.75/.82));
}
float strike_pulse(float rock_y,float angle,float time){
	float phase=stream.w+rock_y*4.67;
	float t=time-.061*abs(angle);
	float pulse=.47+.31*sin(11.6*t+phase+.87*sin(t*4.6+phase))+.21*sin(17.4*t+phase*2.38+angle);
	return smoothstep(.08,.89,pulse+.14*sin(27.6*t+2.1*angle));
}
vec4 pressure_head(vec2 p){
	return textureLod(pressure_map,section_uv(p)*vec2(1.,2.),0.);
}
float spur_height(vec2 p,vec4 flow,vec4 air,float time){
	// Two offset Lagrangian windows. Each newly seeded wave starts to
	// grow with zero weight, so the reset never pulls a crest upstream.
	float a=fract(time*2.42+stream.w);
	float b=fract(a+.5);
	float blend=smoothstep(.0,.5,abs(a-.5));
	vec2 k=vec2(12.,20.);
	vec2 d=p*k+stream.w;
	vec2 drift=flow.yz*k/2.42;
	vec2 w=mix(sin(d-drift*(a-.5)),sin(d-drift*(b-.5)),blend);
	float bore=smoothstep(.03,.14,flow.w);
	float cap=.012+.037*air.r+.052*air.g;
	float y=.76*flow.x+cap*bore*(w.y*.59+w.x*.34+.41*sin(28.*p.x+time*6.2+14.*p.y));
	vec4 pressure=pressure_head(p);
	if(pressure.x+pressure.y>.001){
		float pulse=strike_pulse(pressure.z,pressure.w,time);
		y+=bore*(pressure.x*(.027+.097*pulse)+pressure.y*(.019+.045*pulse));
	}
	return max(.024,y);
}
