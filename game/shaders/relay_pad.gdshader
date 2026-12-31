// Landing pad perimeter lights and recessed rings. The existing approach
// sequence supplies tint and power, including the contact and lock flashes.
shader_type spatial;
#include "res://shaders/relay_diode.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.,.8,.5);
uniform float power = 4.;
uniform float loop_radius = 0.;
uniform float lip = .32;
varying vec3 pos;

void vertex(){
	pos=VERTEX;
}

void fragment(){
	float front=clamp(dot(NORMAL,VIEW),0.,1.);
	vec2 width=max(fwidth(pos.xz),vec2(.00001));
	float px=max(width.x,width.y);
	float seal;
	float value;
	if(loop_radius>0.){
		// Measure the tube across the flattened ring. Differentiate the
		// unwrapped position to avoid a false blur at the angular seam.
		vec2 direction=normalize(pos.xz);
		float sector=atan(pos.z,pos.x)/6.2831853;
		float count=round(loop_radius*6.2831853/2.5);
		float arc=loop_radius*6.2831853/count;
		vec2 chart=vec2((fract(sector*count)-.5)*arc,length(pos.xz)-loop_radius);
		vec2 footprint=vec2(dot(width,abs(direction.yx)),dot(width,abs(direction)));
		vec2 lens=relay_diffuser(chart,vec2(arc*.5,lip),footprint,front);
		seal=lens.y;
		value=lens.x;
	}else{
		// Six individual optics in an amber Fresnel cover. Resolve each
		// concentric cut until its period drops below two screen pixels.
		vec2 q=pos.xz/lip;
		float d=length(q);
		float socket=length(vec2(abs(q.x)-.31,mod(q.y+.25,.5)-.25));
		float core=exp2(-socket*socket*24.);
		float flutes=cos(d*72.)*(1.-smoothstep(.007,.014,px));
		float near=1.-smoothstep(.043,.21,px);
		seal=smoothstep(.86,1.,d)*near;
		value=mix(1.,(.68+.96*core+.16*flutes)*(1.-.89*seal),near);
	}
	ALBEDO=mix(tint*.061,vec3(.025,.034,.045),seal);
	ROUGHNESS=.24+.24*seal;
	METALLIC=.46*seal;
	EMISSION=tint*power*value;
}
