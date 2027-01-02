shader_type spatial;
#include "res://shaders/air_weather.gdshaderinc"
uniform sampler2D brushed : filter_linear_mipmap, repeat_enable;
instance uniform vec4 aim=vec4(0.,1.,0.,.79);
instance uniform vec4 pulse=vec4(1.);
varying vec3 housing;
varying vec3 finish;
varying vec3 paint;
varying float crown;

// Shortest rotation from +Y to the exhibit direction, about the ball joint.
vec3 point_at(vec3 p,vec3 axis){
	vec3 k=vec3(axis.z,0.,-axis.x);
	vec3 c=cross(k,p);
	return p+c+cross(k,c)/(1.+axis.y);
}

void vertex(){
	housing=VERTEX;
	paint=pow(COLOR.rgb,vec3(2.2));
	finish=CUSTOM0.xyz;
	crown=NORMAL.y;
	if(CUSTOM0.w>.01){
		vec3 swivel=vec3(0.,aim.w,0.);
		VERTEX=swivel+point_at(VERTEX-swivel,aim.xyz);
		NORMAL=point_at(NORMAL,aim.xyz);
	}
}

void fragment(){
	// Sample in the unrotated fixture so machining marks stay on the casing.
	vec2 uv=(housing.xz+housing.y*vec2(.62,.89))*.78;
	float wear=texture(brushed,uv).r;
	float grain=texture(brushed,uv*vec2(8.,1.7)).r;
	float edge=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
	float rim=1.-smoothstep(.0,.007,edge);
	ALBEDO=paint*(.71+.44*wear+.25*grain)+vec3(.16,.155,.14)*rim*wear;
	METALLIC=finish.y;
	ROUGHNESS=clamp(finish.x+(wear-.5)*.23+grain*.067-rim*.07,.12,.88);
	if(finish.z>0.){
		float t=fract((air_seconds(TIME)+pulse.w)/6.+.5)-.5;
		float flash=1.-smoothstep(.0,.74,abs(t)*6.);
		float axial=pow(max(0.,dot(NORMAL,VIEW)),4.);
		float core=smoothstep(.64,.99,crown);
		vec3 hue=mix(pulse.rgb,vec3(1.),.32*core*axial);
		EMISSION=hue*finish.z*12.*(.08+core*.42+axial*.91)*(1.+.26*flash);
	}
}
