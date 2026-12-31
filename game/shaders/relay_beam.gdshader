// Moving light with no body of its own: lane streams, projector cones, the veil inside the relay, lift columns.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 tint : source_color = vec3(.2,.75,1.);
uniform float power = 1.;
uniform int form = 0;        // 0 lane stream, 1 projector cone, 2 relay veil, 3 lift column, 4 path in the floor, 5 floor glow, 6 round cone
uniform float speed = 1.;    // sign sets the direction
uniform float lines = 14.;
uniform sampler2D scene_z : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 uv=UV;
	vec3 c=vec3(0.);
	vec2 pixel=max(fwidth(uv),vec2(.00001));
	float contact=1.;
	if(form==1 || form==3 || form==6){
		// Reconstruct view-space distance (Forward+, reversed Z). Gentle
		// termination at people and metal without blurring across them.
		float z=textureLod(scene_z,SCREEN_UV,0.).r;
		vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		float gap=VERTEX.z-hit.z/max(hit.w,.000001);
		contact=smoothstep(.0,clamp(-VERTEX.z*.012,.023,.24),gap);
	}
	if(form==0){
		// A trough of light. Bright edges, fine threads along it, and waves that travel the way the lane runs.
		// uv.y runs from the port outward.
		float edge=min(uv.x,1.-uv.x);
		float wx=max(fwidth(uv.x),1e-4);
		float offset=edge-.02;
		float s2=.000032+.095*wx*wx;
		float rail=exp(-.5*offset*offset/s2)*sqrt(.000032/s2)+exp(-edge*34.)*.22;
		float x=uv.x*lines;
		float w=max(fwidth(x),.001);
		float thread=(1.-smoothstep(.02,.02+w,abs(fract(x)-.5)))*min(1.,.06/w);
		float wave=fract(uv.y*15.+TIME*speed*.75);
		wave=speed>0.?1.-wave:wave;
		wave=pow(wave,4.)*(1.-smoothstep(.86,1.,wave))*1.7;
		wave=mix(wave,.24,smoothstep(.011,.057,pixel.y));
		float run=fract(uv.y*2.+TIME*speed*.22);
		run=speed>0.?1.-run:run;
		float surge=.35+pow(run,3.);
		float ends=smoothstep(0.,.16,uv.y)*(1.-smoothstep(.55,1.,uv.y));
		c=tint*ends*(rail*(.16+1.7*wave*surge)+wave*surge*(.16+.5*thread)+thread*.05);
	} else if(form==1){
		float r=abs(uv.x*2.-1.);
		float side=sqrt(max(.0,1.-r*r))*(1.-smoothstep(.6,1.,r));
		float ray=.74+.37*vnoise2(vec2(uv.x*13.,TIME*.28));
		c=tint*side*ray*pow(max(uv.y,0.),1.6)*(.32+.26*exp(-8.*r*r));
	} else if(form==2){
		// uv.x round the ring, uv.y from the relay (0) to the station (1).
		float near=smoothstep(220.,1500.,distance(wp,CAMERA_POSITION_WORLD));
		float a=uv.x*900.;
		float n=1.-abs(2.*vnoise2(vec2(a+vnoise2(vec2(a*.4,uv.y*5.-TIME*.8))*3.4,uv.y*1.6-TIME*.7*speed))-1.);
		float bolt=pow(smoothstep(.55,.99,n),4.)*2.2;
		bolt=mix(bolt,.38,smoothstep(.00028,.0013,pixel.x));
		float ends=exp(-uv.y*5.)+exp(-(1.-uv.y)*6.);
		float swell=.5+.5*vnoise2(vec2(uv.x*40.-TIME*.25,3.));
		float sweep=pow(fract(uv.x*6.-TIME*.055),6.);
		vec3 two=mix(vec3(1.,.10,.58),tint,smoothstep(.12,.72,uv.y+.22*sin(a*.05+TIME*.3)));
		c=two*near*(bolt*(.42+ends)*swell+ends*.18+sweep*(.12+bolt*1.1));
	} else if(form==4){
		// A path in the floor: uv.x across, uv.y in metres along it. Chevrons travel with the walker.
		float w=max(fwidth(uv.y),.002);
		float run=fract((uv.y-abs(uv.x-.5)*.5)/2.2-TIME*.6*speed);
		float mark=smoothstep(.0,.03+w,run)*(1.-smoothstep(.13,.16+w,run));
		float side=1.-smoothstep(.42,.5,abs(uv.x-.5));
		float edge=exp(-(.5-abs(uv.x-.5))*26.);
		float wave=pow(fract(uv.y/16.-TIME*.22*speed),4.);
		float axis=abs(run-.08);
		float core=exp(-613.*axis*axis);
		float chip=abs(fract(uv.y*13.)-.5);
		float dies=mix(.87,.53+.95*exp(-17.*chip*chip),1.-smoothstep(.01,.036,w));
		float lens=mark*(.52+.65*core)*side*min(1.,.21/w);
		c=tint*(edge*dies*(.16+.5*wave)+lens*(.16+.9*wave));
	} else if(form==5){
		// A soft ring on the floor under something that floats.
		float d=(uv.x-.55)/.45;
		c=tint*pow(max(0.,1.-d*d),2.2);
	} else if(form==6){
		// A projector cone, all the way round.
		// Approximate the illuminated chord. Looking tangent to a cone
		// should not reveal a solid glowing wall at its silhouette.
		float chord=abs(dot(NORMAL,VIEW));
		float ray=.67+.41*vnoise2(vec2(uv.x*26.,TIME*.31));
		float dust=.61+.56*vnoise3(wp*1.47+vec3(.0,TIME*.19,.0));
		float axial=uv.y*uv.y*(1.-smoothstep(.947,1.,uv.y));
		c=tint*chord*(.26+.46*chord)*ray*dust*axial;
	} else {
		float side=abs(dot(NORMAL,VIEW));
		float y=uv.y;
		float ring=exp(-(fract(y*5.-TIME*.55*speed)-.5)*(fract(y*5.-TIME*.55*speed)-.5)*420.);
		float streak=pow(vnoise2(vec2(uv.x*46.,y*7.-TIME*2.6*speed)),4.);
		float ends=smoothstep(0.,.03,y)*(1.-smoothstep(.9,1.,y));
		ring=mix(ring,.087,smoothstep(.005,.044,pixel.y));
		c=tint*(.13+side*.31+ring*.58+streak*.87)*sqrt(side)*ends;
	}
	ALBEDO=c*power*contact;
}
