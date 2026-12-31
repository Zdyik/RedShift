shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"

uniform sampler2D steel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oxide_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scratches : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 local;
varying vec3 n;
varying flat vec3 span;
varying flat float service;
varying flat float seed;
varying float above_water;

void vertex(){
	span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local = VERTEX*span;
	n = NORMAL;
	service = INSTANCE_CUSTOM.w;
	seed = INSTANCE_CUSTOM.z;
	above_water = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
}

void fragment(){
	// Factory coordinates for dressed blocks and rolled faces. Recentring
	// the survey grid never changes the surface or the drainage trails.
	vec2 chart = local_chart(local,n);
	vec2 p = chart+vec2(seed*4.2,seed*.97);
	float grain = texture(grime,p*1.47).r;
	float streak = texture(grime,p*vec2(2.7,.141)).r;
	float rain = mix(.52,.95,passing_mist(.026));
	float pitch = max(.0001,length(fwidth(p)));
	float detail = 1.-smoothstep(.012,.089,pitch);
	float wet = rain*smoothstep(.064,.31,grain*.6+streak);
	if (service<1.5 && service>.5) {
		float fall = span.y*.5 - local.y;
		float splash = 1.-smoothstep(.18,1.25+6.*streak,above_water);
		float bleed = 1.-smoothstep(.2,1.73+streak*8.4,fall);
		wet = max(wet*.58,max(splash,bleed*.92));
		vec2 blocks = vec2(p.x,fall)*.174;
		vec3 bed = texture(stone,blocks).rgb;
		float salt = smoothstep(.183,.32,grain+.62*streak)*(1.-smoothstep(.01,.34,abs(bleed-.41)));
		vec3 surface = COLOR.rgb*clamp(.25+bed*4.37,vec3(.29),vec3(1.83));
		surface *= clamp(1.12+grain*1.64-streak*1.33-.56*wet,.28,1.52);
		ALBEDO = mix(surface,vec3(.021,.029,.023),splash*.78)+salt*vec3(.083,.074,.063);
		NORMAL = relief_normal(VERTEX,NORMAL,blocks,texture(stone_n,blocks).rg,.98);
		ROUGHNESS = filtered_roughness(.79-.43*wet,NORMAL);
	} else {
		vec3 rust_tint = texture(rust,p*.72).rgb;
		vec3 mill = texture(steel,p*1.09).rgb;
		float edge = 0.;
		float pool = 0.;
		float wear = 0.;
		float recess = 0.;
		vec2 tex = p;
		float check = 0.;
		if (service>1.5 && service<2.5) {
			// Rolled tread sheets seat below two drainage rails. The lip
			// is rubbed smooth, with damp grit trapped along either side.
			float lip = span.z*.5-abs(local.z);
			float lane = 1.-smoothstep(.16,.58,abs(local.z)+.27*(grain-.18));
			float score = texture(scratches,p*vec2(.78,2.3)).r;
			wear = lane*(score*.78+.29);
			recess = 1.-smoothstep(.026,.153,lip);
			pool = smoothstep(.107,.264,texture(grime,p*.479).g+.067*lane);
			vec2 q = mat2(vec2(.707,.707),vec2(-.707,.707))*chart*12.;
			vec2 rib = abs(fract(q)-.5);
			float tread = min(max(rib.x,rib.y*4.),max(rib.x*4.,rib.y));
			check = (1.-smoothstep(.219,.321,tread))*(1.-smoothstep(.003,.029,pitch));
			vec2 flank = clamp((fract(q)-.5)*4.,vec2(-1.),vec2(1.));
			NORMAL = relief_normal(VERTEX,NORMAL,q,vec2(.5)+flank*vec2(.22,-.22),check);
		} else if (service>2.5 && service<3.5) {
			float cap = span.y*.5-abs(local.y);
			float joint = abs(fract(local.x*.5)*2.-1.);
			recess = .76*(1.-smoothstep(.051,.193,cap))+.45*(1.-smoothstep(.064,.204,joint));
			edge = 1.-smoothstep(.014,.067,cap);
		} else if (service>3.5) {
			vec2 rim = UV2-abs(UV);
			edge = 1.-smoothstep(.004,.039,min(rim.x,rim.y));
			recess = max(0.,-n.y)*.43;
		}
		// Narrow recesses under the tread edges are drainage slots.
		float slot = 1.-smoothstep(.012,.023,COLOR.g);
		float loss = smoothstep(.078,.348,rust_tint.r-rust_tint.b+.32*streak);
		float pit = loss*(.31+.34*streak+.19*recess);
		vec3 base = COLOR.rgb*clamp(.55+mill*1.58+grain*.91,vec3(.56),vec3(1.58));
		base = mix(base,rust_tint*vec3(.54,.43,.36),pit);
		base *= 1.-.27*wet-.41*recess;
		float rim_light = edge*(.33+grain)*(.34+.66*detail);
		base += vec3(.147,.152,.144)*(rim_light+.36*wear+.185*check);
		ALBEDO = mix(base,vec3(.006,.007,.007),slot);
		METALLIC = clamp(.59-.48*pit+.11*edge-.39*slot,.11,.79);
		NORMAL = relief_normal(VERTEX,NORMAL,tex*.72,texture(oxide_n,tex*.72).rg,(.31+.72*pit)*detail);
		ROUGHNESS = filtered_roughness(clamp(.45+.23*pit-.17*wet-.22*pool-.09*wear-.19*rim_light+.32*slot,.14,.84),NORMAL);
	}
}
