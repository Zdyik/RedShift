shader_type spatial;
// The nearest illuminated sample wins. Reconstruct transparency against the
// opaque street once, so that nested gears and ducts don't burn out to white.
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
uniform sampler2D street : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D panorama : filter_linear_mipmap, repeat_enable;
uniform sampler2D brushed : filter_linear_mipmap, repeat_enable;
uniform sampler2D courier : filter_linear_mipmap, repeat_disable;
uniform vec3 ink : source_color;
uniform float turn;
uniform float bearing;
uniform float tilt;
uniform float roll;
uniform int channel;
instance uniform float delay=0.;
varying vec3 rest;
varying vec3 stage;
varying flat int part;
varying float tick;

mat2 rotate2(float a){
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex(){
	part=int(round(CUSTOM0.w*32.));
	tick=TIME+delay;
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	float motor=0.;
	if(part==2)motor=TAU*fract(tick*.3475+.146*sin(tick*1.256637));
	if(part==3)motor=-TAU*fract(tick/60.);
	if(part==4)motor=-TAU*fract(tick/3600.);
	if(part==5)motor=-TAU*tick/43200.;
	if(part==6)motor=.75*sin(tick*.9424778);
	if(part==8){
		float open=.5+.5*sin(tick*1.0472);
		p.xz*=1.+UV.x*.29*open;
		p.y-=.04*UV.x*open;
	}
	p.xy=rotate2(motor)*p.xy;
	n.xy=rotate2(motor)*n.xy;
	rest=p;
	float a=bearing+turn*sin(tick*.34906585);
	// Mild rocking around the transverse axis, not a screen billboard.
	float b=tilt+.083*sin(tick*.52359878);
	float c=roll+.045*sin(tick*.69813170);
	p.xz=rotate2(-a)*p.xz;
	n.xz=rotate2(-a)*n.xz;
	p.yz=rotate2(b)*p.yz;
	n.yz=rotate2(b)*n.yz;
	p.xy=rotate2(c)*p.xy;
	n.xy=rotate2(c)*n.xy;
	stage=p;
	p.y+=.018*sin(tick*1.04719755);
	VERTEX=p;
	NORMAL=normalize(n);
}

void fragment(){
	float distance_m=length(VERTEX);
	float fade=smoothstep(3.,17.,distance_m)*(1.-smoothstep(435.,811.,distance_m));
	if(fade<.003)discard;
	vec3 n=normalize(NORMAL);
	vec3 w=mat3(INV_VIEW_MATRIX)*n;
	vec3 v=normalize(VIEW);
	vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-v,n);
	float edge=pow(1.-clamp(dot(v,n),0.,1.),2.);
	float grain=texture(brushed,vec2(rest.x+rest.z*.57,rest.y+rest.z*.24)*2.5).r-.46;
	vec2 uv=vec2(.137+atan(r.x,-r.z)/TAU,acos(clamp(r.y,-1.,1.))/PI);
	float mip=clamp(log2(max(.001,length(fwidth(r)))*94.),1.,5.);
	vec3 windows=textureLod(panorama,uv,mip).rgb;
	windows=windows/(1.+windows);
	float soft=.23+.73*max(dot(w,normalize(vec3(-.66,.77,.32))),0.);
	float key=exp2(-abs(r.y-.37)*19.)+.65*exp2(-abs(r.y+.43)*26.);
	vec3 dye=pow(max(COLOR.rgb,vec3(0.)),vec3(2.12));
	vec3 silver=vec3(.81,.93,1.);
	vec3 base=mix(dye,ink*dot(dye,vec3(.27,.63,.1)),.26);
	vec3 flux=base*(.26+soft*1.16+grain*.39);
	flux+=mix(ink,silver,.52)*(key*.39+windows*.43)*(.24+dye*.66);
	flux+=ink*(.012+.39*edge+.044*max(0.,-w.y));
	if(channel==0){
		vec3 mask=texture(courier,UV).rgb;
		flux*=.61+1.12*mask.r;
		flux+=ink*(.071+.57*mask.g);
		flux*=1.-.55*mask.b;
		// Pulse the three engine bells on the stern of the flight model.
		float aft=smoothstep(.424,.492,rest.z);
		float nozzles=length(vec2(rest.x,mod(rest.y+.051,.07)-.035));
		float firing=aft*(1.-smoothstep(.027,.052,nozzles));
		flux+=firing*vec3(.18,1.55,2.)*(1.+.21*cos(7.33*tick));
	}
	if(part==1)flux+=mix(ink,dye,.6)*1.55;
	if(part==7)flux+=vec3(.04,.27,.17)*(windows*1.1+key+.08);
	// A travelling excitation band picks out a thin section, then decays.
	float line=stage.y*124.;
	float rows=1.-smoothstep(.19,.52,fwidth(line));
	float sweep=fract(tick*.16666667+.5)-.5;
	float gap=abs(stage.y*.78-sweep);
	float band=exp(-gap*42.);
	float core=1.-smoothstep(.0007,.0037+fwidth(stage.y),gap);
	float pixel_row=1.+.29*rows*cos(line*TAU-tick*2.0943951);
	float beam=sin(stage.x*154.+stage.z*11.+tick*1.571);
	flux=flux*pixel_row+ink*(band*.36+.6*core+.04*beam*rows);
	float bend=.6*band+.22*beam*rows;
	vec3 scene=textureLod(street,SCREEN_UV+vec2(bend,0.)/VIEWPORT_SIZE,0.).rgb;
	float coverage=clamp(.62+.09*edge+.15*band+.09*rows*cos(line*TAU),.27,.88);
	ALBEDO=mix(scene,scene*(1.-coverage)+flux*.89,fade);
	ALPHA=1.;
}
