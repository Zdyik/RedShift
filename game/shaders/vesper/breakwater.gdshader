shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/breakwater.gdshaderinc"
uniform sampler2D casting : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oxidation : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 pigment;
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	p=vec3(dot(world,normalize(MODEL_MATRIX[0].xyz)),world.y,VERTEX.z*abs(NORMAL.y));
	pigment=COLOR.rgb;
}
void fragment(){
	vec2 m=vec2(mod(p.x,192.),p.y+p.z);
	vec2 uv=m/3.2;
	float aa=max(.001,length(fwidth(m))*.42);
	vec3 cement=texture(casting,uv).rgb;
	vec3 oxide=texture(oxidation,m*vec2(.65,.086)).rgb;
	float tone=clamp(cement.g*1.8,.0,1.);
	float seep=vnoise2(m*vec2(5.4,.451))*.49+vnoise2(m*vec2(21.,.79))*.24+.27*tone;
	float spine=abs(mod(m.x+4.,8.)-4.);
	float leakage=(1.-smoothstep(.16,1.29,spine))*(.25+.75*seep);
	float foot=1.-smoothstep(.04,.63+.32*seep,p.y);
	float bloom=1.-smoothstep(.017,.196,abs(p.y-.28-.52*seep));
	float crust=smoothstep(.43,.73,seep+.24*tone)*(.73*leakage+.52*bloom);
	float dark=clamp(foot*.62+leakage*.62+smoothstep(.53,.68,seep)*.44,.0,.93);
	vec2 joint=abs(mod(m-vec2(0.,.9)+vec2(2.,.75),vec2(4.,1.5))-vec2(2.,.75));
	float key=(1.-smoothstep(.005,.017+aa,min(joint.x,joint.y)))*min(1.,.014/aa);
	float tie=length(abs(mod(m-vec2(.33,.33)+vec2(1.,.375),vec2(2.,.75))-vec2(1.,.375)));
	float pit=(1.-smoothstep(.013,.019+aa,tie))*min(1.,.021/aa);
	vec3 base=(.19+1.04*cement)*pigment*(1.-.54*dark);
	base=mix(base,oxide*vec3(.82,.63,.42),leakage*smoothstep(.31,.66,seep));
	base=mix(base,vec3(.52,.474,.387),clamp(crust,.0,.67));
	ALBEDO=base*(1.-.49*key-.61*pit);
	ROUGHNESS=clamp(.69+.16*tone-.42*dark+.26*crust,.22,.93);
	NORMAL_MAP=texture(grit,uv).rgb;
	NORMAL_MAP_DEPTH=.61;
	AO=max(.14,.97-.37*key-.43*pit-.41*foot);
	// Cast sea face below the roadway. The box X axis points opposite
	// the coastal tangent. A dark wetted band drains behind each surge.
	if(p.y<.18){
		float s=-p.x;
		float age=quay_age(quay_phase(s,TIME));
		float contact=TIME-age;
		float force=quay_energy(s,contact);
		float fan=quay_fan(s,contact).x;
		float runup=smoothstep(.0,.39,age)*(1.-smoothstep(.48,1.92,age));
		float tide=-2.61+runup*(.54+1.43*force+.19*fan)+.43*(seep-.46);
		float wet=1.-smoothstep(-.15,.07,p.y-tide);
		float spray=runup*wet;
		float strip=1.-smoothstep(-.42,.18,p.y);
		float streak=vnoise2(vec2(47.*m.x+.81*seep,(p.y+1.91*TIME)*3.67));
		float glint=smoothstep(.56,.88,streak+.45*(seep-.47))*spray;
		float grazing=1.-abs(dot(NORMAL,VIEW));
		ROUGHNESS=mix(ROUGHNESS,.114+.16*streak,wet);
		ALBEDO*=1.-.21*wet;
		// Diffuse bounce from the bright aerated strip below and a
		// narrow grazing reflection in the falling rivulets.
		EMISSION=strip*(1.-.59*key-.57*pit)*(
			vec3(.006,.011,.019)*(.43+tone+.25*wet+.55*spray)
			+vec3(.034,.066,.092)*glint*(.16+.71*grazing));
	}
}
