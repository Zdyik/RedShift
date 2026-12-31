shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/air_field.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://worlds/jing/trees/branch_cut.gdshaderinc"
uniform bool photo = false;
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D old_bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D old_bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sprays : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec4 ink;

void vertex() {
	ink = CUSTOM0;
	p = VERTEX;
	if (all(lessThan(abs(UV2-vec2(128.)),vec2(40.)))) {
		vec3 hook=vec3(UV2.x-128.,UV.x,UV2.y-128.);
		float drop=max(.35,UV.x-UV.y);
		float length_m=drop*length(MODEL_MATRIX[1].xyz);
		float thread=max(0.,UV.y-p.y-(photo?.299:.251));
		vec2 xz=(MODEL_MATRIX*vec4(hook,1.)).xz;
		vec3 flow=air_wind(xz,TIME-.26*sqrt(length_m),0.);
		vec3 push=transpose(MODEL_NORMAL_MATRIX)*vec3(flow.x,0.,flow.y);
		vec3 axis=normalize(vec3(-push.z,0.,push.x));
		float phase=dot(hook,vec3(2.19,.38,3.41));
		float beat=TIME*sqrt(9.81/length_m)+phase;
		float angle=.069*length(flow.xy)+(.025+.037*flow.z)*sin(beat);
		float c=cos(angle), s=sin(angle);
		vec3 arm=p-hook;
		VERTEX=hook+arm*c+cross(axis,arm)*s+axis*dot(axis,arm)*(1.-c);
		NORMAL=NORMAL*c+cross(axis,NORMAL)*s+axis*dot(axis,NORMAL)*(1.-c);
		float tail=sin(TIME*4.13+phase-thread*3.27);
		VERTEX+=push*thread*(.154+.128*tail);
		VERTEX.y+=thread*.022*flow.z*tail*tail;
		// Rebuild a metric timber chart in the unswung frame.
		UV=vec2(p.x+.79*p.z,p.y);
	} else if (ink.w>.6) {
		float h = mod(ink.y*17.-TIME*.81,17.);
		vec3 flow=air_wind((MODEL_MATRIX*vec4(p,1.)).xz,TIME,0.);
		VERTEX.y += h;
		vec2 drift=flow.xy*(17.-h)*.31;
		VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(drift.x,0.,drift.y);
		VERTEX.xz+=vec2(1.65*sin(h+p.z*.26),sin(h*.63+p.x*.24));
	} else if (ink.w>.11 && ink.w<.24) {
		float tip = photo ? UV2.x : 1.;
		vec3 flow=air_wind((MODEL_MATRIX*vec4(p,1.)).xz,TIME-.26*tip,0.);
		vec2 bend=flow.xy*(.144+.073*sin(p.y*1.6+TIME*2.4))*tip;
		VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(bend.x,0.,bend.y);
		if(photo && ink.w>.17)VERTEX+=NORMAL*UV.y*.013*sin(p.y*2.3+TIME*5.7)*flow.z;
	}
}
void fragment() {
	vec3 paint = pow(COLOR.rgb,vec3(2.2));
	vec2 st = vec2(p.x+p.z*.79,p.y);
	float cavity = 1.;
	if(photo && ink.w>.29 && ink.w<.4) {
		vec2 uv = UV+vec2(.06*sin(UV.y*2.3+p.x*.54),0.);
		vec3 wood = texture(bark,uv).rgb;
		// Cambium follows the branch rather than slicing horizontal limbs
		// into bands in world space. The coarse wrinkle stays seam-safe.
		vec2 curl = vec2(sin(UV.x*TAU),cos(UV.x*TAU));
		float ridge=.57*vnoise3(p*.54+vec3(curl,0.)*.71)+.43*vnoise3(p*2.62+vec3(curl*3.,.0));
		vec2 knot_uv=uv*vec2(1.,.71)+vec2(.16,.71)+vec2(.04,.063)*ridge;
		float knots = smoothstep(.06,.9,ridge)*.69+.11;
		wood = mix(wood,texture(old_bark,knot_uv).rgb*1.38,knots);
		float damp = 1.-smoothstep(.07,3.6,p.y+1.69*ridge);
		float moss = smoothstep(.45,.76,damp*.54+ridge*.51+.15*vnoise3(p*12.));
		vec3 crust = texture(grain,p.xz*.73+p.y*.34).rgb;
		paint = mix(wood*(1.05+.31*ridge)+paint*.19,crust*vec3(.38,.56,.21),moss);
		float reach = 1.-smoothstep(12.,39.,-VERTEX.z);
		vec3 scale = texture(bark,uv*vec2(3.42,1.91)+.38).rgb;
		float flake = smoothstep(.051,.16,scale.g+.31*wood.r);
		paint *= mix(1.,.91+.61*flake,reach);
		paint += vec3(.084,.083,.053)*reach*flake*(.39+.59*moss);
		cavity = (.78+.22*ridge)*mix(.78,1.,smoothstep(.03,.48,p.y));
		NORMAL = relief_normal(VERTEX,NORMAL,uv,texture(bark_n,uv).rg,1.-knots*.84);
		NORMAL = relief_normal(VERTEX,NORMAL,knot_uv,texture(old_bark_n,knot_uv).rg,knots*1.09);
		if (reach>.01) {
			vec2 fine = uv*vec2(3.42,1.91)+.38;
			NORMAL = relief_normal(VERTEX,NORMAL,fine,texture(bark_n,fine).rg,.46*reach);
		}
	} else if(photo && ink.w>.11 && ink.w<.14) {
		vec4 mask=texture(sprays,UV);
		if(mask.a<bough_cut(textureQueryLod(sprays,UV).x,UV)) discard;
		vec3 leaf=mask.rgb/max(.01,mask.a);
		float exposure=clamp(.81*leaf.r+.28*leaf.g,.09,1.);
		float petal=smoothstep(.12,.69,UV2.x*.49+UV2.y*.32+leaf.b*.19);
		paint=mix(vec3(.103,.091,.052),paint,petal)*(.37+1.24*exposure);
		paint=mix(paint,vec3(.087,.042,.032),1.-smoothstep(.12,.36,exposure));
		cavity=.49+.51*exposure;
		BACKLIGHT=paint*vec3(.42,.28,.24);
	} else if(photo && ((ink.w>.17 && ink.w<.19) || (ink.w>.27 && ink.w<.29) || ink.w>.6)) {
		float vein=.89+.08*cos(21.*UV.x+UV.y*5.);
		paint*=mix(vec3(.63,.35,.33),vec3(1.,.98,.91),UV.y)*vein;
		BACKLIGHT=paint*vec3(.75,.48,.36);
	} else if(ink.w>.29 && ink.w<.4) {
		paint *= .53+texture(grain,st*vec2(.71,.091)).rgb*1.85;
		paint *= .84+.16*sin(st.x*16.+sin(p.y*.8+st.x)*1.7);
	} else if (ink.w>.11 && ink.w<.19) {
		paint *= .54+texture(grain,st*vec2(.37,.29)).r*1.81;
		paint += vec3(.19,.066,.074)*pow(1.-abs(dot(NORMAL,VIEW)),2.);
	}
	if (photo && ink.w<.1 && ink.y<.1) paint *= .54+texture(bark,UV*.91).g*3.1;
	AO = cavity;
	ALBEDO = paint;
	ROUGHNESS = ink.x;
	METALLIC = ink.w>.6 ? 0. : ink.y;
	if (photo && ink.w>.42 && ink.w<.45) {
		float oxide = smoothstep(.46,.71,.68*vnoise3(p*4.8)+.32*vnoise3(p*24.));
		float lip = smoothstep(.071,.102,abs(UV.y));
		ALBEDO = mix(paint*(.62+.39*lip+.43*vnoise3(p*41.)),vec3(.057,.112,.088),oxide*.86);
		METALLIC = mix(.71,.16,oxide);
		ROUGHNESS = .53+.21*oxide-.17*lip;
	}
	EMISSION = paint * ink.z * (photo ? 2. : 12.);
}
