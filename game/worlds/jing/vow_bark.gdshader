shader_type spatial;
render_mode cull_disabled;
// Separate opaque, immobile bark from the two-sided flower cutouts so
// the trunk can use the ordinary depth and directional shadow passes.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D old_bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D old_bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying float sunward;

void vertex(){
	p=VERTEX;
	sunward=NORMAL.y;
}

void fragment(){
	vec2 uv = UV+vec2(.15*sin(UV.y*2.3+p.x*.54),0.);
	vec3 wood = texture(bark,uv).rgb;
	// Cambium follows the branch rather than slicing horizontal limbs
	// into bands in world space. The coarse wrinkle stays seam-safe.
	vec2 curl = vec2(sin(UV.x*TAU),cos(UV.x*TAU));
	float ridge=.57*vnoise3(p*.54+vec3(curl,0.)*.71)+.43*vnoise3(p*2.62+vec3(curl*3.,.0));
	vec2 knot_uv=uv*vec2(1.,.71)+vec2(.16,.71)+vec2(.04,.063)*ridge;
	float knots = smoothstep(.06,.75,ridge)*.58+.34;
	wood = mix(wood,texture(old_bark,knot_uv).rgb,knots);
	float damp = 1.-smoothstep(.37,3.74,p.y+.59*ridge);
	float moss = smoothstep(.46,.76,damp*.42+ridge*.37+.21*vnoise3(p*12.)+.16*sunward);
	vec3 crust = texture(grain,p.xz*.73+p.y*.34).rgb;
	vec3 paint = mix(wood*vec3(1.04,.84,.65)*(.71+.59*ridge),crust*vec3(.59,.81,.262),moss);
	float reach = 1.-smoothstep(12.,39.,-VERTEX.z);
	vec3 scale = texture(bark,uv*vec2(3.42,1.91)+.38).rgb;
	float flake = smoothstep(.051,.16,scale.g+.31*wood.r);
	// The shoulder of a furrow catches the grazing sun. Maintain the
	// width of the crack until its pitch drops below a screen pixel.
	float phase=uv.x*TAU*6.+2.7*sin(3.*uv.y+p.x)+6.1*ridge;
	phase+=1.27*sin(uv.x*TAU*2.+p.y)+1.67*sin(uv.x*TAU*3.-p.x);
	float crease=pow(.5+.5*cos(phase),4.)*(1.-smoothstep(.61,3.,fwidth(phase)));
	crease*=smoothstep(.22,.84,1.26*ridge+wood.g-1.01*scale.g);
	paint*=1.-.32*crease;
	paint *= mix(1.,.76+.63*flake,reach);
	paint += vec3(.061,.054,.026)*reach*smoothstep(.27,.58,scale.g)*(.21+.68*moss);
	AO = (.66+.34*ridge)*mix(.49,1.,smoothstep(.04,.53,p.y));
	NORMAL = relief_normal(VERTEX,NORMAL,uv,texture(bark_n,uv).rg,1.-knots*.84);
	NORMAL = relief_normal(VERTEX,NORMAL,knot_uv,texture(old_bark_n,knot_uv).rg,knots*1.09);
	if (reach>.01) {
		vec2 fine = uv*vec2(3.42,1.91)+.38;
		NORMAL = relief_normal(VERTEX,NORMAL,fine,texture(bark_n,fine).rg,.46*reach);
		NORMAL = bump_dd(VERTEX,NORMAL,.014*wood.g-.009*crease,reach);
	}
	ALBEDO=paint;
	ROUGHNESS=filtered_roughness(.74+.16*moss+.055*(ridge-.5),NORMAL);
}
