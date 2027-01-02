shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://worlds/jing/silk_motion.gdshaderinc"
#include "res://worlds/jing/lantern_light.gdshaderinc"

uniform float night = 0.;
uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oak_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oak_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D chips : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mould : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D beams : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D silk : source_color, repeat_disable, filter_linear_mipmap_anisotropic;

varying flat int finish;
varying vec4 stuff;
varying vec3 paint;
varying vec3 local;
varying vec3 axis;

void vertex() {
	finish=int(CUSTOM0.w*32.+.5);
	stuff=vec4(CUSTOM0.xyz,COLOR.a);
	paint=pow(COLOR.rgb,vec3(2.2));
	local=VERTEX;
	axis=NORMAL;
	if (finish==6) {
		// Warp only the free end, with the same gust as the pine canopy.
		float t=UV2.x;
		vec3 flow=air_wind((MODEL_MATRIX*vec4(VERTEX,1.)).xz,TIME-t*.6,0.);
		float wave=4.31*TIME-11.9*t+UV2.y;
		float curl=sin(wave)+.3*sin(1.87*wave+UV.x*11.);
		vec3 bend=vec3(-.35*curl,.43*cos(wave),.75*curl);
		VERTEX+=t*(bend*(.31+.49*flow.z)-vec3(0.,.76*(1.-flow.z),0.));
		NORMAL=normalize(NORMAL+vec3(cos(wave),.31*curl,0.)*t);
	} else if (finish==7) {
		silk_motion(VERTEX,NORMAL,MODEL_MATRIX,inverse(mat3(MODEL_MATRIX)),UV2.y,UV2.x,.23,TIME);
		// Banners hang on the vertical warp, pennants fly along the weft.
		NORMAL=-NORMAL;
	} else if (finish==8) {
		float shift=3.73*float(INSTANCE_ID);
		paint*=vec3(.88+.27*cos(shift),.93+.12*sin(shift),.91+.16*cos(shift*2.));
		float wave=sin(TIME*3.03+local.y*2.46+local.x+shift);
		VERTEX.xz+=vec2(.029,-.019)*wave*UV2.y;
	}
}

void fragment() {
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 c=paint;
	float rough=stuff.x;
	float metal=stuff.y;
	float occ=1.;
	vec3 glow=vec3(0.);
	vec2 p=local_chart(local,axis);
	vec2 shoulder=UV2-abs(UV);
	float bevel=1.-smoothstep(.001,.021,min(shoulder.x,shoulder.y));
	float px=max(.0001,length(fwidth(local)));
	float fine=1.-smoothstep(.012,.057,px);
	float wet=pore_wetness(.37+.42*max(0.,axis.y));
	if(finish<=1){
		// Select a single board from the source scan. Its long grain runs
		// across the walk. The scan's original black gaps never cut a board.
		float seam=fract(stuff.w*19.);
		vec2 st=vec2(.112+floor(seam*8.)*.111+UV.y*.28,UV.x*.63+stuff.w);
		if(finish==1){
			st=vec2(.112+floor(stuff.w*9.)*.111+UV.y*.311,UV.x*.354+seam);
		} else if(UV2.y>UV2.x) {
			st=vec2(.112+floor(seam*8.)*.111+UV.x*.21,UV.y*.65+stuff.w);
		}
		float r=texture(oak_r,st).r;
		vec3 stock=texture(oak,st).rgb;
		float grain=dot(stock,vec3(.39,.46,.15));
		n=relief_normal(VERTEX,n,st,texture(oak_n,st).rg,finish==1?.89:.49);
		if(finish==1){
			float polish=(1.-smoothstep(.34,1.39,abs(local.z)))*max(.0,axis.y);
			vec2 line=vec2(local.x*37.,local.z*1.73);
			float grain_cut=vnoise2(line+st*6.)*.36+vnoise2(line*.24)*.64;
			float track=smoothstep(.25,.63,grain_cut+grain*.71);
			float worn=1.-texture(chips,st.yx*vec2(1.73,2.9)).r;
			c*=vec3(.13)+stock*vec3(7.79,9.63,10.2);
			c*=(.77+.33*polish)*(.71+.39*track-.14*worn*fine);
			rough=.48+.4*r-.098*polish+.093*(1.-track);
			occ=1.-.31*bevel*fine-.16*smoothstep(1.21,1.65,abs(local.z));
		} else {
			float worn=1.-texture(chips,st.yx*1.6).r;
			float raw=worn*(.14+.53*bevel)*fine;
			c=mix(c*(.48+grain*5.5),stock*2.27,raw);
			rough=.25+.33*r+.22*raw;
			occ=1.-.129*bevel*fine;
		}
		c*=1.-wet*.29;
		rough=mix(rough,.239,wet*.79);
	}else if(finish==2){
		vec2 st=p*.483;
		vec3 aggregate=texture(rock,st).rgb;
		c*=.34+aggregate*2.86;
		rough=.67+.23*vnoise2(p*4.1);
		n=relief_normal(VERTEX,n,st,texture(rock_n,st).rg,.91);
		float moss=smoothstep(.36,1.,vnoise2(p*2.3)-.23*local.y);
		c=mix(c,c*vec3(.36,.48,.22),moss*.69);
		occ=1.-.23*bevel*fine;
		c*=1.-.34*wet;
		rough=mix(rough,.282,wet*.88);
	}else if(finish==3 || finish==9){
		vec2 st=p*1.78;
		float salt=texture(oxide,st).g;
		float rub=clamp(.67*salt+.57*bevel*fine,0.,1.);
		float crust=smoothstep(.42,.81,.53*vnoise3(local*13.)+.88*(.69-salt));
		c=mix(c*(.69+.91*rub),vec3(.035,.097,.081),crust*.82);
		n=relief_normal(VERTEX,n,st,texture(rock_n,st).rg,.252);
		rough=.51-.237*rub+.23*crust-.082*wet;
		metal=.74-.44*crust;
		if(finish==9){
			vec4 wax=texture(mould,UV2);
			float high=clamp((wax.b-.5)*2.3+wax.a,0.,1.)*fine;
			n=relief_normal(VERTEX,n,UV2,wax.rg,.77*fine);
			c=mix(c*(.57+.78*wax.b),vec3(.349,.187,.063),high*.84);
			rough+=.08-.16*high;
			occ=.68+.32*wax.b;
		}
	}else if(finish==4){
		vec2 st=vec2(UV.x/1.437,UV.y/.7+.5);
		vec4 paper=jing_paper(st,.71,18.,8.);
		vec3 shade=jing_shade(st,c,abs(dot(VIEW,n)),.89,.71,paper);
		glow=shade*(.76+night*2.74)*jing_wick(local.x);
		c*=.76-.27*paper.x;
	}else if(finish==5){
		c=texture(beams,UV).rgb;
	}else if(finish==6 || finish==7){
		vec3 cloth=texture(silk,UV).rgb;
		float thread=1.-smoothstep(.001,.018,abs(UV.x-.764));
		c=mix(cloth*vec3(.59,1.63,1.86),vec3(.43,.22,.046),thread*.37);
		c*=1.-wet*.14;
		rough=.69-.17*wet;
	}else if(finish==8){
		float vein=(1.-smoothstep(.013,.106,abs(UV.y)))*fine;
		c*=.77+.39*UV.x+.35*vein;
		glow=c*.122;
		rough=.55-.166*wet;
	}else if(finish==10){
		// The braid follows the circular section. Fade its individual
		// fibres before the cord itself narrows to a single pixel.
		float radius=stuff.w>.2?.262:.149;
		float twist=UV.x*5./radius+local.y*5.+local.x*6.+local.z*4.;
		float strand=cos(twist)*(1.-smoothstep(.31,2.85,fwidth(twist)));
		c*=.9+.2*strand+.13*fine*(vnoise3(local*41.)-.5)-.24*wet;
		rough=.71-.23*wet-.06*strand;
	}
	ALBEDO=c;
	ROUGHNESS=filtered_roughness(rough,n);
	METALLIC=metal;
	NORMAL=n;
	AO=occ;
	EMISSION=glow;
}
