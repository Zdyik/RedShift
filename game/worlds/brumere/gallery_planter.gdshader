shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/planet_weather.gdshaderinc"

uniform sampler2D leaves: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D scale: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain: source_color, filter_linear_mipmap, repeat_enable;
varying flat int part;
varying flat float seed;
varying vec3 local;

void vertex(){
	part=int(UV2.x+.5);
	seed=INSTANCE_CUSTOM.z;
	local=VERTEX;
	if(part>=3){
		// Keep the change of length coherent between stem and leaf.
		// Only shoots over the outer lip hang free. The roots stay fixed.
		float phase=seed*6.2831853;
		float tail=clamp(1.71-VERTEX.y,0.,1.4)*smoothstep(-.06,.063,VERTEX.z);
		float length_bias=.18+.22*sin(phase+VERTEX.x*5.3);
		VERTEX.y+=tail*length_bias;
		VERTEX.x+=tail*(.113*sin(phase+VERTEX.y*2.1));
		float free=tail+.57*max(0.,VERTEX.y-1.51);
		vec2 wind=planet_wind.xy;
		vec3 drift=vec3(wind.x,0.,wind.y)/max(1.,length(wind));
		float pulse=sin(2.13*TIME+phase+VERTEX.y*3.14);
		float sway=.0026*min(length(wind),9.)*(.57+.63*planet_wind.w);
		VERTEX+=drift*(free*sway*pulse);
	}
}

void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float wet=clamp(.67*planet_weather.x+.78*planet_weather.y,0.,1.);
	vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
	float top=max(0.,n.y);
	if(part==4){
		vec3 leaf=texture(leaves,UV).rgb;
		float vigour=.71+.59*UV2.y;
		float edge=smoothstep(-.139,.126,local.z);
		float open=max(edge,smoothstep(1.548,1.878,local.y));
		float beads=smoothstep(.29,.58,texture(grain,UV*4.7+UV2.y).g)*wet;
		ALBEDO=leaf*mix(vec3(1.85,1.69,1.26),vec3(1.34,1.59,1.87),seed)*vigour;
		ALBEDO*=1.-.17*wet-.14*beads;
		AO=.52+.48*open;
		BACKLIGHT=ALBEDO*vec3(.84,.83,.46);
		ROUGHNESS=.466+.18*UV2.y-wet*(.083+.13*top)-.09*beads;
	}else if(part==3){
		ALBEDO=vec3(.083,.071,.025);
		ROUGHNESS=.61-.105*wet;
	}else{
		vec2 q=vec2(local.x+.51*local.z,-local.y+.67*local.z)+seed;
		float pits=texture(grain,q*3.04).g;
		vec3 rust=texture(scale,q*1.76).rgb;
		float wash=texture(grain,q*vec2(4.1,.753)).r;
		if(part==0){
			ALBEDO=vec3(.067,.073,.078)*(.7+pits)+rust*.28;
			METALLIC=.57;
			ROUGHNESS=.41+.49*pits-.121*wet;
		}else if(part==1){
			// Fired troughs darken where damp accumulates under the lip.
			float stain=1.-smoothstep(1.418,1.46,local.y);
			vec3 clay=mix(vec3(.247,.106,.059),vec3(.117,.114,.076),seed);
			ALBEDO=clay*(.47+pits+wash)*(.67+.33*stain)*(1.-.16*wet);
			ROUGHNESS=.62+.31*pits-.24*wet;
			AO=.71+.26*stain;
		}else{
			ALBEDO=vec3(.057,.033,.021)*(.29+2.3*pits);
			ROUGHNESS=.81-.19*wet;
			AO=.54;
		}
	}
}
