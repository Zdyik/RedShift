shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
uniform int service;
varying flat int part;
varying vec3 flux;
varying float gain;
void vertex(){
	part=int(round(CUSTOM0.w*32.));
	flux=pow(COLOR.rgb,vec3(2.2));
	gain=1.;
	if(part==5 || part==6){
		bool main_disc=part==5;
		float theta=TAU*fract(TIME*(main_disc?290.:1400.)/60.)+float(service)*2.17;
		mat2 spin=mat2(vec2(cos(theta),-sin(theta)),vec2(sin(theta),cos(theta)));
		if(main_disc){
			VERTEX.xz=spin*(VERTEX.xz+vec2(0.,.45))-vec2(0.,.45);
		}else{
			VERTEX.zy=spin*(VERTEX.zy-vec2(8.42,1.36))+vec2(8.42,1.36);
		}
	}else{
		vec3 source=VERTEX-vec3(UV,0.);
		vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-source;
		float d=length(eye);
		vec3 from=normalize(eye);
		float size=1.+min(3.2,d*.0047);
		gain=1./sqrt(size);
		if(part==9)gain*=.08+.92*smoothstep(.32,.947,dot(from,vec3(0.,-.39,-.92)));
		VERTEX=source+mat3(inverse(MODELVIEW_MATRIX))*vec3(UV*size,UV2.x*.162);
	}
}
void fragment(){
	if(part==5 || part==6){
		// Angular overlap of the projected chord and exposed sweep. The
		// inboard region has a longer dwell time than the outboard tip.
		float width=UV2.x;
		float shutter=UV2.y;
		float arc=abs(UV.y);
		float coverage=clamp((width+shutter-arc)/(2.*shutter),0.,min(1.,width/shutter));
		float core=1.-smoothstep(.12*width,width,arc);
		float tip=smoothstep(.93,.946,UV.x)+.75*(1.-smoothstep(.006,.017,abs(UV.x-.901)));
		vec3 accent=part==5?vec3(.69,.494,.112):vec3(.728,.12,.035);
		ALBEDO=mix(vec3(.027,.037,.051),accent,tip)+vec3(.066,.078,.089)*core;
		ALPHA=min(1.,coverage*.79+core*.259);
	}else{
		vec2 p=UV/UV2;
		float phase=fract(TIME*.92+float(service)*.273);
		float blink=exp2(-950.*pow(abs(phase-.192),2.))+exp2(-1410.*pow(abs(phase-.378),2.));
		float gate=part==8?.016+blink:1.;
		float r2=dot(p,p);
		float hot=exp2(-136.*r2);
		float fog=exp2(-8.*r2);
		float flare=exp2(-abs(p.y)*54.-abs(p.x)*3.5);
		ALBEDO=flux*(1.+8.*hot+2.8*flare)+vec3(.73*hot);
		ALPHA=clamp((hot+.217*fog+.379*flare)*gain*gate,0.,1.);
	}
}
