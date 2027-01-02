shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://worlds/jing/silk_motion.gdshaderinc"
uniform sampler2D letter : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 characters;
uniform sampler2D oak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oxide : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D silk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float night=0.;
varying vec3 pos;
varying vec3 axis;
varying vec4 finish;
void vertex(){
	pos=VERTEX;
	axis=NORMAL;
	finish=CUSTOM0;
	if(int(round(CUSTOM0.w*32.))==4)
		silk_motion(VERTEX,NORMAL,MODEL_MATRIX,inverse(mat3(MODEL_MATRIX)),UV2.y,UV2.x,.27,TIME);
}
void fragment(){
	int kind=int(round(finish.w*32.));
	vec3 tint=pow(COLOR.rgb,vec3(2.2));
	float metal=finish.y;
	float rough=finish.x;
	float glow=finish.z*12.;
	vec2 chart=local_chart(pos,axis);
	vec2 st=chart*1.39;
	vec3 fleck=texture(rock,st).rgb;
	float cut=texture(oxide,chart*vec2(2.37,.91)).g;
	float age=smoothstep(.345,.709,cut+.61*fleck.g);
	vec3 lit=vec3(0.);
	if(kind==7){
		// A broken, granular patina interrupts the bronze on sheltered faces.
		float tarnish=age*(.28+.67*smoothstep(.07,.248,fleck.g));
		tint=mix(tint*clamp(.57+cut,.56,1.24),vec3(.039,.112,.087),tarnish*.84);
		metal*=1.-.78*tarnish;
		rough+=.24*tarnish+.144*cut-.09;
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(rock_n,st).rg,.24);
		lit=vec3(1.,.609,.238)*glow*(.39+night*.74)*(.65+.46*cut);
	}else if(kind==1){
		vec3 mote=texture(rock,pos.xz*.37).rgb;
		tint*=clamp(.25+fleck*1.87+1.52*mote,vec3(.31),vec3(1.28));
		tint=mix(tint,vec3(.05,.061,.022),smoothstep(.18,.39,mote.g)*.51);
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(rock_n,st).rg,.73);
		rough+=.139*age;
	}else if(kind==2 || kind==3){
		vec2 board=chart*vec2(.32,.5);
		vec3 fibre=texture(oak,board).rgb;
		tint*=clamp(.66+1.77*fibre,vec3(.46),vec3(1.7));
		tint=mix(tint,fibre,.48*smoothstep(.23,.53,fleck.r)*age);
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(rock_n,st).rg,.19);
		if(kind==3){
			// Use the atlas itself, not a raster of the concept painting.
			vec2 run=UV*vec2(.835,-.893)+vec2(1.5,.5);
			int index=int(clamp(floor(run.x),0.,2.));
			float slot=characters[index];
			vec2 grid=vec2(8.,10.);
			vec2 center=vec2(mod(slot,grid.x),floor(slot/grid.x));
			vec2 tc=(center+clamp(run-vec2(float(index),0.),vec2(.015),vec2(.985)))/grid;
			vec2 dx=dFdx(run)/grid, dy=dFdy(run)/grid;
			float ink=textureGrad(letter,tc,dx,dy).r;
			float edge=textureGrad(letter,tc+vec2(.0011,.0011),dx,dy).r;
			float chip=smoothstep(.42,.65,texture(oxide,UV*vec2(1.8,3.7)).g+.48*fleck.r);
			float gild=smoothstep(.12,.68,ink)*(1.-.51*chip);
			tint+=vec3(.042,.029,.017)*smoothstep(.16,.39,cut+fleck.r*.52);
			tint+=vec3(.012,.018,.017)*(.42+fibre*1.34);
			tint=mix(tint,vec3(.95,.592,.185)*(.72+.51*cut),gild);
			tint+=vec3(.32,.221,.06)*max(ink-edge,0.);
			metal=mix(metal,.55,gild);
			rough=mix(rough,.39,gild);
			lit=vec3(.44,.244,.061)*gild*(.51+.27*night)+tint*.084;
		}
	}else if(kind==4){
		vec2 woven=vec2(.753+.244*UV.x,.006+.988*UV.y);
		vec3 embroidery=texture(silk,woven).rgb;
		float thread=smoothstep(.07,.254,embroidery.r);
		tint=mix(embroidery*vec3(.42,1.12,1.22),embroidery*vec3(1.45,1.24,.9),thread);
		tint*=.8+cut*.41;
		rough=.79-.34*thread;
		metal=.29*thread;
		if(!FRONT_FACING) NORMAL=-NORMAL;
		NORMAL=relief_normal(VERTEX,NORMAL,st,texture(rock_n,st).rg,.18);
		lit=tint*(.13-.058*night);
		BACKLIGHT=tint*.49;
	}else if(kind==5){
		tint*=.73+fleck*1.54;
		lit=tint*glow*(.55+1.11*night);
	}else{
		float strength=.5+night*2.;
		lit=vec3(1.,.432,.099)*strength*(.92+.2*cut+.036*sin(TIME*4.+pos.x));
	}
	ALBEDO=tint;
	METALLIC=metal;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	EMISSION=lit;
}
