shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform vec3 dye : source_color;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D finish : repeat_enable, filter_linear_mipmap;
uniform bool tails = false;
uniform bool trousers = false;
instance uniform vec2 knees = vec2(0.);
varying vec3 cloth;

void vertex() {
	cloth = VERTEX;
	if(tails) {
		// Each coat front follows its own knee. Keep the waist under the belt.
		float loose = smoothstep(.015,.45,-cloth.y);
		float reach = mix(knees.x,knees.y,smoothstep(-.075,.075,cloth.x));
		float lift = abs(reach);
		float flutter = sin(TIME*3.43+cloth.x*14.+cloth.z*10.);
		VERTEX.z += loose*(reach*.90+.012*flutter+.035*lift);
		VERTEX.y += loose*(lift*.42+.005*flutter);
		VERTEX.x += loose*.011*sin(2.*TIME+cloth.z*18.);
		NORMAL.y += loose*NORMAL.z*reach*2.06;
		NORMAL = normalize(NORMAL);
	}
}
void fragment() {
	vec2 p = vec2(cloth.x+.64*cloth.z,cloth.y);
	if(tails) p.x = UV.x*1.35;
	float px = length(fwidth(cloth));
	float close = 1.-smoothstep(.003,.019,px);
	float yarn = texture(weave,p*2.3).g;
	float shell = texture(finish,p*2.5).r;
	float wrinkle = vnoise2(p*vec2(14.,31.));
	float fold = sin(p.y*64.+wrinkle*5.+p.x*14.);
	float bead = smoothstep(.68,.88,vnoise2(p*vec2(278.,192.)))*close;
	float edge = pow(max(0.,1.-abs(dot(NORMAL,VIEW))),3.);
	vec3 albedo = dye*(.63+.48*wrinkle+.51*yarn+.085*fold);
	float piping = 0.;
	if(tails) {
		float panel = abs(fract(UV.x*6.+.5)-.5);
		float seam = 1.-smoothstep(.012,.026+px,panel);
		float cuff = 1.-smoothstep(.004,.008+px,abs(p.y+.392));
		float tape = smoothstep(.397,.407,-p.y);
		float scuff = vnoise2(p*vec2(96.,41.));
		albedo = mix(albedo,vec3(.015,.024,.031),tape*.71+seam*.23);
		piping = cuff*.55+seam*close*.08;
		albedo += vec3(.13,.105,.092)*smoothstep(.47,.75,scuff)*tape;
	}
	ALBEDO = albedo+edge*vec3(.033,.046,.059)+piping*vec3(.38,.48,.51);
	ROUGHNESS = clamp((trousers ? .48 : .19)+shell*.33+wrinkle*.13-.21*bead,.18,.86);
	SPECULAR = trousers ? .26 : .51;
	EMISSION = vec3(.24,.36,.39)*piping;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = bump_dd(VERTEX,n,.00064*fold+.0011*wrinkle+close*.00042*yarn+.00032*bead,1.);
}
