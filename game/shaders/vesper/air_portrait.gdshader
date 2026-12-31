// A curved emitter in world space. The camera can see the back of the
// projection and the city through it. No depth write or cast shadow.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D portrait : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D street : hint_screen_texture, filter_linear, repeat_disable;

void vertex(){
	VERTEX.z-=.54*VERTEX.x*VERTEX.x;
}

void fragment(){
	float dist=length(VERTEX);
	float fade=smoothstep(4.,18.,dist)*(1.-smoothstep(395.,605.,dist));
	vec2 dx=dFdx(UV),dy=dFdy(UV);
	vec2 pix=abs(dx)+abs(dy);
	vec4 plate=textureGrad(portrait,UV,dx,dy);
	// The three emitters split very slightly along bright edges. Keep the
	// separation measurable from the street, but never a second silhouette.
	float sweep=fract(TIME*.125+UV.y);
	float readout=exp(-abs(sweep-.5)*46.);
	vec2 shift=vec2(min(.009,.0018+.57*pix.x)+.0022*readout,0.);
	vec4 left=textureGrad(portrait,UV-shift,dx,dy);
	vec4 right=textureGrad(portrait,UV+shift,dx,dy);
	float mask=max(plate.a,max(left.a,right.a));
	if(mask<.028 || fade<.001)discard;
	float boundary=abs(left.a-right.a);
	float row=UV.y*167.;
	float lines=mix(.96,1.+.18*cos(row*6.2831853+TIME*2.1),
		1.-smoothstep(.18,.57,pix.y*167.));
	vec3 beam=vec3(left.r*left.a,plate.g*plate.a,right.b*right.a);
	float light=dot(beam,vec3(.27,.61,.12));
	float vermilion=max(.0,beam.r-.5*(beam.g+beam.b));
	vec3 flux=sqrt(max(beam,vec3(.0)))*vec3(.60,1.26,1.58);
	flux+=vec3(2.12,.052,.11)*vermilion;
	flux+=vec3(.016,.14,.22)*plate.a+vec3(.08,.32,.51)*boundary;
	flux+=vec3(.26,.64,.73)*readout*(.29+light);
	// The projector bends the actual opaque background by up to two
	// display pixels. The displaced copy is confined to the luminous ink.
	vec2 bend=vec2(sin(51.*UV.y+TIME*1.57),cos(24.*UV.x+TIME*.79));
	vec3 scene=textureLod(street,SCREEN_UV+bend*(.71+1.29*readout)/VIEWPORT_SIZE,0.).rgb;
	float opacity=clamp(.37+.49*sqrt(light)+.17*readout,.0,.89);
	ALBEDO=mix(scene,flux*lines*1.56,opacity);
	ALPHA=mask*fade*.86;
}
