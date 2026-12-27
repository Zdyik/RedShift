shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
instance uniform vec4 optics : source_color = vec4(.21,.44,.51,1.);

void fragment(){
	// Street lamps and strips on both building lines are reflected across
	// the cylindrical shield. Keep their direction fixed as the head turns.
	vec3 lens_tint = optics.rgb;
	vec3 n = normalize(NORMAL);
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float az = atan(ray.x,ray.z);
	float phase = sin(az*4.+.27);
	float line = 1.-smoothstep(.011,.034,abs(ray.y-.27-.11*phase));
	float high = smoothstep(.2,.54,ray.y);
	float bars = pow(max(0.,cos(az*18.)),16.)*smoothstep(.04,.24,ray.y);
	vec2 grid = vec2(az*9.,ray.y*10.);
	float panes = smoothstep(.53,.65,hash12(floor(grid)))*step(.3,fract(grid.x))*step(.49,fract(grid.y));
	float edge = pow(clamp(1.-dot(n,VIEW),0.,1.),2.);
	vec3 strip = mix(vec3(.95,.31,.08),vec3(.27,.88,1.),smoothstep(-.6,.73,phase));
	float beads = smoothstep(.72,.93,vnoise2(UV*vec2(95.,30.)));
	float rim = 1.-smoothstep(.014,.057,min(UV.y,1.-UV.y));
	ALBEDO = lens_tint*(.24+.51*edge);
	ROUGHNESS = .115+.21*beads;
	METALLIC = .71;
	EMISSION = (1.-.8*rim)*((.025+.43*high+.26*edge)*lens_tint+
		strip*(line*.85+bars*.59+panes*.14+.17*beads));
	NORMAL = bump_dd(VERTEX,n,.00024*beads,.54);
}
