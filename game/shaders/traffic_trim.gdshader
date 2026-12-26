shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D fabric_leather_01_n : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D fabric_leather_01_r : repeat_enable,filter_linear_mipmap;
uniform sampler2D fabric_leather_01_d : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 accent : source_color = vec3(.39,.86,.93);
varying vec3 tint;
varying vec4 coat;
varying vec3 piece;
varying vec3 axis;
void vertex(){
	tint=pow(COLOR.rgb,vec3(2.2));
	coat=CUSTOM0;
	piece=VERTEX;
	axis=NORMAL;
}
void fragment(){
	// Surface IDs are shared with traffic_cabin.gd. Ordinary glowing
	// strips have ID 1 and must not inherit the wheel's stripe or seam.
	int finish_id=int(coat.w*32.+.5);
	float leather=finish_id<4?step(.54,coat.x):0.;
	bool wheel=finish_id==3;
	bool holes=finish_id==2;
	vec2 metres=wheel?UV:local_chart(piece,axis);
	vec2 uv=metres/.37;
	uv.x+=.44;
	float skin=texture(fabric_leather_01_d,uv).g;
	vec2 d=texture(fabric_leather_01_n,uv).rg;
	float r=texture(fabric_leather_01_r,uv).r;
	// A seam pressed into the hide follows the large flat door and
	// instrument panels. Leave curved fillets and controls untouched.
	float px=max(.0001,length(fwidth(piece)));
	float pressed=0.;
	float piping=0.;
	float thread=0.;
	float puncture=0.;
	float grain=0.;
	float micro=0.;
	float fine=1.-smoothstep(.0011,.004,px);
	if(wheel){
		// Follow the wrap rather than a planar projection. Twin rows of
		// thread cross the turned-in seam on the inside of the grip.
		float y=metres.y-.0523;
		float seam=1.-smoothstep(.0004,.00153+.32*px,abs(y));
		float lacing=abs(fract(metres.x*139.+abs(y)*99.)-.5);
		thread=(1.-smoothstep(.049,.154+px*46.,lacing))*
			(1.-smoothstep(.0024,.0031,abs(y)))*fine;
		pressed=seam*(.33+.67*fine);
		piping=(1.-smoothstep(.0004,.0013+.22*px,abs(abs(y)-.0035)))*fine;
	}
	if(holes||wheel){
		vec2 cell=metres/.0048;
		cell.x+=.5*mod(floor(cell.y),2.);
		puncture=(1.-smoothstep(.081,.239+px*38.,length(fract(cell)-.5)))*fine;
		if(wheel)puncture*=smoothstep(.101,.14,abs(piece.x));
	}
	if(finish_id==4){
		// Herringbone woven webbing with a bound, darker selvedge.
		float warp=sin(UV.x*2700.);
		float weft=sin(1720.*(UV.y+abs(UV.x)*.38));
		grain=.18*(warp+weft)*fine;
		pressed=smoothstep(.018,.022,abs(UV.x))*.8;
		piping=(1.-smoothstep(.0003,.001+px*.45,abs(abs(UV.x)-.017)))*fine;
	}else if(finish_id==5){
		// Clear-coated twill on the centre tunnel. Derive both sides of
		// the console joints from one local chart to keep the lay continuous.
		vec2 woven=vec2(piece.x+piece.z,piece.x-piece.z)*136.;
		float over=mod(floor(woven.x)+floor(woven.y),2.);
		vec2 braid=cos(fract(woven)*6.2831853);
		float fibre=mix(braid.x,braid.y,over);
		grain=(.13*(over-.5)-.28*fibre)*fine;
		micro=.047*fibre*fine;
		pressed=(1.-smoothstep(.059,.077,length(piece.xz-vec2(.004,-.468))))*.81;
	}else if(finish_id==6){
		vec2 hole=UV/.0046;
		hole.x+=.5*mod(floor(hole.y),2.);
		float dist=length(fract(hole)-.5);
		float mesh=1.-smoothstep(.218,.336+px*25.,dist);
		puncture=mix(.31,mesh,fine);
		piping=(1.-smoothstep(.02,.094+px*33.,abs(dist-.34)))*fine;
		grain=.18*cos(length(UV)*96.);
	}else if(finish_id==8){
		grain=clamp((skin-.11)*2.89,-.34,.37);
		micro=.27;
	}
	if(leather>.5 && max(UV2.x,UV2.y)<1. && max(UV2.x,UV2.y)>.116 && min(UV2.x,UV2.y)>.036){
		vec2 lip=UV2-abs(UV);
		float e=min(lip.x,lip.y);
		float sharp=1.-smoothstep(.0018,.008,px);
		pressed=(1.-smoothstep(.0012,.0024+px*.35,abs(e-.009)))*sharp;
		piping=(1.-smoothstep(.001,.0032+px*.35,abs(e-.005)))*sharp;
	}
	vec2 relief=d+vec2(sign(UV.x),-sign(UV.y))*step(UV2-abs(UV),(UV2-abs(UV)).yx)*(piping-pressed)*.15;
	// Linear brushing on the alloy only. Fade below pixel size.
	float brushing=sin(metres.y*4130.+.49*sin(metres.x*47.))*fine*coat.y;
	relief.y+=.061*brushing;
	NORMAL=relief_normal(VERTEX,NORMAL,uv,relief,mix(.028,.58,leather)+micro);
	float edge=1.-clamp(dot(VIEW,NORMAL),0.,1.);
	vec3 ray=reflect(-VIEW,NORMAL);
	float strip=pow(max(0.,1.-abs(ray.y-.46)),10.);
	vec3 col=tint*mix(1.,clamp(.44+skin*5.3,.48,1.56),leather);
	col*=max(.06,1.-.47*pressed+.17*piping-.77*puncture+.07*brushing+grain);
	col=mix(col,vec3(.48,.331,.177),thread*.87);
	if(wheel){
		float top=min(metres.x,abs(1.017876-metres.x));
		float index_strip=1.-smoothstep(.007,.008+px*.52,top);
		col=mix(col,accent*(.6+skin*2.4),index_strip);
	}
	float ambient=clamp(.52+piece.y*.79,.18,.78);
	float lightwell=.53+.39*smoothstep(-.11,.29,piece.y);
	ALBEDO=col*lightwell*(1.-coat.y*.37);
	METALLIC=coat.y;
	ROUGHNESS=filtered_roughness(coat.x+leather*(r-.72)*.59+.095*pressed-.11*piping+.079*brushing+.09*puncture+micro,NORMAL);
	AO=1.-.37*pressed-.41*puncture;
	SPECULAR=.24;
	EMISSION=col*(ambient*.48+coat.z*10.)+vec3(.69,.82,.94)*(.031*edge*edge+.073*strip*coat.y);
	if(finish_id==7){
		// Tinted mirror glass. Use the environment reflection rather
		// than a second viewport for the rear view.
		SPECULAR=.79;
		EMISSION+=vec3(.062,.095,.105)*pow(max(0.,1.-abs(ray.y-.13)),6.);
	}
}
