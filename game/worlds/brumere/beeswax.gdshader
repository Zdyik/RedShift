shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "burner.gdshaderinc"
uniform sampler2D deposits : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 v;
varying flat float part;
varying flat float lit;
varying flat float pulse;
varying flat float shade;

void vertex(){
	float phase=INSTANCE_CUSTOM.x;
	part=UV2.x;
	lit=INSTANCE_CUSTOM.w;
	pulse=1.+.15*burner_pulse(air_seconds(TIME),phase);
	shade=sin(phase*11.);
	v=VERTEX;
	if(part>1.5){
		VERTEX.y=.16+(v.y-.16)*.16/INSTANCE_CUSTOM.z;
		VERTEX.xz/=INSTANCE_CUSTOM.y;
	}else{
		if(part>.5 && v.y>.01){
			float run=sin(UV2.y*7.59+phase*4.);
			VERTEX.y=.158+(v.y-.158)*(.74+.29*run);
			VERTEX.xz+=vec2(-v.z,v.x)*(.096*sin(v.y*55.+phase)+.04*run)*smoothstep(.0,.035,.16-v.y);
		}
		float crest=smoothstep(.132,.165,v.y)*smoothstep(.028,.037,length(v.xz));
		VERTEX.y+=crest*(.0022*sin(dot(v.xz,vec2(133.,46.))+phase)+.0019*shade);
	}
}
void fragment(){
	float layer=length(v.xz);
	float pore=fract(52.982*fract(dot(floor(v*1370.),vec3(.06711,.00584,.023))));
	float blur=1.-smoothstep(.0002,.0019,length(fwidth(v)));
	float scatter=exp(-max(.16-v.y,0.)*36.);
	float melt=(1.-smoothstep(.022,.036,layer))*smoothstep(.151,.155,v.y);
	float base=smoothstep(.002,.033,v.y);
	float residue=texture(deposits,v.xy*3.+v.z*2.12+shade).g;
	float fleck=texture(deposits,v.zy*10.+v.x*8.11).g;
	float graze=1.-abs(dot(NORMAL,VIEW));
	vec3 wax=mix(vec3(.345,.215,.096),vec3(.57,.396,.217),.54+.21*shade+.23*sin(74.*v.y+v.x*96.));
	wax*=.714+.139*blur*(pore-.5)+.083*graze+.344*residue+.22*fleck;
	wax*=1.-(.16+.28*residue)*(1.-lit)*scatter;
	ALBEDO=wax*(.53+.47*base)*(1.-.43*melt);
	ROUGHNESS=.406-.251*melt-.104*part+.115*(pore-.5)*blur;
	EMISSION=vec3(1.,.264,.027)*lit*pulse*scatter*(.31+.29*graze+.27*melt);
	SPECULAR=.39;
	BACKLIGHT=vec3(.26,.117,.04)*(scatter+.22);
	if(part>1.5){
		ALBEDO=vec3(.009,.005,.003)*(.83+.51*blur*pore);
		EMISSION=vec3(1.21,.17,.009)*step(2.5,part)*lit*pulse;
		BACKLIGHT=vec3(0.);
		ROUGHNESS=.86;
	}
}
