// The opaque road still casts shadows and records its full depth. A shallow
// layer on the asphalt alone can pick up the actual railings, passing cars,
// towers and gantry lights. Draw before vehicle glass and rain particles.
shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, shadows_disabled;
#include "res://shaders/planet_weather.gdshaderinc"
uniform sampler2D street : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D surface : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D grit : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D binder : filter_linear_mipmap, repeat_enable;

void vertex(){
	VERTEX+=NORMAL*.006;
}

vec2 panel(vec3 p,mat4 projection){
	vec4 q=projection*vec4(p,1.);
	return .5+.5*q.xy/max(.001,q.w);
}

float gap(vec2 uv,mat4 invert){
	float z=textureLod(surface,uv,0.).r;
	return -invert[3].z/max(.000001,invert[2].w*z+invert[3].w);
}

void fragment(){
	float span=length(VERTEX);
	float fade=1.-smoothstep(76.,132.,span);
	vec2 sub=UV*vec2(.247,.236);
	float grain=texture(binder,sub).r;
	float wet=smoothstep(.28,.75,texture(binder,sub*.192).r+.23*(grain-.56))*planet_weather.y;
	vec2 ripple=texture(grit,sub).rg-.5;
	float shoulder=1.-smoothstep(.0,.34,UV2.x-abs(UV.x));
	float angle=clamp(dot(VIEW,NORMAL),.0,1.);
	float facing=pow(1.-angle,2.6);
	float strength=(.102+.453*facing)*(.28+.87*wet)*fade*(1.-shoulder)*planet_weather.y;
	if(strength<.011){discard;}
	vec3 ray=reflect(-VIEW,NORMAL);
	ray.xy+=ripple*(.093-.053*wet);
	vec2 spot=vec2(.0);
	float hit=.0;
	float travel=.0;
	float stride=.42+.024*span;
	// Search larger intervals in the distance. Reject rays crossing in
	// front of the camera or falling behind an unrelated foreground object.
	for(int i=0;i<16;i++){
		travel+=stride;
		vec3 p=VERTEX+ray*travel;
		if(p.z>-.1 || travel>104.){break;}
		spot=panel(p,PROJECTION_MATRIX);
		if(max(abs(spot.x-.5),abs(spot.y-.5))>.495){break;}
		float d=gap(spot,INV_PROJECTION_MATRIX)-p.z;
		if(d>=0.){
			if(d<stride+.36){
				float lo=travel-stride;
				float hi=travel;
				for(int j=0;j<4;j++){
					float mid=.5*(lo+hi);
					vec3 h=VERTEX+ray*mid;
					vec2 uv=panel(h,PROJECTION_MATRIX);
					if(gap(uv,INV_PROJECTION_MATRIX)>h.z)hi=mid;
					else lo=mid;
				}
				vec3 h=VERTEX+ray*hi;
				spot=panel(h,PROJECTION_MATRIX);
				hit=1.-smoothstep(.02,.18+stride*.091,abs(gap(spot,INV_PROJECTION_MATRIX)-h.z));
				hit*=smoothstep(.029,.28,hi*angle);
			}
			break;
		}
		stride*=1.228;
	}
	if(hit<.005){discard;}
	hit*=1.-smoothstep(.414,.495,max(abs(spot.x-.5),abs(spot.y-.5)));
	vec3 reflected=textureLod(street,spot,.49+1.75*(1.-wet)+.009*travel).rgb;
	ALBEDO=min(reflected,vec3(2.8))*vec3(.86,.92,.99);
	ALPHA=strength*hit;
}
