// Moving light with no body of its own: lane streams, projector cones, the veil inside the relay, lift columns.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 tint : source_color = vec3(.2,.75,1.);
uniform float power = 1.;
uniform int form = 0;        // 0 lane stream, 1 projector cone, 2 relay veil, 3 lift column, 4 path in the floor, 5 floor glow, 6 round cone
uniform float speed = 1.;    // sign sets the direction
uniform float lines = 14.;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 uv=UV;
	vec3 c=vec3(0.);
	if(form==0){
		// A trough of light. Bright edges, fine threads along it, and waves that travel the way the lane runs.
		// uv.y runs from the port outward.
		float edge=min(uv.x,1.-uv.x);
		float wx=max(fwidth(uv.x),1e-4);
		float rail=(1.-smoothstep(.006,.006+wx,abs(edge-.02)))*min(1.,.012/wx+.2)+exp(-edge*34.)*.22;
		float x=uv.x*lines;
		float w=max(fwidth(x),.001);
		float thread=(1.-smoothstep(.02,.02+w,abs(fract(x)-.5)))*min(1.,.06/w);
		float wave=fract(uv.y*15.+TIME*speed*.75);
		wave=speed>0.?1.-wave:wave;
		wave=pow(wave,4.)*smoothstep(1.,.86,wave)*1.7;
		float run=fract(uv.y*2.+TIME*speed*.22);
		run=speed>0.?1.-run:run;
		float surge=.35+pow(run,3.);
		float ends=smoothstep(0.,.16,uv.y)*smoothstep(1.,.55,uv.y);
		c=tint*ends*(rail*(.16+1.7*wave*surge)+wave*surge*(.16+.5*thread)+thread*.05);
	} else if(form==1){
		float side=smoothstep(0.,.3,uv.x)*smoothstep(1.,.7,uv.x);
		float ray=.55+.45*vnoise2(vec2(uv.x*26.,TIME*.4));
		c=tint*side*ray*pow(max(uv.y,0.),1.6)*.5;
	} else if(form==2){
		// uv.x round the ring, uv.y from the relay (0) to the station (1).
		float near=smoothstep(220.,1500.,distance(wp,CAMERA_POSITION_WORLD));
		float a=uv.x*900.;
		float n=1.-abs(2.*vnoise2(vec2(a+vnoise2(vec2(a*.4,uv.y*5.-TIME*.8))*3.4,uv.y*1.6-TIME*.7*speed))-1.);
		float bolt=pow(smoothstep(.55,.99,n),4.)*2.2;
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
		float side=smoothstep(.5,.42,abs(uv.x-.5));
		float edge=exp(-(.5-abs(uv.x-.5))*26.);
		float wave=pow(fract(uv.y/16.-TIME*.22*speed),4.);
		c=tint*(edge*(.16+.5*wave)+mark*side*(.16+.9*wave));
	} else if(form==5){
		// A soft ring on the floor under something that floats.
		float d=(uv.x-.55)/.45;
		c=tint*pow(max(0.,1.-d*d),2.2);
	} else if(form==6){
		// A projector cone, all the way round.
		float side=pow(clamp(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),0.,1.),1.5);
		float ray=.35+.65*vnoise2(vec2(uv.x*60.,TIME*.5));
		c=tint*(.12+side)*ray*pow(max(uv.y,0.),1.3);
	} else {
		float side=1.-pow(abs(dot(normalize(NORMAL),normalize(VIEW))),.7);
		float y=uv.y;
		float ring=exp(-(fract(y*5.-TIME*.55*speed)-.5)*(fract(y*5.-TIME*.55*speed)-.5)*420.);
		float streak=pow(vnoise2(vec2(uv.x*46.,y*7.-TIME*2.6*speed)),4.);
		float ends=smoothstep(0.,.03,y)*smoothstep(1.,.9,y);
		c=tint*(side*.32+ring*.85+streak*1.1)*ends;
	}
	ALBEDO=c*power;
}
