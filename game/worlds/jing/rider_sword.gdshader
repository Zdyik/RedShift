shader_type spatial;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec2 flight = vec2(0.0);
varying vec3 pigment;
varying flat vec4 finish;
varying vec3 local_pos;

void vertex() {
	pigment = pow(COLOR.rgb,vec3(2.2));
	finish = CUSTOM0;
	local_pos = VERTEX;
}

void fragment() {
	// All finishes are object-locked, including the grain on the lower face.
	int kind = int(floor(finish.w*32.+.5));
	vec3 p = local_pos;
	vec2 plate = p.xz + p.y * vec2(.51,.32);
	float wear = texture(wear_map,plate*1.74).r;
	float mottling = vnoise3(p*43.0);
	float fine = 1.0 - smoothstep(.0014,.0045,length(fwidth(p)));
	float grain = (vnoise3(p*327.0)-.5)*fine;
	float scar = wear - .5;
	vec3 base = pigment;
	float rough = finish.r;
	float relief = 0.;
	vec3 glow = vec3(0.);
	if (kind <= 1) {
		// Ground along the blade. Filter the fine scratches at riding distance.
		float streaks = texture(wear_map,plate*vec2(4.4,.28)).r - .5;
		float folds = vnoise2(plate*vec2(134.,8.)+mottling*.75)-.5;
		base *= 1.0+streaks*.33+folds*.12+scar*.1;
		rough += streaks*.23+folds*.085+scar*.05;
		relief = (streaks*.032 + folds*.02)*fine;
		if (kind == 1) {
			float flash = p.z + 3.1 - mod(flight.y*2.9,5.0);
			float moving = exp(-flash*flash*8.0)*flight.x;
			glow = vec3(.60,.78,1.) * (.042+.083*flight.x+.46*moving);
		}
	} else if (kind <= 3) {
		float oxide = smoothstep(.47,.88,mottling + grain*.38 + scar*.42);
		base *= 1.0 + scar*.41 + grain*.32;
		base = mix(base,vec3(.028,.061,.053),oxide*(kind==2 ? .48 : .13));
		rough += oxide*.12 + grain*.14 + scar*.24;
		relief = (scar*.125 + grain*.083);
	} else if (kind == 4) {
		float stone = fbm3(p*vec3(38.,22.,21.) + mottling, 3);
		base *= .38+stone*1.46;
		base += vec3(.126,.144,.118)*smoothstep(.56,.81,stone+grain*.22);
		CLEARCOAT = .42;
		CLEARCOAT_ROUGHNESS = .14;
		glow = base * (.34 + .38*flight.x);
	} else {
		float pore = grain*.17 + scar*.2;
		base *= 1.0 + pore*2.8;
		rough += pore;
		relief = pore;
	}
	NORMAL = bump_dd(VERTEX,NORMAL,relief,.00066);
	ALBEDO = base;
	ROUGHNESS = clamp(rough,.136,.89);
	METALLIC = finish.g;
	EMISSION = glow;
}
