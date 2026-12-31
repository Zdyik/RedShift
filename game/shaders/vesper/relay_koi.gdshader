// Animated optical sculpture. A single translucent pass tests opaque
// scene depth and adds light without writing a silhouette into the street.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"

instance uniform float spawn_phase = 0.;
varying flat int piece;
varying flat float bank;
varying vec3 rest;
varying vec3 eye_n;
varying float elevation;
varying float drive;
const vec3 BRASS_LIGHT = vec3(2.08,1.025,.241);
const vec3 PEARL_LIGHT = vec3(.61,.79,.82);
const vec3 LACQUER_LIGHT = vec3(1.47,.068,.016);
const vec3 FIBRE_LIGHT = vec3(.079,1.51,1.76);

void vertex(){
	piece=int(round(UV2.x));
	bank=UV2.y;
	rest=VERTEX;
	// Propagate a stroke from the shoulder to the fork. Differentiate
	// the spine to carry the section, eye sockets and fins with the turn.
	float t=TIME*2.35619449+spawn_phase*6.2831853;
	float x=rest.x;
	float phase=t+7.2*x;
	float tail=clamp((.13-x)/.64,0.,1.);
	float amplitude=.011+.118*tail*tail;
	float dz=7.2*amplitude*cos(phase)-.36875*tail*sin(phase);
	float lift=.062*sin(t/3.)+.024*cos(phase*.666667);
	float pitch=.102*sin(t/5.)-.1152*sin(phase*.666667);
	vec3 spine=vec3(x+.078*sin(t/5.)+.017*tail*tail,
		lift+x*.102*sin(t/5.),amplitude*sin(phase));
	vec3 axis=normalize(vec3(1.,pitch,dz));
	vec3 up=normalize(vec3(-pitch,1.,0.));
	vec3 flank=cross(axis,up);
	float roll=.107*sin(t*.666667+x*5.);
	mat3 turn=mat3(axis,up*cos(roll)+flank*sin(roll),flank*cos(roll)-up*sin(roll));
	vec3 offset=vec3(0.,rest.yz);
	if(piece==1 || piece==2 || piece==3){
		float lag=phase-UV.x*2.2+UV.y*.71;
		float flex=UV.x*UV.x;
		offset.z+=.023*flex*sin(lag);
		offset.y+=.014*flex*cos(lag);
		if(piece==3){
			offset.y+=.029*UV.x*sin(t-UV.x*1.9+bank*.4);
			offset.z+=bank*.012*UV.x*cos(t-UV.x*.9);
		}
	}else if(piece==5){
		offset.y+=.018*UV.x*sin(t-4.1*UV.x);
	}
	VERTEX=spine+turn*offset;
	NORMAL=turn*NORMAL;
	eye_n=normalize(mat3(MODELVIEW_MATRIX)*NORMAL);
	elevation=VERTEX.y;
	drive=t;
}

float koi_band(float d,float half_w,float px){
	float filter_width=max(.00001,px);
	return (1.-smoothstep(max(0.,half_w-.5*filter_width),half_w+.5*filter_width,abs(d)))*
		min(1.,2.*half_w/filter_width);
}

vec3 shell_colour(vec3 p,vec2 st,float pixel,float facing){
	// A continuous lacquer pattern follows the contour from belly to back.
	float rough=vnoise2(p.xy*vec2(31.,22.)+p.z*9.+spawn_phase*51.);
	float ink=sin(27.*p.x+8.*p.y)+.69*cos(31.*p.y-16.*p.x)+1.61*(rough-.5);
	float red=smoothstep(-.128,.069+pixel*28.,ink);
	float cap=length((p.xy-vec2(.37,.058))*vec2(.86,1.29));
	red=max(red,1.-smoothstep(.043,.049+pixel,cap));
	vec3 colour=mix(PEARL_LIGHT,LACQUER_LIGHT,red);
	float shade=.47+.41*smoothstep(-.093,.132,p.y);
	float rim=pow(1.-clamp(facing,.0,1.),2.);
	float polished=exp2(-270.*pow(abs(facing-.79),2.));
	float armour=1.-smoothstep(.27,.305,p.x);
	// Staggered rows of scalloped metal. Both the very thin brass bevel
	// and the larger plate boundary converge before they alias.
	vec2 scale=st*vec2(28.,20.);
	float row=mod(floor(scale.y+.5),20.);
	float h=fract(scale.y+.5)-.5;
	float s=scale.x+row*.5+.94*h*h;
	vec2 cell=vec2(floor(s),row);
	float pick=hash12(cell);
	float arc=fract(s+.5)-.5;
	float resolved=armour*(1.-smoothstep(.006,.022,pixel));
	float gap=koi_band(arc,.078,pixel*32.);
	float lip=koi_band(arc+.106,.031,pixel*32.);
	colour*=shade*(1.+resolved*((pick-.5)*.39-.77*gap));
	colour+=BRASS_LIGHT*lip*resolved*(.29+.42*pick);
	colour+=PEARL_LIGHT*polished*.14;
	// Main cheek plate, two exhaust slots and a thin return around the jaw.
	float jaw=p.x-.283-2.73*(p.y-.013)*(p.y-.013);
	float cheek=smoothstep(.015,.06,abs(p.z));
	float seam=koi_band(jaw,.007,pixel)+koi_band(jaw+.019,.003,pixel);
	colour*=1.-.82*cheek*seam;
	colour+=BRASS_LIGHT*koi_band(jaw-.009,.0039,pixel)*cheek;
	colour+=FIBRE_LIGHT*koi_band(jaw+.019,.0017,pixel)*cheek;
	float collar=koi_band(p.x+.179,.009,pixel);
	colour=mix(colour,BRASS_LIGHT,collar*.82);
	// Luminous articulation following the lateral line to the tail.
	float lateral=p.y-.011-.032*sin(7.*p.x-.86);
	float travel=.5+.5*cos(17.*p.x+drive);
	float trace=koi_band(lateral,.0036,pixel)*armour*smoothstep(.009,.028,abs(p.z));
	colour+=mix(BRASS_LIGHT,FIBRE_LIGHT,travel)*trace*(.53+.41*travel);
	colour+=mix(BRASS_LIGHT,FIBRE_LIGHT,smoothstep(.11,.24,p.y-p.x*.12))*rim*.63;
	if(p.x>.442)colour*=.36+.43*smoothstep(-.018,-.014,p.y);
	// Let the lens and its inset bezel replace the scales below the eye.
	float socket=length((p.xy-vec2(.397,.018))*vec2(1.073,1.));
	colour*=.047+.953*smoothstep(.018,.025+pixel,socket);
	return colour;
}

void fragment(){
	float pixel=max(.00001,length(fwidth(rest))*.71);
	float facing=dot(normalize(eye_n),VIEW);
	float scan=22.*elevation;
	float detail=1.-smoothstep(.16,.48,fwidth(scan));
	float grid=1.+.094*cos(scan*6.2831853-drive*.667)*detail;
	vec3 flux;
	float coverage;
	if(piece==0){
		flux=shell_colour(rest,UV,pixel,facing);
		coverage=.71*smoothstep(-.019,.021,facing);
	}else if(piece==4){
		float r=length(UV);
		float width_px=pixel/.022;
		float pupil=1.-smoothstep(.29,.37+width_px*.48,r);
		flux=FIBRE_LIGHT*(.39+.59*koi_band(r-.49,.094,width_px))*(1.-pupil);
		flux+=BRASS_LIGHT*koi_band(r-.837,.13,width_px);
		flux+=vec3(2.4)*koi_band(length(UV-vec2(.21,.28)),.122,width_px);
		coverage=.91*smoothstep(.0,.23,facing);
	}else if(piece==5){
		flux=mix(BRASS_LIGHT,FIBRE_LIGHT,smoothstep(.49,1.,UV.x));
		coverage=.72*(1.-smoothstep(.0018,.009,pixel));
	}else{
		float count=piece==1?18.:(piece==2?21.:13.);
		float fine=1.-smoothstep(.21,.61,fwidth(UV.y)*count);
		float filament=pow(.5+.5*cos(UV.y*count*6.2831853),5.);
		float rib=mix(.246,filament,fine);
		float border=koi_band(1.-UV.x,.029,fwidth(UV.x));
		float edge=koi_band(UV.y,.043,fwidth(UV.y));
		float pigment=smoothstep(.0,.81,UV.x+.086*sin(UV.y*16.+drive*.33));
		flux=mix(LACQUER_LIGHT,PEARL_LIGHT,pigment*.87);
		flux*=.51+.67*rib;
		flux+=BRASS_LIGHT*(.46*border+.43*edge+.28*rib);
		flux+=FIBRE_LIGHT*edge*pow(UV.x,3.)*.64;
		coverage=(.52+.24*rib)*(1.-.32*UV.x);
		if(piece==3 && bank*facing<0.)coverage*=.54;
	}
	float dist=length(VERTEX);
	float strength=smoothstep(1.6,6.,dist)*(1.-smoothstep(376.,612.,dist));
	ALBEDO=flux*1.16*grid;
	ALPHA=coverage*strength;
}
