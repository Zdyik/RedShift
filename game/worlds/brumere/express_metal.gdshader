shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local_point;
varying vec3 local_n;
varying vec2 finish;
varying flat float phase;

void vertex() {
	// The scan follows the casting around the axle and through curves.
	local_point=VERTEX;
	local_n=NORMAL;
	finish=CUSTOM0.rg;
	phase=INSTANCE_CUSTOM.z;
}

void fragment() {
	vec2 p=local_chart(local_point,local_n)+vec2(phase,.37*phase);
	float fine=1.-smoothstep(11.,33.,-VERTEX.z);
	vec2 uv=p*1.19;
	vec3 oxide=texture(flaking,uv).rgb;
	float grime=texture(deposits,p*vec2(1.88,.74)).r;
	float pit=smoothstep(.025,.188,oxide.r-oxide.b);
	float score=texture(scratches,p*1.91).r*fine;
	float wear=clamp(.45*pit+.23*grime,.0,.64);
	vec3 c=COLOR.rgb*(.86+1.34*oxide.r+.49*grime);
	c=mix(c,vec3(.099,.059,.035)*(.37+1.19*oxide.r),wear*.58);
	c+=vec3(.11,.104,.089)*score;
	NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(flaking_n,uv).rg,(.28+.57*wear)*fine);
	ALBEDO=c;
	METALLIC=clamp(finish.y-.31*wear+.12*score,.06,.84);
	ROUGHNESS=filtered_roughness(clamp(finish.x+.25*wear-.11*grime-.09*score,.164,.74),NORMAL);
	// A thin, interrupted sky reflection keeps the wet rims distinct in
	// the shadow beneath the running boards and the passenger saloons.
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float skylight=smoothstep(-.09,.3,ray.y)*(1.-smoothstep(.34,.67,ray.y));
	float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),4.);
	EMISSION=vec3(.81,.88,.91)*(.004+.058*skylight+.079*fresnel)*(.22+finish.y)*(.58+.72*grime+1.46*oxide.r);
}
