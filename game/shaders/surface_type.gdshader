shader_type spatial;
// Slender coats of pigment, foil and display phosphor. Let the opaque
// substrate write depth. Keep normal lighting, reflections, shadows and fog.
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
uniform sampler2D glyphs : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D abrasion : filter_linear_mipmap, repeat_enable;
uniform sampler2D tooth : filter_linear_mipmap, repeat_enable;
uniform int finish; // paint, ink, brass, backlit diffuser, LED
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D backing : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
#endif
varying vec2 metres;
varying flat vec3 face_normal;

void vertex(){
	metres=VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	face_normal=normalize(MODELVIEW_NORMAL_MATRIX[2]);
}
void fragment(){
	vec2 gx=dFdx(UV), gy=dFdy(UV);
	// A small rotated grid keeps diagonals on the condensed faces intact
	// at distance, including atlas pages without a full mip chain.
	vec2 r=.375*gx+.125*gy, s=.375*gy-.125*gx;
	vec4 cov=vec4(textureGrad(glyphs,UV+r,gx,gy).a,
				  textureGrad(glyphs,UV-r,gx,gy).a,
				  textureGrad(glyphs,UV+s,gx,gy).a,
				  textureGrad(glyphs,UV-s,gx,gy).a);
	float coverage=dot(cov,vec4(.25));
	vec3 n=face_normal*(FRONT_FACING?1.:-1.);
	float rough=finish==1?.78:.5;
	float cling=0.;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec4 under=textureLod(backing,SCREEN_UV,0.);
	vec3 relief=under.rgb*2.-1.;
	float z=textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float delta=abs(dot(hit.xyz-VERTEX*hit.w,n))/max(.00001,hit.w);
	// Reject unrelated faces seen through a glazing gap or in silhouette.
	cling=(1.-smoothstep(.006,.042,delta))*smoothstep(.44,.92,dot(n,relief));
	n=normalize(mix(n,relief,cling*(finish<2?.92:.27)));
	rough=mix(rough,under.w,cling*(finish==1?.77:.48));
#endif
	vec2 tile=metres*vec2(.86,1.03)+vec2(.346,.148);
	float gouge=texture(abrasion,tile).r;
	float body=texture(tooth,tile*1.19).r;
	float fibre=texture(tooth,vec2(metres.y,-metres.x)*vec2(8.47,3.71)).r;
	float mottling=clamp(1.28*body+.56*fibre-.64,-.55,.65);
	vec3 dye=mix(COLOR.rgb/12.92,pow((COLOR.rgb+.055)/1.055,vec3(2.4)),step(vec3(.04045),COLOR.rgb));
	float alpha=coverage*COLOR.a;
	vec3 colour=dye;
	float metal=0.;
	vec3 glow=vec3(0.);
	if (finish<=2){
		float worn=smoothstep(.06,.61,gouge)*(.38+.62*body);
		float flake=smoothstep(.63,.88,body*.76+fibre*.4+gouge*.48);
		bool foil=finish==2;
		// Dark inks absorb far more of the light from a bright substrate
		// than a pale screen print. Preserve the tint on thinning strokes.
		float dense=1.-smoothstep(.04,.31,max(dye.r,max(dye.g,dye.b)));
		float opacity=mix(finish==1?.91:(foil?.97:.94),.989,dense);
		alpha*=opacity*(1.-(.47*worn+.4*flake)*(foil?.65:1.)*(1.-dense*.81));
		colour*=clamp(.935-mottling*.28-worn*.21,.55,1.06);
		rough=clamp(rough+.16*mottling+.18*worn,.28,.9);
		if(foil){
			metal=.54-.27*worn;
			rough=clamp(.34+.22*mottling+.28*worn,.24,.68);
			// Rolled edges catch a grazing highlight without a drawn keyline.
			vec2 slope=vec2(cov.x-cov.y,cov.z-cov.w);
			n=normalize(n+vec3(-slope.x,slope.y,0.)*.24);
		}
	} else {
		float glass=finish==3?1.:0.;
		rough=clamp(.24+.12*mottling+.23*gouge,.16,.54);
		colour=dye*(.12+.26*glass);
		vec2 cell=metres*(finish==3?525.:142.);
		float footprint=max(length(dFdx(cell)),length(dFdy(cell)));
		float resolve=1.-smoothstep(.22,.58,footprint);
		float diode=1.-smoothstep(.31,.52,length(fract(cell)-.5));
		float fill=mix(1.,mix(.42,1.48,diode),resolve*(1.-glass));
		float cone=mix(.58,1.,smoothstep(0.,.76,dot(n,VIEW)));
		glow=dye*(1.13-.56*glass)*fill*cone*clamp(1.-.21*gouge-.14*mottling,.72,1.06);
	}
	if(alpha<.006)discard;
	NORMAL=n;
	ALBEDO=colour;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=finish==1?.105:.39;
	EMISSION=glow;
	ALPHA=alpha;
}
