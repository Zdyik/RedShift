shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/air_field.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/lantern_light.gdshaderinc"
uniform sampler2D letters : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D plank : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float wick = .36;
varying vec3 rest;
varying flat vec4 code;

void vertex(){
	code=CUSTOM0;
	rest=VERTEX;
	if(UV2.x>.0){
		float phase=TAU*COLOR.a;
		float reach=UV2.x;
		float drop=UV2.y;
		float silk=1.-step(.01,abs(CUSTOM0.w-.0625));
		float t=drop/max(reach,.1);
		vec3 flow=air_wind(MODEL_MATRIX[3].xz+vec2(phase,-phase),TIME-.24*sqrt(reach)-silk*t*.32,0.);
		vec3 dir=transpose(MODEL_NORMAL_MATRIX)*vec3(flow.x,0.,flow.y);
		float beat=sin(TIME*sqrt(9.81/max(.2,reach))+phase);
		float curl=sin(TIME*4.69+phase-t*5.62);
		float weight=.054+.037*beat+silk*(.11+.068*curl)*t;
		vec3 swing=dir*(weight*drop);
		VERTEX+=swing;
		VERTEX.y+=.5*weight*weight*dot(dir,dir)*drop;
		NORMAL=normalize(NORMAL+vec3(0.,dot(dir,NORMAL)*(weight+silk*t*.22*cos(TIME*4.69+phase-t*5.62)),0.));
	}
}

void fragment(){
	int kind=int(round(code.w*32.));
	vec3 dye=pow(COLOR.rgb,vec3(2.2));
	vec3 paint=dye;
	float rough=code.x;
	float metal=code.y;
	float relief=.0;
	float near=1.-smoothstep(14.,39.,-VERTEX.z);
	if(kind==8){
		vec4 paper=jing_paper(UV,COLOR.a,12.,8.);
		paint*=.84+.41*paper.w-.41*paper.x-.22*paper.y;
		relief=.0017*paper.x+.0022*paper.y;
		EMISSION=jing_shade(UV,dye,abs(dot(VIEW,NORMAL)),wick,COLOR.a,paper);
	}else if(kind==2){
		float tide=vnoise2(UV*vec2(5.,19.)+COLOR.a*71.);
		float hem=jing_stay(UV.x,fwidth(UV.x),.052);
		float stitch=jing_stay(UV.x*32.,fwidth(UV.x)*32.,.23);
		float seam=jing_stay(UV.x,fwidth(UV.x),.036);
		paint*=.73+.52*tide-.19*hem+.14*stitch;
		paint=mix(paint,vec3(.47,.158,.028),max(.0,hem-seam)*.83);
		paint+=vec3(.026,.012,.007)*tide*UV.y;
		BACKLIGHT=paint*.46;
		relief=.00072*hem+.00028*stitch;
	}else if(kind>=3 && kind<=5){
		vec2 grain=vec2(rest.x+rest.z*.83,rest.y*.47);
		float saw=texture(plank,grain*vec2(2.7,.56)).r;
		float grain_ridge=texture(plank,grain*vec2(6.,1.1)).r;
		paint*=.38+1.74*saw+1.98*grain_ridge;
		relief=saw*.006+grain_ridge*.003;
		if(kind==5){
			float drip=vnoise2(grain*vec2(59.,3.4));
			float bare=smoothstep(.33,.79,drip*.57+grain_ridge+.41*saw);
			paint=mix(paint*.62,vec3(.21,.149,.089),bare);
			paint*=.62+.38*smoothstep(.63,1.24,rest.y);
			relief+=.009*bare;
		}
		if(kind==4){
			vec2 run=UV;
			float row=step(1.,run.y);
			float glyph=round(mix(code.x,code.y,row)*255.);
			vec2 grid=vec2(8.,10.);
			vec2 slot=vec2(mod(glyph,8.),floor(glyph/8.));
			vec2 st=(slot+clamp(run-vec2(0.,row),vec2(.03),vec2(.97)))/grid;
			float ink=textureGrad(letters,st,dFdx(run)/grid,dFdy(run)/grid).r;
			float edge=min(min(UV.x,1.-UV.x),min(UV.y,2.-UV.y)+.04);
			float band=jing_stay(edge-.043,fwidth(edge),.009);
			float gilding=max(ink,band)*(1.-smoothstep(.07,.36,length(fwidth(run))));
			paint=mix(paint,vec3(.79,.416,.124)*(.69+saw),gilding);
			metal=.48*gilding;
			rough=.69-.27*gilding;
			relief-=gilding*.0011;
		}
	}else if(kind==6 || kind==7){
		vec3 rock=texture(stone,(rest.xz+rest.y*.81)*.83).rgb;
		if(kind==6){
			paint=mix(dye,rock,.72)*(.54+.46*smoothstep(.0,.46,rest.y));
			relief=rock.g*.021;
		}else{
			float bloom=smoothstep(.07,.25,rock.g);
			paint=mix(paint*(.44+rock.r*2.6),vec3(.042,.103,.079),.74*bloom);
			rough+=.17*bloom;
			metal*=1.-bloom*.66;
			relief=rock.g*.003;
		}
	}else{
		float braid=jing_stay(dot(UV,vec2(18.,-27.)),length(fwidth(UV))*27.,.17);
		paint*=1.-.38*braid;
		relief=-.0014*braid;
	}
	ALBEDO=paint;
	METALLIC=metal;
	ROUGHNESS=rough;
	NORMAL=bump_dd(VERTEX,NORMAL,relief,near);
}
