#include "res://shaders/air_field.gdshaderinc"

// All layers of a banner (dye, embroidery, hem and fringe) share height
// and transverse position, including the folded strips in the low LOD.
void silk_motion(inout vec3 point,inout vec3 n,mat4 model,mat3 inverse_basis,
		float seed,float loose,float span,float t){
	if(loose<=0.)return;
	float lag=loose*(span>.15?.36:.14);
	vec3 flow=air_wind((model*vec4(point,1.)).xz,t-lag,0.);
	vec3 push=inverse_basis*vec3(flow.x,0.,flow.y);
	float wave=t*2.66-loose*4.51+seed+point.x*1.73;
	float wrinkle=t*6.08-loose*8.13+seed+point.x*5.7;
	float tail=smoothstep(.64,1.,loose);
	float weight=loose*span;
	float ripple=(.18+.82*flow.z)*weight;
	point+=push*weight*(.74+.25*sin(wave));
	point.z+=ripple*(.39*sin(wave)+.18*tail*sin(wrinkle));
	point.y+=ripple*loose*(.21+.069*cos(wave));
	n=normalize(n+vec3(-.67*cos(wave)-1.03*tail*cos(wrinkle),-.89*sin(wave),0.)*ripple*n.z);
}
