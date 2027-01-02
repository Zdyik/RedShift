shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "workshop.gdshaderinc"
uniform sampler2D casting : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mould : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int hour=0;
instance uniform bool suspended=false;
varying vec3 p;
varying vec3 axis;
varying flat int kind;
varying flat vec2 finish;

void vertex(){
	p=VERTEX;
	axis=abs(NORMAL);
	kind=int(round(CUSTOM0.w*32.));
	finish=CUSTOM0.xy;
	if(suspended){
		float yaw=.115*sin(TIME*.48)+.057*sin(TIME*.206+.33);
		mat2 turn=mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)));
		VERTEX.xz=turn*VERTEX.xz;
		NORMAL.xz=turn*NORMAL.xz;
		VERTEX.y+=.078*sin(TIME*1.09)+.024*sin(TIME*.64);
	}
}

void fragment(){
	vec2 plane=axis.y>.72?p.xz:(axis.x>axis.z?p.zy:p.xy);
	float scale=length(MODEL_MATRIX[0].xyz);
	float screen_size=length(fwidth(p));
	float close=1.-smoothstep(.009,.085,screen_size);
	float day=hour==2?.135:(hour==1?.56:(hour==3?.71:1.));
	float oxide=texture(wear,plane*.86).r;
	float pores=texture(wear,plane*4.97).g;
	vec3 col=pow(COLOR.rgb,vec3(2.2));
	float rough=finish.r;
	float relief=.0;
	float pit=texture(casting,plane*1.54).g;
	float speckle=texture(casting,plane*5.52+vec2(.68,.31)).b;
	float metal=finish.g;
	vec3 accent=vec3(0.);
	vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	// A low frequency sky/ground fill across opposing facets. The narrow
	// glint changes with view, not the camera's screen-space coordinates.
	float sky=smoothstep(-.25,.55,r.y+.38*r.x);
	float catchlight=pow(max(0.,1.-abs(.83*r.y+.42*r.x-.28*r.z+.023*p.y)),11.);
	float sheen=day*(.13+.49*sky+.71*catchlight);
	if(kind<=2){
		vec2 grain=vec2(p.x*24.,p.y*3.71);
		float knot=vnoise2(grain)+.49*vnoise2(grain*2.6+7.);
		float grain_line=p.x*348.+16.*knot+2.36*oxide;
		float folded=sin(grain_line)*exp(-.21*fwidth(grain_line));
		float polish=texture(wear,p.xy*vec2(26.,.52)).r;
		float shadow=1.-.47*smoothstep(6.55,7.22,p.y);
		float cloud=vnoise2(grain*.61+knot);
		float streak=texture(casting,p.xy*vec2(3.8,.094)).g;
		float pattern=.49+.39*(polish-.5)+.126*folded+.21*(knot-.7)+.45*cloud+.76*streak+.54*pit;
		relief=.00046*streak+.00016*folded+.00014*pit;
		col*=mix(1.,pattern,close)*shadow;
		if(kind==0)col*=.71;
		if(kind==1)col*=.77;
		if(kind==2)col*=.83;
		rough+=close*(.15*(polish-.48)+.024*folded);
		accent=col*(.11+sheen)*shadow;
		if(kind==2){
			// Sweep down the cutting edge. The spine and the flats stay dark.
			float pass=abs(fract(.061*TIME+.063*p.y+.18*sign(p.x)+.041*r.x)-.5);
			float flash=exp(-4920.*pass*pass);
			accent+=vec3(.64,.79,1.)*( .094+day*.074+flash*(1.29+1.67*day));
		}
	}else if(kind==8){
		col=vec3(.019,.027,.044)*(.61+pit+pores*.5);
		rough=.46+.08*pores;
		metal=.68;
		accent=col*(.21+sheen);
	}else if(kind==6){
		vec3 q=p*vec3(23.,15.,22.);
		float cloud=fbm2(q.xy+q.z*.72+oxide,4);
		float vein=smoothstep(.53,.77,cloud);
		col=mix(vec3(.004,.037,.039),vec3(.14,.38,.31),vein*.71+.34*pit+.095*pores);
		rough+=.08*(pores-.5);
		relief=.00024*pit;
		accent=col*(.49+.31*sheen+.13*sin(TIME*.96));
	}else if(kind==7){
		vec2 cords=vec2(atan(p.z,p.x)*9.,p.y*135.);
		float twill=sin(cords.x+cords.y)*sin(cords.x-cords.y);
		vec2 thread=vec2(cords.x*6.+cords.y*3.,cords.x*6.-cords.y*3.);
		vec2 strand=sin(thread)*(1.-smoothstep(vec2(.8),vec2(3.),fwidth(thread)));
		float braid=strand.x*strand.y;
		col*=.16+speckle*2.13+pit*1.2+close*(.084*twill+.33*braid);
		relief=.00057*pit+.00065*close*braid;
		rough+=.12*pores;
	}else{
		vec2 st=plane+vec2(.31,-.19)*p.z;
		bool body=kind==3;
		float rub=body?.16:(kind==5?.94:.67);
		float spot=vnoise3(p*vec3(14.,22.,21.));
		float crust=smoothstep(.69,1.11,spot+.39*pores+.61*pit-.24*rub);
		bronze_skin(st*1.19,rub,.97,col,rough,metal,relief);
		if(body){
			// A second, shallow impression under the separately cast wires.
			vec2 q=vec2(abs(st.x)*1.37,(p.y-7.09)*2.16+.23*p.z);
			vec4 stamp=textureGrad(mould,abs(fract(q*.5)*2.-1.),dFdx(q),dFdy(q));
			float cut=max(0.,.52-stamp.b);
			col*=.61+stamp.a*.46-.74*cut;
			relief+=.00165*stamp.a-.004*cut;
			rough+=.15*cut;
		}
		col*=.43+.44*spot+.98*pit+.95*speckle;
		col=mix(col,vec3(.026,.064,.056),crust*(1.-rub)*.81);
		rough+=.13*crust+.21*(pores-.5)-.18*pit;
		metal-=.34*crust*(1.-rub);
		relief+=.00188*pit+.00055*speckle+.00024*pores;
		accent=col*(.053+sheen*(body?.47:.64));
		if(kind==5 && abs(p.x)<.027 && p.y<6.53)
			accent+=vec3(.8,.55,.27)*(.29+.36*pow(.5+.5*sin(4.7*p.y+TIME*1.8),6.));
	}
	NORMAL=bump_dd(VERTEX,NORMAL,relief*scale,.86*close);
	ALBEDO=col;
	EMISSION=accent;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.148,.88);
}
