shader_type spatial;
uniform float signal_clock;
uniform sampler2D wear : repeat_enable,filter_linear_mipmap;
varying vec3 pos;
varying flat vec4 finish;
varying flat float live;

void vertex(){
	pos=VERTEX;
	finish=CUSTOM0;
	float t=mod(signal_clock+INSTANCE_CUSTOM.r,INSTANCE_CUSTOM.a);
	float aspect=1.+step(INSTANCE_CUSTOM.g,t)+step(INSTANCE_CUSTOM.g+INSTANCE_CUSTOM.b,t);
	live=1.-step(.5,abs(round(CUSTOM0.w*32.)-aspect));
}
void fragment(){
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	float grain=texture(wear,pos.xy*.76+pos.z*vec2(.18,.47)).r;
	ROUGHNESS=clamp(finish.x+.18*(grain-.5),.11,.84);
	METALLIC=finish.y;
	ALBEDO=paint*(.7+.45*grain);
	if(finish.w>.01){
		vec2 q=pos.xy-vec2(2.75,5.46);
		q.x-=.49*round(q.x/.49);
		float radius=length(q)*6.;
		vec2 pixel=q*39.;
		float aa=clamp(length(fwidth(pixel)),.0,1.);
		float die=1.-smoothstep(.19,.44,length(fract(pixel+.5)-.5));
		float matrix=mix(die,.305,smoothstep(.16,.81,aa));
		float fres=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
		ALBEDO=paint*(.038+.09*matrix)+vec3(.04*fres);
		EMISSION=live*(paint+.075*matrix)*(3.4+10.*matrix)*(1.-.47*smoothstep(.6,1.,radius))*(1.-.66*fres);
	}
}
