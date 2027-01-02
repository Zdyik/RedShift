#include "res://shaders/planet_weather.gdshaderinc"
uniform vec3 ink : source_color;
uniform float turn;
uniform float bearing;
uniform float tilt;
uniform float roll;
uniform int channel;
instance uniform float delay=0.;

float atmospheric_transmission(float d){
	return exp2(-d*(mix(.001,.0024,air_weather.w)+.00092*planet_weather.x));
}

mat2 rotate2(float a){
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

// One deformation for the image and the surface samples. A droplet may
// retain a short exposure of the motor pose from its moment of excitation.
void pose_at(inout vec3 p,inout vec3 n,out vec3 rest,float tick,int part,float petal){
	float motor=0.;
	if(part==2)motor=TAU*fract(tick*.3475+.146*sin(tick*1.256637));
	if(part==3)motor=-TAU*fract(tick/60.);
	if(part==4)motor=-TAU*fract(tick/3600.);
	if(part==5)motor=-TAU*tick/43200.;
	if(part==6)motor=.75*sin(tick*.9424778);
	if(part==8){
		float open=.5+.5*sin(tick*1.0472);
		p.xz*=1.+petal*.29*open;
		p.y-=.04*petal*open;
	}
	p.xy=rotate2(motor)*p.xy;
	n.xy=rotate2(motor)*n.xy;
	rest=p;
	float a=bearing+turn*sin(tick*.34906585);
	// Mild rocking around the transverse axis, not a screen billboard.
	float b=tilt+.083*sin(tick*.52359878);
	float c=roll+.045*sin(tick*.69813170);
	p.xz=rotate2(-a)*p.xz;
	n.xz=rotate2(-a)*n.xz;
	p.yz=rotate2(b)*p.yz;
	n.yz=rotate2(b)*n.yz;
	p.xy=rotate2(c)*p.xy;
	n.xy=rotate2(c)*n.xy;
}
