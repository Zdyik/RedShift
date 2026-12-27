shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D sprays : filter_linear_mipmap, repeat_disable;
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D pine_bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D needles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D needles_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D needles_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D leaflet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaflet_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaflet_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D single : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D single_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D single_n : hint_normal, filter_linear_mipmap, repeat_disable;
varying vec3 pigment;
varying vec3 local_p;
varying vec3 local_n;
varying vec3 canopy_n;

void vertex(){
	local_p = VERTEX;
	local_n = NORMAL;
	// Basis and position phase are invariant under every 512 m rebase.
	float hue = hash12(MODEL_MATRIX[0].xz * 19.32);
	// Follow the local grade at the buttress tips without distorting the
	// central profile, the projected trunk collision or non-tree meshes.
	if (INSTANCE_CUSTOM.w > .99 && UV2.x < .1 && VERTEX.y < .79) {
		float offset = dot((MODEL_MATRIX*vec4(VERTEX,0.)).xz, INSTANCE_CUSTOM.xy);
		float root = (1.-smoothstep(.13,.79,VERTEX.y))*smoothstep(.07,.41,length(VERTEX.xz));
		VERTEX.y += clamp(offset/max(.01,length(MODEL_MATRIX[1].xyz)),-1.21,1.21)*root;
	}
	pigment = pow(COLOR.rgb, vec3(2.2)) * mix(vec3(.77,.86,.93),vec3(1.18,1.07,.86),hue);
	// Bend each leader with its attached branches. Keep the base still,
	// including the collision height, and never bend the rock instances.
	if (UV2.x < 1.5 || UV2.x > 2.5) {
		float t = smoothstep(1.45,8.5,VERTEX.y);
		VERTEX.xz += (vec2(hue,hash11(hue*36.2))-.5)*t*1.63;
	}
	if (UV2.y > 0.) {
		vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
		float gust = .54 + .34*sin(.92*TIME + dot(p.xz, vec2(8.,12.)*TAU/512.));
		float breeze = sin(2.38*TIME + dot(p.xz, vec2(67.,37.)*TAU/512.)) + .32*sin(4.67*TIME + .87*p.y + p.z*TAU*84./512.);
		vec3 wind = vec3(.064*breeze,.018*sin(3.*TIME+p.z*TAU*84./512.),.052*breeze);
		// World-space gusts pass across neighbouring, rotated specimens.
		VERTEX += UV2.y * gust * (transpose(MODEL_NORMAL_MATRIX)*wind);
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
	if (UV2.x > 9.5) {
		float mask = texture(single_a,UV,-.28).r;
		if (mask < .41) discard;
		vec3 leaf = texture(single,UV).rgb;
		float tone = dot(leaf,vec3(.29,.63,.08));
		c = mix(c * clamp(.49+tone*4.6,.38,1.89),leaf,.14);
		n = relief_normal(VERTEX,n,UV,texture(single_n,UV).rg,.61);
		if (UV2.x>10.5) {
			float s=abs(UV2.x-12.);
			float rib=1.-smoothstep(.008,.047+fwidth(s)*.27,s);
			float strand=sin(75.*s+UV.y*8.)*sin(27.*s-UV.y*6.);
			float closeup=1.-smoothstep(1.85,6.7,d);
			c*=1.+(.28*rib+.085*strand+.16*s)*closeup;
			c+=vec3(.027,.031,.008)*rib*closeup;
		}
		rough = filtered_roughness(.58,n);
		trans = mix(.44,.79,smoothstep(.035,.176,tone));
		cavity = .9;
	} else if (UV2.x > 8.5) {
		c *= mix(.58,1.24,UV.y);
		rough = .58;
		trans = .47;
		cavity = .86;
	} else if (UV2.x > 7.5) {
		c = mix(vec3(.41,.159,.058),pigment,smoothstep(0.,.7,UV.y));
		trans = .68;
		rough = .69;
	} else if (UV2.x > 6.5) {
		float r = length(UV);
		float rings = .64+.21*sin(62.*r+vnoise2(UV*5.)*4.);
		c = mix(vec3(.27,.172,.089)*rings,pigment,smoothstep(.68,1.,r));
		cavity = .76+.22*r;
	} else if (UV2.x > 5.5) {
		c = texture(needles,UV).rgb;
		n = relief_normal(VERTEX,n,UV,texture(needles_n,UV).rg,.79);
		rough = .74;
	} else if (UV2.x > 3.5) {
		bool pine = UV2.x < 4.5;
		float mask = pine ? texture(needles_a,UV,-.34).r : texture(leaflet_a,UV,-.27).r;
		// Leave individual needles readable when passing through a bough.
		// Suppress sub-texel cutouts before they fill the lens.
		float threshold = mix(.46,pine?.235:.31,smoothstep(8.,49.,d));
		if (pine) threshold += .68*(1.-smoothstep(.09,.54,d)) + .16*(1.-smoothstep(.28,1.4,d));
		if (mask < threshold) discard;
		vec3 scan = pine ? texture(needles,UV).rgb : texture(leaflet,UV).rgb;
		vec2 xy = pine ? texture(needles_n,UV).rg : texture(leaflet_n,UV).rg;
		float value = dot(scan,vec3(.28,.65,.07));
		float shoot = smoothstep(.045,.21,value);
		c = mix(c*clamp(.33+value*(pine?9.5:8.4),.35,2.02),scan,pine?.53:.22);
		n = relief_normal(VERTEX,n,UV,xy,.79*(1.-smoothstep(9.,43.,d)));
		rough = filtered_roughness(pine?.63:.53,n);
		cavity = .77+.21*min(UV2.y,1.);
		// The wood between leaflets should not glow in backlight.
		float green = smoothstep(-.014,.022,scan.g-scan.r);
		trans = (pine?.56:.72)*mix(.24,1.,green)*(.79+.35*shoot);
	} else if (UV2.x > 2.5) {
		// Preserve the photographed-scale holes between twigs. Lower the cut
		// threshold as coverage averages out instead of replacing the tuft.
		vec2 g = fwidth(UV);
		float coarse = smoothstep(.006,.13,max(g.x,g.y));
		vec4 ink = texture(sprays, UV*vec2(.25,.5), -.55);
		vec2 edge = abs(fract(UV)-.5)*2.;
		float trim = smoothstep(.76,.98,max(edge.x,edge.y));
		bool conifer = UV.x<1. && UV.y<1.;
		if (ink.a < mix(.435,conifer?.163:.205,coarse)+.32*trim*coarse) discard;
		vec3 detail = ink.rgb/max(.01,ink.a);
		float luma = clamp(detail.r,0.,1.);
		float wood = clamp(detail.g,0.,1.);
		float facing = .5+.5*dot(n,VIEW);
		cavity = mix(.57,.99,luma);
		c *= mix(.39,1.37,luma)*vec3(.91+luma*.15,1.,1.07-.16*luma);
		c = mix(c,vec3(.049,.029,.015),wood);
		c = mix(c,vec3(.47,.25,.061),detail.b*.82);
		if (conifer) {
			// Keep the same pigment at the transition to the larger
			// branch sprays used by the middle and distant meshes.
			c *= mix(vec3(.94,.98,1.04),vec3(1.28,1.17,.96),luma);
			cavity = mix(.72,1.,luma);
		}
		// Scatter light through thin laminae while leaving twigs opaque.
		trans = (1.-wood) * (.33+.25*luma) * (1.1-.36*facing);
		if (UV.x>=1. && UV.x<2. && UV.y<1.) {
			// Pull sunlit maple tufts away from a uniform orange cutout.
			c *= mix(vec3(.57,.69,.52),vec3(1.02,.93,.83),luma);
			trans *= .77;
		}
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
		// Wax, hairline fibre bundles and worn sheaths at the culm nodes.
		float stripe = vnoise2(UV*vec2(75.,.79));
		float grain = vnoise2(UV*vec2(338.,4.7));
		float depth = vnoise3(local_p*vec3(9.,1.72,9.));
		float ring = abs(fract(UV.y*2.14+stripe*.018)-.5);
		float wax = smoothstep(.28,.85,depth+.26*stripe);
		float sheath = smoothstep(.405,.468,ring)*(1.-smoothstep(.484,.5,ring));
		c *= (.46+.39*stripe+.37*grain+.21*depth)*(1.-.41*smoothstep(.36,.46,ring));
		c = mix(c,c*vec3(1.53,1.22,.72),sheath);
		c += vec3(.032,.039,.026)*wax;
		float fine = 1.-smoothstep(2.1,11.,d);
		n = bump_dd(VERTEX,n,.00067*grain+.00131*stripe+.004*sheath,.59*fine);
		rough = .63-.22*wax+.18*sheath;
	} else if (UV2.x < -.5 && d < 126.) {
		vec2 uv = UV+vec2(hash12(MODEL_MATRIX[0].xz*24.),.37);
		vec2 arm = texture(pine_arm,uv).rg;
		vec3 skin = texture(pine_bark,uv).rgb;
		float crown = smoothstep(.1,4.,local_p.y);
		float lichen = smoothstep(.42,.86,vnoise3(local_p*3.)+.22*local_n.x-.1*crown);
		vec3 pine = skin*mix(vec3(1.39,1.11,.93),vec3(1.74,1.26,1.12),crown);
		pine = mix(pine,pine*vec3(.47,.77,.53),lichen*.78);
		c = mix(c,pine,1.-smoothstep(55.,126.,d));
		cavity = (.67+.33*arm.r)*mix(.68,1.,smoothstep(-.1,.52,local_p.y));
		n = relief_normal(VERTEX,n,uv,texture(pine_n,uv).rg,1.28);
		rough = filtered_roughness(clamp(arm.g,.48,.96),n);
	} else if (d < 126.) {
		vec2 uv = UV * vec2(1.,.83);
		float response = 1.-smoothstep(48.,126.,d);
		vec3 pigment_scan = texture(bark,uv).rgb;
		float grain = dot(pigment_scan,vec3(.3,.61,.09));
		float scale = clamp(grain*8.7+.19,.23,2.6);
		c = mix(c,c*scale*.73+pigment_scan*.41,response);
		// Greyer, bleached outer bark gives way to the warmer live bark
		// in cracks. Thin twigs retain their silhouette against the sky.
		float peeling = smoothstep(.048,.16,grain)*smoothstep(.28,2.67,local_p.y);
		c += vec3(.032,.031,.029)*response*peeling;
		float soil = 1.-smoothstep(.04,.76,local_p.y + .61*grain);
		c = mix(c,vec3(.019,.029,.012)*(.42+scale*.37),soil*.58);
		float lichen = smoothstep(.51,.73,vnoise3(local_p*2.6)+.16*local_n.x-.049*local_p.y);
		c = mix(c,vec3(.067,.082,.038)*(.27+.58*scale),lichen*response);
		cavity = 1.-.42*soil;
		// Moist crevices hold moss. Exposed ridges carry a paler, patchy
		// lichen crust which also reads on the shaded half of a trunk.
		if (d<25.) {
			float fade = 1.-smoothstep(11.,25.,d);
			vec2 scab = uv*vec2(2.76,1.62)+vec2(.165,.43);
			float bark_flake = texture(bark,scab).r;
			vec3 crust = texture(stone,scab*.41).rgb;
			float ridges = smoothstep(.061,.18,bark_flake+.22*grain);
			float dry = smoothstep(.15,.26,.48*crust.g+.089*lichen+.31*grain+.14*bark_flake);
			c *= mix(1.,1.+.36*ridges,fade);
			c = mix(c,crust*vec3(.68,.72,.52),dry*fade*.61);
			float scale_edge = smoothstep(.045,.158,bark_flake+.23*crust.r);
			c += vec3(.096,.083,.054)*fade*scale_edge*(.43+.57*lichen);
		}
		n = relief_normal(VERTEX,n,uv,texture(bark_n,uv).rg,.97*response);
		rough = filtered_roughness(mix(.84,texture(bark_r,uv).r,response),n);
	}
	if ((UV2.x>2.5 && UV2.x<5.5) || UV2.x>8.5) {
		float centre = smoothstep(.26,2.28,length(local_p.xz));
		float inside = mix(.65,1.,centre);
		float buds = clamp(UV2.y,0.,1.);
		float shade = mix(inside,.98,buds*.65);
		cavity *= shade;
		c *= .54+.46*shade;
		trans *= .57+.47*buds;
		if (local_p.y>1.45) {
			// Exposed shoot tips have thinner tissue and a warmer, brighter
			// underside. Shade remains driven by light and real shadow maps.
			float tips = smoothstep(.17,.95,buds)*smoothstep(1.45,3.,local_p.y);
			c *= vec3(1.)+vec3(.27,.22,.115)*tips;
			trans *= 1.+.24*tips;
		}
	}
	NORMAL = n;
	ALBEDO = c;
	AO = cavity;
	AO_LIGHT_AFFECT = .27;
	SPECULAR = .18;
	ROUGHNESS = rough;
	BACKLIGHT = c*trans*vec3(1.15,1.,.63);
}
