shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx, depth_draw_always;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/river_surface.gdshaderinc"
#include "res://shaders/dive_surface.gdshaderinc"

void fragment() {
	if (FRONT_FACING) {
		float t = TIME;
		vec2 q = river_xz + vec2(sin(river_xz.y*.4+t*.37),sin(river_xz.x*.65+t*.45)) * .36;
		float a = fbm2(q * vec2(.66,2.18)+vec2(-.27,.72)*t,3);
		float b = fbm2(q.yx * vec2(1.26,.45)+vec2(.4,-.27)*t,3);
		float h = sin(dot(q,vec2(.67,2.1))+t*1.36+b*6.);
		vec2 q0 = river_xz-bridge_anchors.xy, q1 = river_xz-bridge_anchors.zw;
		vec2 bridge = dot(q0,q0)<dot(q1,q1) ? q0 : q1;
		float froth, meniscus, flotsam, spread;
		vec2 rain_return;
		vec2 tilt = river_motion(river_xz,bridge,smoothstep(30.,142.,-VERTEX.z),length(fwidth(river_local)),
			a-.5,b-.5,froth,meniscus,flotsam,spread,(mat3(INV_VIEW_MATRIX)*VIEW).xz,rain_return);
		tilt += vec2(.14*(a-.5),.18*(b-.5)+.009*h);
		NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x,1.,tilt.y,0.)).xyz);
		float fres = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
		vec3 deep = vec3(.011,.074,.066);
		vec3 mirror = vec3(.042,.112,.121);
		ALBEDO = mix(deep,mirror,fres)*(.98+.02*h+.061*flotsam)+vec3(.42,.49,.46)*froth;
		ALBEDO += vec3(.042,.119,.097)*aeration.x+vec3(.016,.068,.059)*smoothstep(.014,.13,elevation);
		BACKLIGHT = vec3(.028,.108,.106)*smoothstep(.035,.12,elevation);
		ROUGHNESS = .12+.26*froth-.037*meniscus+.68*spread;
		SPECULAR = .44;
		ALBEDO*=1.-.5*rain_return.x;
		ALBEDO+=vec3(.16,.21,.22)*rain_return.y*(1.-froth);
		ALBEDO *= dive_rim(VERTEX,INV_PROJECTION_MATRIX);
	} else {
		LIGHT_VERTEX = normalize(VERTEX)*.06;
		EMISSION = dive_exit(VERTEX,VIEW_MATRIX,INV_VIEW_MATRIX,PROJECTION_MATRIX,
			INV_PROJECTION_MATRIX,SCREEN_UV,MODEL_MATRIX[3].y,0.0);
		ALBEDO = vec3(0.);
		SPECULAR = 0.;
		ROUGHNESS = 1.;
	}
}
