shader_type spatial;
render_mode cull_back, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
varying vec3 p;
varying flat float moving;
void vertex() {
	p=VERTEX;
	moving=INSTANCE_CUSTOM.a;
}
void fragment() {
	// The darker rear film and dotted frit around the seal keep a visible
	// boundary between the glass and the glossy paint.
	float rim = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),2.67);
	vec2 along = vec2(p.x+p.z,p.y);
	vec2 dots = along*145.;
	float near = 1.-smoothstep(.27,1.2,length(fwidth(dots)));
	float fringe = (1.-smoothstep(.18,.37,length(fract(dots)-.5)))*near;
	float border = max(1.-smoothstep(.113,.119,p.y),fringe*(1.-smoothstep(.12,.156,p.y)));
	vec2 rain = along*vec2(87.,66.);
	vec2 drop = fract(rain)-hash22(floor(rain))*.63-.16;
	float beads = (1.-smoothstep(.10,.24,length(drop)))*near*(1.-moving);
	NORMAL = normalize(NORMAL + vec3(drop,0.)*beads*1.28);
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 world = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 glow = night_reflection(ray,world,.16);
	ALBEDO = mix(vec3(.006,.019,.031),vec3(.009,.011,.015),border);
	EMISSION = glow*vec3(.571,.82,.967)*(.37+.48*rim+.32*beads)*(1.-.91*border);
	ROUGHNESS = .125+border*.29;
	SPECULAR = .38;
	ALPHA = mix(clamp(.56+.38*rim+.14*smoothstep(.18,1.2,p.z),.0,.96),1.,border);
}
