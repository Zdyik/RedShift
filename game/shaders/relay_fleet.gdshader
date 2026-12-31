// Traffic that flies itself. Each ship's place is worked out from the clock in the vertex stage, so a lane of
// fifty costs one draw and no script time. INSTANCE_CUSTOM: place in the lane, pace, slot, seed.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_prop.gdshaderinc"
#include "res://shaders/relay_lane.gdshaderinc"
#include "res://shaders/relay_diode.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/edge_finish.gdshaderinc"
#include "res://shaders/relay_sheetmetal.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
varying flat vec3 livery;
void vertex(){
	vec4 me=INSTANCE_CUSTOM;
	PROP_PAINT(me.w);
	prop_motion(kind,CUSTOM0.z,VERTEX,NORMAL,UV2,seed);
	// Company colours: ten lines call at Kessari.
	float h=fract(me.w*10.);
	livery=mix(vec3(.85),.55+.45*cos(6.283*(floor(me.w*10.)*.1+vec3(.02,.36,.62))),.75)*(.55+.4*h);
	vec3 p;
	vec3 dir;
	vec3 up;
	float show=fly(me,TIME,p,dir,up);
	vec3 z=-dir;
	vec3 x=normalize(cross(up,z));
	mat3 m=mat3(x,cross(z,x),z);
	VERTEX=p+m*(VERTEX*size)*show;
	NORMAL=m*NORMAL;
}
void fragment(){
	Finish f=prop_finish(UV,UV2,clamp(dot(NORMAL,VIEW),0.,1.),livery,1.);
	vec2 scan_uv=UV*.47;
	float px=length(fwidth(at));
	float response=1.-smoothstep(.026,.16,length(fwidth(scan_uv)));
	float relief=0.;
	vec2 nmap=vec2(.5);
	if(kind==1 || kind==2 || kind==11){
		float view_dot=clamp(dot(NORMAL,VIEW),0.,1.);
		if(max(UV2.x,UV2.y)<500. && min(UV2.x,UV2.y)>.001){
			vec2 lens=relay_diffuser(UV,UV2,fwidth(UV),view_dot);
			f.glow*=lens.x;
			f.albedo=mix(f.albedo,vec3(.022,.033,.041),lens.y);
			f.rough=.28+.26*lens.y;
		}else if(min(UV2.x,UV2.y)>999.){
			float visible=1.-smoothstep(.16,.81,length(fwidth(NORMAL)));
			// Preserve running-light colours, strobe timing and unresolved flux.
			f.glow*=mix(1.,.42+1.18*view_dot*view_dot,visible);
		}
	}
	if((kind==0 || kind==14) && pay.x>.17){
		float variation=texture(metal_plate_02_d,scan_uv).g-.064;
		nmap=texture(metal_plate_02_n,scan_uv).rg;
		float micro_r=texture(metal_plate_02_r,scan_uv).r-.661;
		f.albedo*=1.+response*clamp(variation*3.65,-.39,.43);
		f.rough+=response*.5*micro_r;
		if(max(UV2.x,UV2.y)<500. && min(UV2.x,UV2.y)>.18 && px<.19){
			relief=sheet_press(UV,UV2,px,micro_r,f.albedo,f.rough,f.ao);
		}else if(min(UV2.x,UV2.y)>999. && px<.77){
			// A turned hull's U stretches at the nose. Run segment
			// bands around the frame at stations along V instead.
			float station=(UV.y+.46)/3.2;
			float d=abs(fract(station+.5)-.5)*3.2;
			float line=(1.-smoothstep(.014,.036+px*.46,d))*min(1.,.067/max(px,.001));
			float joint=1.-smoothstep(.09,.16+px*.32,d);
			float fade=1.-smoothstep(.085,.77,px);
			float section=hash11(floor(station)+3.)-.5;
			f.albedo*=1.+fade*(section*.19-.53*line-.16*joint);
			f.rough+=fade*(.095*section+.23*line-.079*joint);
			relief=fade*(.016*joint-.024*line);
		}
		relief+=edge_finish(at,UV2-abs(UV),UV2,px,CUT_ALLOY,wear,f.albedo,f.rough);
	}
	NORMAL=bump_dd(VERTEX,NORMAL,relief,1.);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,nmap,response*.26);
	ALBEDO=f.albedo;
	ROUGHNESS=filtered_roughness(f.rough,NORMAL);
	METALLIC=f.metal;
	EMISSION=f.glow;
	AO=f.ao;
	SPECULAR=.45;
}
