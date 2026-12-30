shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"

uniform int piece;
uniform sampler2D sawn : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sawn_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_arm : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 plane;
varying flat float cut;
varying flat float half_length;
varying flat float offset;

float footprint(vec2 point, vec2 half_size) {
	vec2 d = abs(point)-half_size;
	return length(max(d,vec2(0.)))+min(max(d.x,d.y),0.);
}

void vertex() {
	half_length = .5*length(MODEL_MATRIX[0].xyz);
	p = VERTEX;
	p.x *= half_length*2.;
	plane = NORMAL;
	cut = INSTANCE_CUSTOM.z;
	offset = (COLOR.a-.5)*.072;
}

void fragment() {
	vec3 face = abs(plane);
	float detail = 1.-smoothstep(12.,36.,length(VERTEX));
	vec3 normal = NORMAL;
	vec3 colour;
	float metal = 0.;
	float roughness;
	float cavity = 0.;
	if(piece==0){
		// Stay within one sawn board. Both the pressure mark and the
		// plate follow the rail, even on a slightly misaligned sleeper.
		float along = face.z>.7 ? p.x : p.z;
		float across = face.y>.7 ? p.x : p.y-.078;
		vec2 uv = vec2(along*.347+cut,across*.255+(floor(cut*13.)+.5)/13.);
		vec3 timber = texture(sawn,uv).rgb;
		float fibre = clamp(timber.r*4.2,.0,1.);
		normal = relief_normal(VERTEX,normal,uv,texture(sawn_n,uv).rg,.93*detail);
		colour = COLOR.rgb*(.41+timber*vec3(3.7,4.7,5.7));
		float rail = abs(p.z+offset)-.77;
		float plate = footprint(vec2(p.x,rail),vec2(.088,.1655));
		float gap = max(.0,plate+.003*(fibre-.5));
		float top = smoothstep(.113,.131,p.y);
		float imprint = top*(.61*exp(-gap*106.)+.39*exp(-gap*24.));
		float flange = top*(1.-smoothstep(.06,.139,abs(rail)));
		float base = 1.-smoothstep(.021,.082+.015*fibre,p.y);
		// Iron oxide travels into the grain at the plate. The bottom
		// edge absorbs water and scattered mineral dirt from the bed.
		float stain = (1.-smoothstep(.003,.046+.074*fibre,gap))*top;
		colour = mix(colour,vec3(.103,.033,.011)*(.62+fibre),stain*.48*detail);
		colour *= 1.-.29*base-.28*imprint;
		cavity = max(.43*base,.53*imprint+.12*flange);
		roughness = .81-.13*fibre-.12*base-.14*imprint;
	} else {
		vec2 uv = local_chart(p,plane)*vec2(1.72,2.06)+vec2(cut,cut*4.19);
		vec3 rust = texture(flaking,uv).rgb;
		vec2 arm = texture(flaking_arm,uv).rg;
		float oxide = smoothstep(.01,.21,rust.r-rust.g);
		float polish = 0.;
		float seam = 0.;
		float bevel = 0.;
		if(piece==1){
			// The wheel runs only on the crown. The underside of the
			// rolled head and the inside corner of the foot see less sky.
			polish = smoothstep(.232,.239,p.y)*smoothstep(.3,.96,plane.y);
			float web = 1.-smoothstep(.011,.026,abs(p.z));
			float toe = 1.-smoothstep(.144,.159,p.y);
			float end = half_length-abs(p.x);
			float joint = 1.-smoothstep(.282,.32,end);
			seam = max(joint*(1.-polish),toe*.86);
			cavity = web*(.26+.23*exp(-abs(p.y-.202)*118.));
			cavity = max(cavity,.24*toe+.27*joint*(1.-polish));
			cavity = max(cavity,.37*(1.-smoothstep(.0,.003,end)));
		} else if(piece==2){
			float z = abs(p.z);
			float clamp_edge = footprint(vec2(p.x,z-.117),vec2(.026,.0375));
			float washer = length(vec2(p.x,z-.117))-.022;
			float base = 1.-smoothstep(.13,.141,p.y);
			float foot = 1.-smoothstep(.073,.108,z);
			float pad = (1.-smoothstep(.142,.146,p.y))*max(foot,exp(-max(.0,clamp_edge)*94.));
			float cap = (1.-smoothstep(.161,.165,p.y))*exp(-max(.0,washer)*240.);
			cavity = .49*max(base,max(cap,pad));
			seam = max(foot*.74,cavity);
			bevel = smoothstep(.169,.18,p.y);
		} else {
			float x = abs(p.x);
			float seat = length(vec2(min(abs(x-.206),abs(x-.071)),p.y-.185))-.018;
			float web = 1.-smoothstep(.012,.032,abs(p.z));
			cavity = max(.51*web,.42*(1.-smoothstep(.0,.012,seat))*(1.-smoothstep(.032,.037,abs(p.z))));
			seam = max(cavity,.76*smoothstep(.012,.023,abs(p.y-.185)));
			bevel = smoothstep(.04,.049,abs(p.z));
		}
		float corrosion = clamp(.12+.57*oxide+.23*seam-.23*bevel,.0,1.)*(1.-polish);
		colour = mix(vec3(.069,.073,.079),vec3(.135,.054,.021)*(.57+rust.r),corrosion);
		colour = mix(colour,vec3(.39,.39,.37)*(.89+.24*arm.r),polish);
		colour *= (.86+.23*arm.r)*(1.-.23*seam);
		metal = mix(.64-.52*corrosion,.87,polish);
		roughness = mix(.36+.21*arm.g+.23*corrosion,.245+.074*arm.g,polish);
		normal = relief_normal(VERTEX,normal,uv,texture(flaking_n,uv).rg,detail*(.14+.58*corrosion-.125*polish));
		cavity = max(cavity,(1.-arm.r)*.38);
	}
	cavity *= detail;
	NORMAL = normal;
	ALBEDO = colour;
	METALLIC = metal;
	ROUGHNESS = filtered_roughness(roughness,normal);
	SPECULAR = .44*(1.-.34*cavity);
	AO = 1.-cavity*(1.-.48*max(colour.r,colour.g));
	AO_LIGHT_AFFECT = .12;
}
