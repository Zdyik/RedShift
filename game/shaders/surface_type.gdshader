shader_type spatial;
// Slender coats of pigment, foil and display phosphor. Let the opaque
// substrate write depth. Keep normal lighting, reflections, shadows and fog.
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
uniform sampler2D glyphs : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D abrasion : filter_linear_mipmap, repeat_enable;
uniform sampler2D tooth : filter_linear_mipmap, repeat_enable;
uniform int finish; // paint, ink, brass, backlit diffuser, LED
uniform float letter_em = .1;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D backing : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
#endif
varying vec2 metres;
varying flat vec3 face_normal;
varying flat float em;
varying flat float press;

void vertex(){
	metres=VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	face_normal=normalize(MODELVIEW_NORMAL_MATRIX[2]);
	em=max(.002,letter_em*length(MODEL_MATRIX[1].xyz));
	press=fract(dot(MODEL_MATRIX[3].xyz,vec3(.1875,.337,.3125)));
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
	vec2 run=metres/em;
	vec2 a=dFdx(run),b=dFdy(run);
	float pixel=max(.00001,max(length(a),length(b)));
	float detail=1.-smoothstep(.021,.087,pixel);
	float tilt=clamp(abs(dot(face_normal,VIEW)),.0,1.);
	float soft=1.-smoothstep(.018,.17,pixel);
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
	vec2 tile=metres*vec2(.86,1.03)+vec2(.346,.148)+press;
	float gouge=texture(abrasion,tile).r;
	float body=texture(tooth,tile*1.19).r;
	float fibre=texture(tooth,vec2(metres.y,-metres.x)*vec2(8.47,3.71)).r;
	float mottling=clamp(1.28*body+.56*fibre-.64,-.55,.65);
	vec3 dye=mix(COLOR.rgb/12.92,pow((COLOR.rgb+.055)/1.055,vec3(2.4)),step(vec3(.04045),COLOR.rgb));
	float alpha=coverage*COLOR.a;
	vec3 colour=dye;
	float metal=0.;
	vec3 glow=vec3(0.);
	float drip=texture(tooth,metres*vec2(3.67,.291)+press).r;
	float runoff=detail*smoothstep(.43,.9,1.-drip+.16*gouge);
	float edge=length(vec2(cov.x-cov.y,cov.z-cov.w));
	if (finish<=2){
		float worn=smoothstep(.06,.61,gouge)*(.38+.62*body);
		float flake=smoothstep(.63,.88,body*.76+fibre*.4+gouge*.48);
		bool foil=finish==2;
		// Dark inks absorb far more of the light from a bright substrate
		// than a pale screen print. Preserve the tint on thinning strokes.
		float dense=1.-smoothstep(.04,.31,max(dye.r,max(dye.g,dye.b)));
		float opacity=mix(finish==1?.91:(foil?.97:.94),.989,dense);
		alpha*=opacity*(1.-(.47*worn+.4*flake)*(foil?.65:1.)*(1.-dense*.81));
		float porous=detail*(smoothstep(.57,.87,fibre)*.14+.105*runoff);
		alpha*=1.-porous*(1.-.72*dense);
		colour*=clamp(.91-mottling*.34-worn*.21-.17*runoff,.49,1.06);
		colour*=1.-.27*edge*detail;
		// Printed strokes follow the supporting normals and lose pigment
		// at folds. The raised edge of a foil transfer catches side light.
		vec2 bevel=vec2(cov.x-cov.y,cov.z-cov.w);
		n=normalize(n+vec3(-bevel.x,bevel.y,0.)*detail*(foil?.32:.097));
		rough=clamp(rough+.16*mottling+.18*worn,.28,.9);
		if(foil){
			metal=.54-.27*worn;
			rough=clamp(.34+.22*mottling+.28*worn,.24,.68);
			colour=mix(colour,vec3(.082,.13,.104),runoff*.26+.09*worn);
		}
	} else {
		float glass=finish==3?1.:0.;
		rough=clamp(.24+.12*mottling+.23*gouge,.16,.54);
		colour=dye*(.12+.39*glass)*(1.-.19*runoff-.12*mottling);
		float cone=mix(.39,1.,smoothstep(0.,.78,tilt));
		float age=clamp(.35+.21*run.x-.47*run.y+.32*press,.0,1.);
		float energy=.35;
		if(finish==4){
			// Snap the glyph sample itself to the emitting diode. Transform
			// its metric offset with the screen-to-atlas Jacobian; discard
			// the offset as soon as that lattice stops resolving.
			vec2 cell=run*24.;
			float resolve=1.-smoothstep(.23,.65,pixel*24.);
			vec2 q=fract(cell)-.5;
			float det=a.x*b.y-a.y*b.x;
			if(resolve>.001 && abs(det)>.0000000001){
				vec2 shift=vec2(b.y*q.x-b.x*q.y,a.x*q.y-a.y*q.x)/(24.*det);
				vec2 offset=shift.x*gx+shift.y*gy;
				float dot_alpha=textureGrad(glyphs,UV-offset,gx,gy).a;
				alpha=mix(alpha,dot_alpha*COLOR.a,resolve);
			}
			float diode=1.-smoothstep(.255,.422,length(q));
			float variation=fract(sin(dot(floor(cell),vec2(21.97,76.72)))*513.);
			energy=mix(.78,.024+1.91*diode*(.81+.31*variation),resolve);
		}else{
			float strip=cos(run.y*18.3+press*4.2+body*.32);
			float bed=.91+.104*strip*detail+.086*cos(run.x*2.64);
			dye*=mix(vec3(1.),vec3(.94,.83,.65),age*.67);
			// The recessed seal occludes light at the return. Let the
			// surface below provide the rest of the reflection.
			energy*=bed*(1.-.22*edge*detail-.15*runoff);
			n=normalize(n+vec3(cov.y-cov.x,cov.z-cov.w,0.)*.25*detail);
		}
		glow=dye*energy*cone*(.8+.2*soft)*clamp(1.-.29*gouge-.17*mottling-.21*runoff,.57,1.05);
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
