shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
uniform sampler2D felt_d : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D felt_n : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D felt_r : repeat_enable,filter_linear_mipmap;
uniform vec3 saddle : source_color = vec3(.35,.18,.15);
uniform sampler2D fabric_leather_01_n : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D fabric_leather_01_r : repeat_enable,filter_linear_mipmap;
uniform sampler2D fabric_leather_01_d : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 accent : source_color = vec3(.39,.86,.93);
varying vec3 tint;
varying vec4 coat;
varying vec3 piece;
varying vec3 axis;
float sewn(float along,float distance_,float px){
	float hole=abs(fract(along/.0082)-.5);
	float thread=(1.-smoothstep(.22,.39+px*34.,hole))*
		(1.-smoothstep(.00035,.0011+px*.34,abs(distance_)));
	return thread*(1.-smoothstep(.0015,.004,px));
}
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
	float leather=finish_id<4 || finish_id>=11?step(.54,coat.x):0.;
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
	float inset=0.;
	float bounce=1.;
	float pile=0.;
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
	}else if(finish_id==9 || finish_id==10){
		// Soft nonwoven lining with a turned edge. Resolve the broad
		// change in nap separately from the fine threads of the scan.
		uv=piece.xz*2.36;
		float nap=texture(felt_d,uv).g;
		float cloud=texture(felt_d,piece.xz*.37).g;
		d=texture(felt_n,uv).rg;
		r=texture(felt_r,uv).r;
		grain=clamp((nap-.403)*2.59+(cloud-.403)*1.61,-.51,.55);
		micro=(r-.704)*.18;
		pile=.86;
		if(finish_id==9){
			float x=abs(UV.x);
			float width=UV2.x;
			float fold=min(abs(x-width*.787),abs(x-width*.172));
			pressed=1.-smoothstep(.0014,.004+px*.34,fold);
			piping=1.-smoothstep(.00086,.0026+px*.41,abs(fold-.0043));
			thread=sewn(UV.y,fold-.0078,px)*.37;
			// Falloff beneath the visor and at the door aperture.
			float contact=1.-smoothstep(.0,.073,max(UV.y+.556,abs(x-.34)-.229));
			float side=smoothstep(.8,1.,x/width);
			float edge_light=exp(-abs(x-width*.65)*11.);
			bounce=(1.-.67*contact-.24*side)*(.73+.42*edge_light);
		}else{
			float lip=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
			pressed=1.-smoothstep(.001,.003+px,abs(lip-.017));
			thread=sewn(UV.x+UV.y,lip-.021,px)*.55;
			bounce=.81+.27*smoothstep(-.74,-.51,piece.z);
		}
	}else if(finish_id==11){
		// Cut the side panel on the rake of the bolster. The small sewn
		// diamonds are confined to the insert between the two welts.
		float y=UV.y;
		float left=UV.x+.069-.018*sin(y*8.3);
		float right=.063-.024*cos(y*8.1)-UV.x;
		float margin=min(min(left,right),.255-abs(y));
		inset=smoothstep(.0005,.0035+px,margin);
		vec2 bias=vec2(UV.x/.052+y/.097,UV.x/.052-y/.097);
		vec2 gap=abs(fract(bias+.5)-.5);
		float fold=min(gap.x,gap.y)*.045;
		float quilt=1.-smoothstep(.0007,.0048+px,fold);
		pressed=max(1.-smoothstep(.001,.005,abs(margin)),quilt*inset*.68);
		piping=1.-smoothstep(.00061,.0025,abs(margin+.0027));
		thread=max(sewn(y,margin-.0065,px),inset*.43*sewn(y*1.17,fold,px));
		grain=clamp((skin-.092)*3.2,-.28,.32);
		bounce=.65+.45*smoothstep(-.24,.24,y)+.17*inset*(1.-quilt);
		micro=.11*quilt;
	}else if(finish_id==12){
		// Centre armrest, thumb-worn around the latch. The seam returns
		// at both corners rather than being projected onto the sidewall.
		vec2 a=abs(UV)-vec2(.067,.151);
		float lip=length(max(a,vec2(0.)))+min(max(a.x,a.y),0.)-.011;
		pressed=1.-smoothstep(.0008,.0038,abs(lip));
		thread=sewn(UV.x+UV.y,lip+.0056,px);
		micro=-.105*exp(-length(UV-vec2(-.023,-.149))*15.);
		grain=clamp((skin-.092)*3.3,-.34,.31);
		bounce=.74+.42*smoothstep(-.02,.033,piece.y);
	}else if(finish_id==13){
		// Padded belt line. Sew the material where the elbow pad and
		// window channel meet the upper door trim.
		float z=piece.z;
		float edge=abs(abs(piece.x)-.684);
		float joint=abs(z+.261+.41*piece.y);
		if(piece.y>.05){
			pressed=1.-smoothstep(.0007,.0038,edge);
			thread=sewn(z,edge-.005,px)*.64;
			bounce=.58+.76*smoothstep(.66,.726,abs(piece.x));
		}else{
			float rise=smoothstep(-.31,-.04,z);
			pressed=1.-smoothstep(.001,.005,joint);
			thread=sewn(piece.y,joint-.006,px)*.57;
			inset=.58*rise;
			bounce=.68+.51*smoothstep(-.111,.012,piece.y);
			float groove=abs(fract((z+.33*piece.y)/.045)-.5)*.045;
			pressed=max(pressed,(1.-smoothstep(.001,.005,groove))*rise*.53);
		}
		grain=clamp((skin-.09)*3.49,-.31,.3);
	}
	if(finish_id<9 && leather>.5 && max(UV2.x,UV2.y)<1. && max(UV2.x,UV2.y)>.116 && min(UV2.x,UV2.y)>.036){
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
	NORMAL=relief_normal(VERTEX,NORMAL,uv,relief,max(.02,mix(.028,.58,leather)+micro+pile));
	float edge=1.-clamp(dot(VIEW,NORMAL),0.,1.);
	vec3 ray=reflect(-VIEW,NORMAL);
	float strip=pow(max(0.,1.-abs(ray.y-.46)),10.);
	vec3 col=mix(tint,saddle*1.52,.83*inset)*mix(1.,clamp(.44+skin*5.3,.48,1.56),leather);
	col*=bounce;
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
		// Reuse the car's deck probe for tinted mirror glass. Only a
		// lighting approximation, never a second live camera.
		vec3 into=arch_ray(VIEW_MATRIX*MODEL_MATRIX,ray);
		vec3 back=skylight(into,.81);
		float bezel=1.-smoothstep(.00013,.00191,min(UV2.x-abs(UV.x),UV2.y-abs(UV.y)));
		SPECULAR=.79;
		METALLIC=.24;
		ROUGHNESS=.32;
		EMISSION=(back*vec3(.83,1.11,1.23)+vec3(.007,.014,.018))*(1.-.67*bezel);
	}
}
