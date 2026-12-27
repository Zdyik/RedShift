shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
uniform sampler2D office_bays : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 code;
varying flat float tenant;
varying flat float wall;
varying flat float phase;
varying flat vec2 border;
varying vec2 grid;

void vertex(){
	code=INSTANCE_CUSTOM;
	int style=int(mod(code.w,8.)+.01)-1;
	phase=mod(floor(code.w/8.),4.);
	code.w=floor(code.w/32.);
	border=vec2(.073,.137);
	if(style==0)border=vec2(.162,.251);
	else if(style==1)border=vec2(.135,.252);
	else if(style==2)border=vec2(.228,.117);
	else if(style==4)border=vec2(.194,.221);
	else if(style==5)border=vec2(.105,.186);
	wall=1.-abs(NORMAL.y);
	bool end=abs(NORMAL.x)>.5;
	float span=length(end?MODEL_MATRIX[2].xyz:MODEL_MATRIX[0].xyz);
	// One pane per real bay, including wide towers. No horizontal windows.
	float bays=max(1.,round(span/3.34));
	grid=(vec2(end?VERTEX.z:VERTEX.x,VERTEX.y)+.5)*vec2(bays,code.w);
	tenant=hash12(vec2(float(INSTANCE_ID)+NORMAL.x*2.+NORMAL.z,code.w+dot(code.rgb,vec3(7.,11.,13.))));
}
void fragment(){
	vec2 px=max(fwidth(grid),vec2(.0001));
	vec2 edge=.5-abs(fract(grid)-.5);
	// Match the mechanical belts as a whole band of addresses switches
	// from separate 3.8 m floor meshes to a single box per tower.
	float level=floor(grid.y);
	bool service=code.w>9. && level>2. && level<code.w-1. && mod(level+phase,6.)<1.;
	vec2 margin=service?vec2(.067,.327):border;
	vec2 pane=smoothstep(margin-px*.58,margin+px*.58,edge);
	// At grazing angles the window columns may disappear long before
	// the horizontal storeys do. Filter each axis separately.
	vec2 blur=smoothstep(vec2(.26),vec2(.76),px);
	pane=mix(pane,vec2(1.)-margin*2.,blur);
	float glass=pane.x*pane.y*wall;
	float far_=max(blur.x,blur.y);
	vec2 seed=hash22(floor(grid)+tenant*41.);
	vec3 lamp=mix(vec3(.17,.092,.042),vec3(.078,.13,.16),seed.y);
	// Retain the floor-to-floor rhythm as clustered pools of light, with
	// smooth interpolation across adjoining bays at subpixel distances.
	float group=vnoise2(grid*vec2(.37,.49)+tenant*21.);
	vec3 light=mix(lamp*smoothstep(.45,.69,seed.x),vec3(.054,.048,.045)*(.12+1.76*group),far_);
	float area=max(px.x,px.y);
	if(area<.37 && wall>.5){
		float col=service?2.+floor(seed.y*2.):floor(seed.y*4.)+2.*step(.5,seed.y);
		vec2 cell=vec2(col,floor(seed.x*6.));
		vec2 pane_uv=clamp(fract(grid),vec2(.103),vec2(.897));
		vec3 room=textureLod(office_bays,(cell+vec2(pane_uv.x,1.-pane_uv.y))/6.,4.).rgb;
		light=mix(light,room*(.46+1.72*seed.x),.86*(1.-smoothstep(.135,.37,area)));
	}
	float crown=smoothstep(code.w-1.24,code.w-.54,grid.y);
	float belt=abs(fract(grid.y*.25+.5)-.5)*4.;
	float beam=1.-smoothstep(.036,.107+px.y*.53,belt);
	vec3 shell=mix(vec3(.061,.065,.069),code.rgb*code.rgb*.704,wall);
	if(service)shell=mix(shell,vec3(.072,.083,.091),.77*wall);
	shell*=1.-.44*beam*min(1.,.38/px.y);
	shell*=.806+.242*group;
	vec3 pane_color=vec3(.011,.019,.031);
	float trans=terrace_transmission(length(VERTEX));
	ALBEDO=mix(shell,pane_color,glass)*trans;
	vec3 glow=mix(shell*.077,light+vec3(.006,.012,.021),glass)+vec3(.032,.024,.017)*crown*wall;
	EMISSION=glow*trans+terrace_scatter(trans);
	ROUGHNESS=mix(.76,.338,glass);
	SPECULAR=mix(.247,.395,glass)*trans;
	METALLIC=.004;
}
