shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://worlds/jing/trees/branch_wind.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/grove_light.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/leaf_shadow.gdshaderinc"
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sprays : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sedge : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D sedge_cut : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D tufts : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D broad : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D broad_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D broad_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tips : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tips_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tips_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D fern : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fern_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fern_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D twig : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D twig_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D twig_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D needles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#include "root_visibility.gdshaderinc"
instance uniform bool rooted_patch = false;
varying vec3 pigment;
uniform bool canopy_skylight = true;
varying vec4 leaf_visibility;
varying vec3 tree;
varying vec3 soft;
varying flat float winter;
varying flat vec2 bark_offset;
varying flat vec3 eye_in_pass;

void vertex(){
	// VERTEX in the fragment stage uses the light's basis in shadow passes.
	// Keep the eye in that same basis for distance-dependent clipping.
	eye_in_pass = IN_SHADOW_PASS ? (VIEW_MATRIX*MAIN_CAM_INV_VIEW_MATRIX[3]).xyz : vec3(0.);
	tree = VERTEX;
	grove_anchor = MODEL_MATRIX[3].xyz;
	float foot_height = 5.;
	if(rooted_patch && UV2.x<.5 && tree.y<2.5){
		// Restore the actual height of the triangle in tree space. A
		// fixed world burial depth otherwise suspends larger root fans.
		float grade = dot(INSTANCE_CUSTOM.xy,tree.xz);
		if(UV2.y<-.5){
			float spread = smoothstep(.15,.48,length(tree.xz));
			VERTEX.y += grade + (INSTANCE_CUSTOM.z-.244)*spread;
		} else {
			VERTEX.y += grade*(1.-smoothstep(.13,1.17,tree.y));
		}
		foot_height = (VERTEX.y-grade-INSTANCE_CUSTOM.z)*INSTANCE_CUSTOM.w;
	}
	// Basis-derived variation survives a shift of the floating origin.
	vec2 genes = hash22(MODEL_MATRIX[0].xz*13.85);
	bark_offset = genes;
	float seed = genes.x;
	// Vary habit above the rootstock without moving roots or trunk colliders.
	float crown = smoothstep(1.8,5.,tree.y);
	VERTEX.xz *= mix(vec2(1.),vec2(.76,.86)+genes*.46,crown);
	VERTEX.xz += (genes.yx-.5)*max(0.,tree.y-2.)*.23;
	VERTEX.y += max(0.,tree.y-2.)*(genes.y-.47)*.43;
	winter = step(.79,seed);
	leaf_visibility = CUSTOM0;
	pigment = pow(COLOR.rgb,vec3(2.2))*mix(vec3(.76,.84,.85),vec3(1.46,1.18,.87),seed);
	if((UV2.x>.5 && UV2.x<2.5) || UV2.x>7.5) {
		// Shelter in the heart of a crown and at the base of each sedge.
		float outer = smoothstep(.21,2.15,length(tree.xz))*.33+smoothstep(1.,12.,tree.y)*.27;
		bool blade=(UV2.x>10.05 && UV2.x<10.5) || (UV2.x>11.5 && UV2.x<14.75);
		outer += blade ? .19+.13*UV2.y : .40*smoothstep(.0,.79,UV2.y);
		pigment *= mix(.47+UV2.y*.86,.56+outer*.99,crown);
	}
	if((UV2.x>1.18 && UV2.x<1.6) || UV2.x==5. || UV2.x==6.){
		meadow_wind(VERTEX,NORMAL,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),TIME,1.);
	}else if(UV2.y>=0. && abs(UV2.x-3.)>.01){
		bool single_blade=(UV2.x>10.05 && UV2.x<10.5) || (UV2.x>11.5 && UV2.x<14.75);
		float margin=single_blade?(COLOR.a*2.-1.)*smoothstep(.0,.21,UV2.y):0.;
		branch_wind(VERTEX,NORMAL,tree,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),
				MAIN_CAM_INV_VIEW_MATRIX[3].xyz,TIME,1.,UV2.y,margin);
	}
	if((UV2.x>5.5 && UV2.x<6.5) || abs(UV2.x-1.25)<.01){
		float distance_m=distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
		float density=UV2.x>5.5 ? 1.-smoothstep(12.+4.*seed,22.,distance_m)
			: 1.-smoothstep(52.+seed*8.,81.,distance_m);
		VERTEX.y = mix(-.04,VERTEX.y,density);
		if(density==0.)VERTEX=vec3(0.);
	}
	// On bark, reuse the unused wind weight instead of adding another
	// interpolator to every blade and leaf in the woodland.
	if(rooted_patch && UV2.x<.5) UV2.y = foot_height;
	// Keep the trunk and its attached fans in one fade. This also applies
	// in shadow passes. The noise belongs to the tree, not the camera.
	if(UV2.x<.5 || UV2.x>7.5 || (UV2.x>=.99 && UV2.x<1.1)){
		float dist=length(MAIN_CAM_INV_VIEW_MATRIX[3].xz-MODEL_MATRIX[3].xz);
		float limit=1.-smoothstep(1400.,2050.,dist+(seed-.5)*266.);
		VERTEX*=limit;
	}
	soft = MODELVIEW_NORMAL_MATRIX*NORMAL;
	if(IN_SHADOW_PASS && UV2.x>7.5 && UV2.x<14.75)
		VERTEX+=leaf_shadow_offset(PROJECTION_MATRIX,MODELVIEW_MATRIX,NORMAL);
}

void fragment(){
	vec3 c = pigment;
	vec3 n = normalize(soft);
	float eye_range = distance(VERTEX,eye_in_pass);
	float far = smoothstep(32.,113.,eye_range);
	float wax = .0;
	float gloss = .80;
	float cavity = 1.;
	if (UV2.x < .5) {
		bool conifer = UV2.x>.12;
		vec2 uv = UV+bark_offset;
		vec3 rough = conifer ? texture(pine,uv).rgb : texture(bark,uv).rgb;
		vec2 detail = conifer ? texture(pine_n,uv).rg : texture(bark_n,uv).rg;
		vec2 ar = conifer ? texture(pine_arm,uv).rg :
				vec2(smoothstep(.012,.22,rough.r),texture(bark_r,uv).r);
		c = mix(c*.31+rough*(conifer?.92:1.06),c*.76,far);
		if(UV2.x>.03 && UV2.x<.10) {
			// White papery periderm with horizontal lenticels. The dark
			// ridges at the trunk base open vertically on older stems.
			vec2 wrap=vec2(cos(uv.x*TAU),sin(uv.x*TAU));
			float rip=vnoise3(vec3(wrap*3.5,uv.y*2.1));
			float grain=vnoise3(vec3(wrap*10.,uv.y*82.+.49*rip));
			float bands=vnoise3(vec3(wrap*2.48,uv.y*56.+1.24*rip));
			float bark_mark=smoothstep(.62,.91,bands+.095*(detail.x+grain-.86));
			float mature=1.-smoothstep(.28,2.96,tree.y+1.1*rip);
			float crack=1.-smoothstep(.06,.29,ar.r+.081*rip);
			float paper=(.249+.26*rip+.093*grain+.22*ar.r)*(1.-.66*bark_mark)*(1.-.87*mature*crack);
			// Wet root wood is darker and less papery than the upper bole.
			c=mix(c*.84,vec3(.88,.84,.72)*paper,.77-.29*far-.42*mature);
			ar.r=mix(.63+.29*ar.r,ar.r,.47*mature+.38*bark_mark);
		} else if(UV2.x>.33) {
			float copper=smoothstep(1.76,5.98,tree.y+.91*ar.r);
			c*=mix(vec3(.91,.87,.81),vec3(1.82,1.13,.74),copper);
		}
		float wet = 1.-smoothstep(.06,2.1,tree.y);
		if(tree.y<2.1){
			vec3 lichen = texture(stone,uv*1.64).rgb;
			float growth = vnoise3(tree*vec3(5.,1.6,5.)+bark_offset.xyx*6.);
			float moss = smoothstep(.29,.74,growth+.09*ar.r)*wet;
			c = mix(c,lichen*vec3(.83,1.18,.51),moss*.86);
			c *= 1.-(rooted_patch?.14:.25)*wet;
			if(rooted_patch && UV2.y<.25){
				vec2 patch = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz*.5;
				vec3 soil = texture(needles,patch+UV2.y*vec2(.26,-.44)).rgb;
				float fibres = smoothstep(.1,.48,soil.r);
				float edge = 1.-smoothstep(.0,.065+.137*fibres,UV2.y);
				c = mix(c,soil*vec3(.32,.36,.34),edge*(.54+.31*growth));
				wet = max(wet,edge);
			}
		}
		n = relief_normal(VERTEX,n,uv,detail,1.01*(1.-far));
		gloss = filtered_roughness(mix(.26+.58*ar.g-.14*wet,.8,far),n);
		cavity = mix(.61,1.,ar.r)*(1.-(rooted_patch?.11:.24)*wet);
		if(root_contact && rooted_patch && UV2.y<.128){
			float facing = dot(normalize(soft),VIEW_MATRIX[1].xyz);
			cavity=min(cavity,root_visibility(UV2.y,facing,length(VERTEX)));
		}
	} else if(UV2.x>14.75){
		float scale=sin(38.*UV.y+2.*cos(TAU*UV.x));
		c*=.64+.24*scale;
		gloss=.8;
		cavity=.81;
	} else if(UV2.x>11.5 || (UV2.x>10.05 && UV2.x<10.5)){
		bool maple=abs(UV2.x-10.125)<.04 || abs(UV2.x-13.)<.12;
		if(maple && winter>.5)discard;
		// Derivative footprint cuts the same photographed silhouette in
		// the view and the shadow map. A blade spans ~.15 UV in the atlas.
		float footprint=max(length(dFdx(UV)),length(dFdy(UV)));
		float tiny=smoothstep(.027,.161,footprint);
		float edge=texture(broad_a,UV,-.24).r;
		if(edge<mix(.49,.31,tiny))discard;
		vec3 blade=texture(broad,UV,-.24).rgb/max(.36,edge);
		vec2 cells=texture(broad_n,UV).rg;
		float t=clamp(UV2.y*4.76,.0,1.);
		float age=dot(blade,vec3(.32,.59,.09));
		c*=clamp(.54+4.2*age,.56,1.61);
		c=mix(c,blade,.13);
		// The normal follows the curve on *both* sides of a real leaf.
		// Use transmitted light on the underside and preserve its veins.
		n=relief_normal(VERTEX,n,UV,cells,.64*(1.-tiny));
		if(dot(n,VIEW)<0.)n=-n;
		wax=.48+.18*t;
		gloss=filtered_roughness(.49+.31*age,n);
		cavity=.77+.19*t;
	} else if(UV2.x>10.5){
		float ridge=1.-smoothstep(.04,.45,abs(UV.x-.5));
		c*=(.55+.61*UV.y)*(.86+.32*ridge);
		wax=.33+.23*UV.y;
		gloss=.72-.14*ridge;
		cavity=.66+.31*UV.y;
	} else if(UV2.x>7.5){
		bool deciduous=abs(UV2.x-9.)<.1;
		// Keep the outline on the anisotropic footprint. Nearly a full
		// negative mip was turning subpixel needles into moving pinholes.
		vec4 blade=texture(tufts,UV,-.28);
		vec2 edges=abs(fract(UV*4.)-.5)*2.;
		vec2 grad=fwidth(UV);
		float mip=smoothstep(.001,.05,max(grad.x,grad.y));
		float trim=smoothstep(.73,.97,max(edges.x,edges.y));
		vec3 across=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		if(deciduous && winter>.5)discard;
		float close=1.-smoothstep(.43,1.52,eye_range);
		// The whole branch is only a few pixels wide at the skyline.
		// Retain the coverage of the outer needles on coarse alpha mips.
		float haze=smoothstep(346.,906.,eye_range);
		float cut=mix(.602,.251-.089*haze,mip)+(.29-.084*haze)*trim+.43*close;
		if(blade.a<cut)discard;
		vec3 scan=blade.rgb/max(.001,blade.a);
		float light=clamp(.95*scan.r+.37*scan.g,.11,.96);
		float edge=smoothstep(.24,.91,UV2.y);
		vec3 tint=mix(vec3(.66,.83,.95),vec3(1.24,1.08,.73),clamp(scan.b+.22*edge,0.,1.));
		c*=tint*clamp(.23+1.57*light+.16*edge,.39,1.62);
		n=normalize(n+across*sign(dot(across,n))*.33);
		cavity=.67+.16*light+.16*edge;
		gloss=.72;
		wax=(.32+.26*edge)*(1.-.49*haze);
	} else if(UV2.x>5.5 && UV2.x<6.5){
		float keel=1.-smoothstep(.025,.13,abs(UV.x));
		float thread=cos(42.*UV.x+UV.y*1.97);
		float distance_fade=1.-smoothstep(1.,6.,-VERTEX.z);
		c*=1.+(.19*keel+.054*thread)*distance_fade;
		wax=.52+.18*UV.y;
		gloss=.65-.11*keel;
		cavity=.56+.43*UV.y;
	} else if(UV2.x>3.5){
		bool conifer=UV2.x<4.5;
		bool bare_twig=UV2.x>6.5;
		if(bare_twig && UV2.x<7.1 && winter>.5)discard;
		float mask=bare_twig?texture(twig_a,UV,-.27).r:
				(conifer?texture(tips_a,UV,-.34).r:texture(fern_a,UV,-.3).r);
		if(mask<mix(.49,.31,far))discard;
		vec3 albedo=bare_twig?texture(twig,UV).rgb:
				(conifer?texture(tips,UV).rgb:texture(fern,UV).rgb);
		vec2 detail=bare_twig?texture(twig_n,UV).rg:
				(conifer?texture(tips_n,UV).rg:texture(fern_n,UV).rg);
		c=mix(c*clamp(.36+albedo.g*7.8,.38,1.86),albedo,bare_twig?.32:(conifer?.54:.68));
		n=relief_normal(VERTEX,n,UV,detail,.63*(1.-far));
		wax=conifer?.41:.64;
		gloss=filtered_roughness(.56,n);
		cavity=.74+.29*UV2.y;
	} else if (UV2.x > 2.5) {
		float layer = vnoise3(tree*vec3(3.,19.,3.));
		float grain = vnoise3(tree*27.);
		float d = .13*grain+.22*layer;
		c *= .58+d*1.67;
		c = mix(c,vec3(.069,.085,.043),smoothstep(.62,.89,layer+.19*grain)*.74);
		n = bump_dd(VERTEX,n,d,.062*(1.-far));
	} else if(UV2.x>1.18 && UV2.x<1.6) {
		float keep=texture(sedge_cut,UV,-.18).r;
		if(keep<mix(.52,.22,far))discard;
		vec3 strand=texture(sedge,UV).rgb/max(.36,keep);
		c=mix(c,min(strand,vec3(.36)),.67)*(.78+.69*UV2.y);
		wax=.49;
		gloss=.7;
		cavity=.68+.39*UV2.y;
	} else {
		vec2 uv = UV;
		// Only bare twig tracery uses the line atlas.
		vec4 atlas = texture(sprays,uv);
		float coverage = smoothstep(.01,.16,length(fwidth(uv)));
		float threshold = mix(.39,.175,coverage);
		// Fade the coarse spray by its own coverage, never by a screen-
		// or shadow-texel hash. The woody tips remain at arm's length.
		if (abs(UV2.x-1.25)>.01) threshold=mix(1.01,threshold,smoothstep(.22,1.4,eye_range));
		if (atlas.a < threshold) discard;
		vec3 ink = atlas.rgb/max(atlas.a,.01);
		c *= .39+1.48*ink.r;
		c = mix(c,vec3(.048,.036,.026),ink.g);
		cavity = .68+.32*smoothstep(.0,.81,UV2.y);
		wax = (1.-ink.g)*(.32+.20*cavity);
		gloss = .62+.17*ink.g;
	}
	// Static hemispherical visibility follows the leaf in wind. Direct
	// visibility still comes from the sun's actual moving depth pass.
	vec4 vis=leaf_visibility;
	if(canopy_skylight && vis.a>.24 && vis.a<.76 && UV2.x>3.5) {
		float open_sky=.74*vis.r+.26*vis.g;
		float stacked=clamp((vis.a-.25)*2.,0.,1.);
		float local_contact=clamp(2.6*vis.b,0.,1.);
		float fill=mix(.34,1.,open_sky)*(1.-.29*local_contact);
		cavity=clamp((.71+.29*cavity)*fill,.19,1.);
		wax*=1.-.38*stacked-.17*local_contact;
	}
	// Bare wood absorbs water. Waxy leaf surfaces keep a narrower
	// highlight on the exposed canopy, fading before subpixel shimmer.
	float moisture=planet_weather.y*clamp(cavity,.28,1.);
	c*=1.-moisture*mix(.19,.093,wax);
	gloss=mix(gloss,min(gloss,.33),moisture*(.23+.81*wax)*(1.-far));
	NORMAL = n;
	ALBEDO = c;
	vec2 ambient_terms=vec2(cavity,.21);
	if (rooted_patch && UV2.x>3.5 && grove_light) {
		vec3 local = mat3(INV_VIEW_MATRIX)*VERTEX + (INV_VIEW_MATRIX[3].xyz-grove_anchor);
		ambient_terms=grove_ambient(ambient_terms.x,ambient_terms.y,local,mat3(INV_VIEW_MATRIX)*n,length(VERTEX));
	}
	AO=ambient_terms.x;
	AO_LIGHT_AFFECT=ambient_terms.y;
	BACKLIGHT = c*wax*vec3(1.19,1.,.68);
	ROUGHNESS = gloss;
	SPECULAR = .22;
}
