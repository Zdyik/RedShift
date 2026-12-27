shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sprays : filter_linear_mipmap, repeat_disable;
uniform sampler2D tufts : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D broad : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D broad_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D broad_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tips : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tips_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D tips_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D fern : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fern_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D fern_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D twig : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D twig_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D twig_n : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D needles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform bool rooted_patch = false;
varying vec3 pigment;
varying vec3 tree;
varying vec3 soft;
varying flat float winter;
varying flat vec2 bark_offset;

void vertex(){
	tree = VERTEX;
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
	pigment = pow(COLOR.rgb,vec3(2.2))*mix(vec3(.76,.84,.85),vec3(1.46,1.18,.87),seed);
	if((UV2.x>.5 && UV2.x<2.5) || UV2.x>7.5) {
		// Shelter in the heart of a crown and at the base of each sedge.
		float outer = smoothstep(.21,2.15,length(tree.xz))*.33+smoothstep(1.,12.,tree.y)*.27;
		outer += .40*smoothstep(.0,.79,UV2.y);
		pigment *= mix(.47+UV2.y*.86,.56+outer*.99,crown);
	}
	if (UV2.y > .0 || tree.y > 2.) {
		// Wind follows a shared world direction even on rotated instances.
		// Advect the whole crown slowly, preserving twig-to-branch contact.
		vec3 p = (MODEL_MATRIX*vec4(tree,1.)).xyz;
		float gust=.66+.34*sin(dot(p.xz,vec2(14.,21.))*(TAU/512.)+TIME*.97);
		float phase=dot(p.xz,vec2(62.,45.))*(TAU/512.)+TIME*1.82+tree.y*.62;
		float wave=(sin(phase)+.36*sin(phase*2.+seed*3.17+tree.x*.76))*gust*UV2.y;
		float sway=sin(dot(MODEL_MATRIX[3].xz,vec2(11.,8.))*(TAU/512.)+TIME*.78+genes.y);
		vec3 wind=vec3(.81,0.,.58)*(.17*smoothstep(2.,16.,tree.y)*sway+.068*wave);
		VERTEX += vec3(dot(normalize(MODEL_MATRIX[0].xyz),wind),.009*wave,
				dot(normalize(MODEL_MATRIX[2].xyz),wind));
	}
	if((UV2.x>5.5 && UV2.x<6.5) || abs(UV2.x-1.25)<.01){
		float distance_m=length(MODELVIEW_MATRIX[3].xyz);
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
}

void fragment(){
	vec3 c = pigment;
	vec3 n = normalize(soft);
	float far = smoothstep(32.,113.,-VERTEX.z);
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
	} else if(UV2.x>11.5){
		if(UV2.x>12.5 && winter>.5) discard;
		if(texture(broad_a,UV,-.28).r<.41) discard;
		vec3 blade=texture(broad,UV).rgb;
		c*=clamp(.39+5.6*blade.g,.42,1.96);
		n=relief_normal(VERTEX,n,UV,texture(broad_n,UV).rg,.72);
		wax=.57;
		gloss=.61;
		cavity=.77+.22*UV2.y;
	} else if(UV2.x>10.5){
		c*=.69+.58*UV.y;
		wax=.44;
		gloss=.75;
		cavity=.66+.31*UV.y;
	} else if(UV2.x>7.5){
		bool deciduous=abs(UV2.x-9.)<.1;
		vec4 blade=texture(tufts,UV,-.91);
		vec2 edges=abs(fract(UV*4.)-.5)*2.;
		vec2 grad=fwidth(UV);
		float mip=smoothstep(.001,.05,max(grad.x,grad.y));
		float trim=smoothstep(.73,.97,max(edges.x,edges.y));
		vec3 across=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		if(deciduous && winter>.5)discard;
		float close=1.-smoothstep(.43,1.52,length(VERTEX));
		// The whole branch is only a few pixels wide at the skyline.
		// Retain the coverage of the outer needles on coarse alpha mips.
		float haze=smoothstep(346.,906.,-VERTEX.z);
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
		n=normalize(n+vec3(.31*UV.x,0.,.13*UV.x));
		wax=.64;
		gloss=.57;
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
	} else {
		vec2 uv = UV;
		// Dry sedges, flowers and bare twigs retain the line atlas.
		vec4 atlas = texture(sprays,uv*vec2(.25,.5));
		float coverage = smoothstep(.01,.16,length(fwidth(uv)));
		float threshold = mix(.39,.175,coverage);
		if (atlas.a < threshold) discard;
		// At arm's length the scanned shoots and woody limbs supply the
		// detail. Thin the coarser spray before it fills the lens.
		if (-VERTEX.z<1.4 && abs(UV2.x-1.25)>.01) {
			float close = smoothstep(.22,1.4,length(VERTEX));
			float dither = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
			if (close<=dither) discard;
		}
		vec3 ink = atlas.rgb/max(atlas.a,.01);
		c *= .39+1.48*ink.r;
		c = mix(c,vec3(.048,.036,.026),ink.g);
		cavity = .68+.32*smoothstep(.0,.81,UV2.y);
		wax = (1.-ink.g)*(.32+.20*cavity);
		gloss = .62+.17*ink.g;
	}
	NORMAL = n;
	ALBEDO = c;
	AO = cavity;
	AO_LIGHT_AFFECT = .21;
	BACKLIGHT = c*wax*vec3(1.19,1.,.68);
	ROUGHNESS = gloss;
	SPECULAR = .22;
}
