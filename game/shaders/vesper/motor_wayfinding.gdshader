shader_type spatial;
// Extruded aluminium, painted frame, retroreflective film and screened
// lettering share one draw. UVs are sign-local metres on the film and ink.
uniform sampler2D metal_stock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scratches : filter_linear_mipmap, repeat_enable;
uniform sampler2D oxide : source_color, filter_linear_mipmap, repeat_enable;
varying flat vec4 finish;
varying vec3 local;
varying vec3 axis;
void vertex(){
	finish=CUSTOM0;
	local=VERTEX;
	axis=NORMAL;
}
float periodic(float a,float step_m){
	return abs(mod(a+step_m*.5,step_m)-step_m*.5);
}
void fragment(){
	int kind=int(round(finish.w*32.));
	vec3 dye=pow(COLOR.rgb,vec3(2.2));
	vec2 chart=abs(axis.y)>.82?local.xz:(abs(axis.x)>.82?local.zy:local.xy);
	float px=max(.0001,.56*length(fwidth(local)));
	float sharp=1.-smoothstep(.005,.045,px);
	float nv=max(.0,dot(NORMAL,VIEW));
	float oil=texture(scratches,chart*vec2(.281,.461)).r;
	float wash=texture(oxide,chart*vec2(.43,.085)).r;
	float scrub=texture(metal_stock,chart*.37).r;
	vec3 tint=dye;
	float rough=finish.x;
	float metal=finish.y;
	vec3 emit=vec3(.0);
	if(kind==3 || kind==4){
		vec2 halfsize=UV2;
		vec2 q=UV;
		vec2 gap=halfsize-abs(q);
		float lip=min(gap.x,gap.y);
		float border=length(max(abs(q)-halfsize+.15,vec2(0.)))-.091;
		float edge=1.-smoothstep(.013-px,.013+px,abs(border));
		float joint=1.-smoothstep(.003-px,.003+px,periodic(q.y+.12,.322));
		float bead=sin(q.x*745.)*sin(q.y*644.+q.x*372.)*sharp;
		float light=exp2(-2.47*gap.y*gap.y-1.1*pow(periodic(q.x,1.72),2.))*smoothstep(-.4,.75,q.y);
		float drip=texture(oxide,vec2(q.x*.75,q.y*.16)).g;
		float patina=clamp(.27*wash+(.21+.59*(1.-smoothstep(.0,.23,lip)))*(.93-oil)+.19*drip,.0,.61);
		float v=clamp(.83+.21*oil+.34*scrub+.073*bead-.16*joint*sharp,.38,1.23);
		bool typeface=kind==4;
		if(!typeface){
			tint=mix(dye,vec3(.7,.78,.73),edge*(1.-smoothstep(.025,.106,px)));
		}
		// Thin film is brightest head-on. Shielded downlights wash its
		// top edge and the white letters return much more than the base.
		tint*=v*(1.-patina);
		float retro=.052+.29*pow(nv,6.)+.83*light;
		float edge_soil=1.-smoothstep(.07,.34,lip);
		tint*=1.-.16*edge_soil-.14*joint*sharp;
		emit=tint*(retro*(typeface?1.6:.68)+.07);
		metal=.082;
		rough=.45+.17*patina-.124*nv;
		AO=.71+.29*smoothstep(.0,.064,lip);
	}else if(kind==5){
		float stripe=sin(local.x*170.+local.z*170.);
		emit=dye*(.52+.48*nv)*(.83+.21*oil+.21*sharp*stripe)*finish.z*9.;
		tint*=.29;
	}else{
		float age=smoothstep(.19,.48,wash)*(.13+.26*(1.-oil));
		tint=mix(dye*(.53+.54*oil+.9*scrub),vec3(.157,.073,.029),age);
		tint+=vec3(.011,.019,.026)*pow(1.-nv,3.);
		rough+=.24*(oil-.6)+.18*age;
		metal*=1.-age;
	}
	ALBEDO=tint;
	ROUGHNESS=clamp(rough,.16,.91);
	METALLIC=metal;
	EMISSION=emit;
	RADIANCE=vec4(vec3(.045,.066,.082),.8-.38*nv);
}
