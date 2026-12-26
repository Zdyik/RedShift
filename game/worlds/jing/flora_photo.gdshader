shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D sprays : filter_linear_mipmap, repeat_disable;
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D needles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D needles_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D needles_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D leaflet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaflet_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D leaflet_n : hint_normal, filter_linear_mipmap, repeat_disable;
varying vec3 pigment;
varying vec3 local_p;
varying vec3 local_n;
varying vec3 canopy_n;

void vertex(){
	local_p = VERTEX;
	local_n = NORMAL;
	// Basis and position phase are invariant under every 512 m rebase.
	float hue = hash12(MODEL_MATRIX[0].xz * 19.32);
	pigment = pow(COLOR.rgb, vec3(2.2)) * mix(vec3(.77,.86,.93),vec3(1.18,1.07,.86),hue);
	if (UV2.y > 0.) {
		vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
		float gust = .54 + .34*sin(.92*TIME + dot(p.xz, vec2(8.,12.)*TAU/512.));
		float breeze = sin(2.38*TIME + dot(p.xz, vec2(67.,37.)*TAU/512.)) + .32*sin(4.67*TIME + .87*p.y + p.z*TAU*84./512.);
		VERTEX += UV2.y * gust * vec3(.064*breeze, .018*sin(3.*TIME+p.z*TAU*84./512.), .052*breeze);
	}
	canopy_n = MODELVIEW_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 c = pigment;
	float d = length(VERTEX);
	float trans = 0.;
	float rough = .81;
	float cavity = 1.;
	vec3 n = normalize(canopy_n);
	if (UV2.x > 3.5) {
		bool pine = UV2.x < 4.5;
		float mask = pine ? texture(needles_a,UV,-.27).r : texture(leaflet_a,UV,-.27).r;
		if (mask < mix(.49,.32,smoothstep(11.,67.,d))) discard;
		vec3 scan = pine ? texture(needles,UV).rgb : texture(leaflet,UV).rgb;
		vec2 xy = pine ? texture(needles_n,UV).rg : texture(leaflet_n,UV).rg;
		float value = dot(scan,vec3(.28,.65,.07));
		c = mix(c*clamp(.27+value*(pine?10.8:8.4),.31,2.15),scan,pine?.47:.26);
		n = relief_normal(VERTEX,n,UV,xy,.62*(1.-smoothstep(9.,43.,d)));
		rough = filtered_roughness(pine?.61:.47,n);
		cavity = .77+.21*UV2.y;
		trans = pine?.31:.55;
	} else if (UV2.x > 2.5) {
		// Preserve the photographed-scale holes between twigs. Lower the cut
		// threshold as coverage averages out instead of replacing the tuft.
		vec2 g = fwidth(UV);
		float coarse = smoothstep(.006,.13,max(g.x,g.y));
		vec4 ink = texture(sprays, UV*vec2(.25,.5), -.55);
		vec2 edge = abs(fract(UV)-.5)*2.;
		float trim = smoothstep(.76,.98,max(edge.x,edge.y));
		if (ink.a < mix(.435,.205,coarse)+.32*trim*coarse) discard;
		vec3 detail = ink.rgb/max(.01,ink.a);
		float luma = clamp(detail.r,0.,1.);
		float wood = clamp(detail.g,0.,1.);
		float facing = .5+.5*dot(n,VIEW);
		cavity = mix(.57,.99,luma);
		c *= mix(.39,1.37,luma)*vec3(.91+luma*.15,1.,1.07-.16*luma);
		c = mix(c,vec3(.049,.029,.015),wood);
		c = mix(c,vec3(.47,.25,.061),detail.b*.82);
		// Scatter light through thin laminae while leaving twigs opaque.
		trans = (1.-wood) * (.33+.25*luma) * (1.1-.36*facing);
		rough = mix(.63,.82,wood);
		vec3 plane = normalize(cross(dFdy(VERTEX),dFdx(VERTEX)));
		n = normalize(n+plane*sign(dot(plane,n))*(.11+.17*luma));
	} else if (UV2.x > 1.5) {
		if (d < 178.) {
			vec2 uv = local_chart(local_p,local_n)*.59;
			float scale = 1.-smoothstep(63.,174.,d);
			vec3 rock = texture(stone,uv).rgb;
			vec3 mineral = c * (.44+rock*1.93);
			c = mix(c,mineral,scale);
			n = relief_normal(VERTEX,n,uv,texture(stone_n,uv).rg,.89*scale);
			float moss = smoothstep(.53,.99,local_n.y*.47+vnoise3(local_p*3.));
			c = mix(c,vec3(.043,.059,.021),moss*scale*.64);
			cavity = mix(.5,1.,smoothstep(-.25,.95,local_p.y));
		}
	} else if (UV2.x > .5) {
		float ring = abs(fract(UV.y*2.14)-.5);
		c *= .64 + .28*smoothstep(.42,.49,ring) - .22*(1.-smoothstep(.01,.04,abs(ring-.407)));
		c *= .90+.24*vnoise2(UV*vec2(187.,1.3));
		rough = .54;
	} else if (d < 126.) {
		vec2 uv = UV * vec2(1.,.83);
		float response = 1.-smoothstep(48.,126.,d);
		vec3 pigment_scan = texture(bark,uv).rgb;
		float grain = dot(pigment_scan,vec3(.3,.61,.09));
		float scale = clamp(grain*8.7+.19,.23,2.6);
		c = mix(c,c*scale*.63+pigment_scan*.37,response);
		float soil = 1.-smoothstep(.04,.76,local_p.y + .61*grain);
		c = mix(c,vec3(.019,.029,.012)*(.42+scale*.37),soil*.58);
		float lichen = smoothstep(.51,.73,vnoise3(local_p*2.6)+.16*local_n.x-.049*local_p.y);
		c = mix(c,vec3(.067,.082,.038)*(.27+.58*scale),lichen*response);
		cavity = 1.-.42*soil;
		n = relief_normal(VERTEX,n,uv,texture(bark_n,uv).rg,.97*response);
		rough = filtered_roughness(mix(.84,texture(bark_r,uv).r,response),n);
	}
	NORMAL = n;
	ALBEDO = c;
	AO = cavity;
	AO_LIGHT_AFFECT = .27;
	SPECULAR = .18;
	ROUGHNESS = rough;
	BACKLIGHT = c*trans*vec3(1.15,1.,.63);
}
