shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform bool fine=true;
uniform sampler2D pores:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
instance uniform bool flight_batch=false;
varying vec3 rest;
varying flat int region;
varying flat float seed;

void vertex(){
	vec4 step_data=flight_batch?INSTANCE_CUSTOM:vec4(1.32,.82,.25,1.);
	float beat=step_data.x;
	float force=clamp(step_data.y,0.,1.);
	seed=step_data.z;
	region=int(round(UV2.x));
	rest=VERTEX;
	// The bend travels from the shoulders to the tail. Orient each
	// section to the analytic tangent. Shorten projected arc length
	// under load so the tail cannot grow with every stroke.
	float z=UV2.y;
	float h=max(.0,z+.45);
	float u=h*.2;
	float power=.68+.32*force;
	vec2 phase=vec2(beat,beat*.91-2.8+seed*4.2)-vec2(1.73,2.19)*h;
	vec2 sweep=vec2(.02+.72*u-.149*u*u,.044+(.238+.145*u)*smoothstep(.0,.86,h))*power;
	vec2 track=sin(phase)*sweep;
	vec2 slope=power*.2*vec2(.72-.298*u,.145*smoothstep(.0,.86,h))*sin(phase)
		-cos(phase)*sweep*vec2(1.73,2.19);
	float arch=clamp(h/.86,.0,1.);
	slope.y+=power*(.238+.145*u)*(6.*arch*(1.-arch)/.86)*sin(phase.y);
	slope.y*=smoothstep(.0,.52,h);
	float brake=power*power*u*u;
	vec3 forward=normalize(vec3(slope,1.-.331*brake));
	vec3 side=normalize(cross(vec3(.0,1.,.0),forward));
	vec3 top=cross(forward,side);
	mat3 frame=mat3(side,top,forward);
	vec3 p=rest-vec3(.0,.0,z);
	float t=COLOR.a;
	if(region==5||region==6){
		float curl=beat*1.62-4.7*t+z*3.7;
		float span=region==6?.101:.054;
		p.xy+=t*t*span*vec2(sin(curl+rest.x*5.),cos(curl*.8+rest.z*4.));
	}else if(region==9||region==7){
		float ankle=smoothstep(.06,.46,-rest.y);
		float arc=beat*.72-z+2.81*sign(rest.x);
		p.yz+=ankle*vec2(.032*sin(arc),.067*cos(arc));
	}
	VERTEX=frame*p+vec3(track,z-h*.117*brake);
	NORMAL=frame*NORMAL;
	if(step_data.w<.5)VERTEX=vec3(.0);
}

void fragment(){
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	float grit=.55;
	float gloss=.36;
	float ao=1.;
	float reach=length(VERTEX);
	vec2 skin_uv=rest.xz+vec2(.8,1.4)*rest.y;
	vec2 st=skin_uv*vec2(3.8,2.94);
	float patches=vnoise3(rest*15.+seed*189.);
	float grit_map=vnoise3(rest*66.+seed*51.);
	float fine_map=texture(pores,st).r;
	float rough=.6*patches+.27*grit_map+.13*fine_map;
	float micro=fine?.285:.125;
	if(region==0){
		// Staggered scales give way to interlocking ventral plates.
		vec2 chart=UV*vec2(3.11,14.84);
		chart.x+=.5*mod(floor(chart.y),2.);
		vec2 q=fract(chart)-.5;
		float shield=length(vec2(q.x,q.y*.84+.27*q.x*q.x));
		float d=length(fwidth(UV)*vec2(3.11,14.84));
		float sharp=1.-smoothstep(.19,.87,d);
		float edge=(1.-smoothstep(.36,.53,shield))*sharp;
		float under=smoothstep(2.04,2.29,abs(UV.x));
		float seam=abs(fract(UV.y*10.6+.057*cos(4.*UV.x)+.1*rough)-.5);
		float plates=1.-smoothstep(.036,.116,seam);
		paint*=mix(.68+.38*edge,1.-.61*plates*sharp,under);
		paint*=.55+.42*rough+.41*fine_map;
		NORMAL=relief_normal(VERTEX,NORMAL,UV,vec2(.5)+
			mix(vec2(.22*q.x,.47*q.y),vec2(.0,plates*.65),under),.57*sharp);
		grit=.42+.26*under;
	}else if(region==1){
		float lip=UV.y+.117*abs(UV.x);
		float rim=smoothstep(.81,.98,lip);
		float curl=UV.y+.508*UV.x*UV.x;
		float comb=.5+.5*sin(63.*curl+5.*patches);
		float narrow=1.-smoothstep(.03,.17,fwidth(curl));
		float mark=hash13(floor(rest*3.)+seed);
		float streak=.5+.5*sin(UV.x*22.+.44*rough);
		paint=mix(paint,vec3(.116,.182,.189),.29*mark);
		paint=mix(paint,vec3(.27,.184,.083),rim*.62*patches);
		paint*=(.52+.73*rough+.14*streak+.241*comb*narrow)*(.51+.55*lip);
		NORMAL=relief_normal(VERTEX,NORMAL,UV,vec2(.5+.27*UV.x,.5+rim*.337+.056*comb),.62*narrow);
		ao=.66+.34*lip;
		grit=.284+.221*rough;
		gloss=.43;
	}else if(region==3){
		float radius=length(UV);
		float angle=atan(UV.y,UV.x);
		float stroke=.56+.25*sin(51.*angle+rough*4.)+.18*sin(117.*angle);
		float pupil=1.-smoothstep(.36,.45,length(UV*vec2(2.1,.68)));
		float lid=1.-smoothstep(.69,.96,radius);
		paint=mix(vec3(.002,.001,.001),paint*stroke*1.37,(1.-pupil)*lid);
		grit=.13;
		gloss=.72;
		micro=.0;
	}else if(region==4||region==7||region==10){
		float fiber=UV.x*8.+.54*rough;
		float ridge=sin(TAU*fiber)+.57*sin(TAU*3.4*fiber+patches*5.);
		float carve=1.-smoothstep(.21,.86,fwidth(fiber));
		paint*=.39+.89*rough+.136*ridge*carve;
		paint*=mix(vec3(.72,.65,.51),vec3(1.19,1.14,1.07),UV.y);
		NORMAL=relief_normal(VERTEX,NORMAL,UV,vec2(.5+.24*ridge,.49),.72*carve);
		grit=.52+.17*grit_map-.13*UV.y;
	}else if(region==5||region==6){
		float band=UV.x*17.+rough*.44;
		float streak=sin(TAU*band)*(1.-smoothstep(.24,.67,fwidth(UV.x)*17.));
		paint*=.81+.46*rough+.31*streak;
		grit=.56+.14*streak;
		micro=.036;
		BACKLIGHT=paint*.33*smoothstep(.22,.97,UV.y);
	}else{
		// Pebbled, worn scales continue over the muzzle and each digit.
		// Measure cell boundaries in rest space so motion cannot crawl.
		vec2 facing=vec2(rest.x+.895*rest.y,rest.z-.62*rest.y);
		vec2 chart=facing*vec2(87.,54.)+patches*.52;
		vec3 cells=voronoi2(chart);
		float focus=1.-smoothstep(.37,.85,length(fwidth(chart)));
		float lift=smoothstep(.004,.25,cells.y-cells.x);
		float grain=lift*.77+.23*(1.-cells.x);
		float rim=smoothstep(.07,.16,cells.y-cells.x)*(1.-smoothstep(.16,.26,cells.y-cells.x));
		float skin=region==11?.17:1.;
		paint*=.386+.74*rough+.48*fine_map;
		paint*=mix(1.,.37+.81*grain+.35*rim,focus*skin);
		paint=mix(paint,vec3(.47,.33,.16),step(.8,cells.z)*rim*.26*focus*skin);
		NORMAL=bump_dd(VERTEX,NORMAL,grain,.00491*focus*skin);
		grit=.377+.31*rough-.081*rim*focus;
	}
	NORMAL=relief_normal(VERTEX,NORMAL,st,texture(pores,st).rg,micro*(1.-smoothstep(9.,62.,reach)));
	ALBEDO=paint;
	AO=ao;
	SPECULAR=gloss;
	ROUGHNESS=filtered_roughness(grit,NORMAL);
}
