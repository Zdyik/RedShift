shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/air_field.gdshaderinc"

// All pockets are local ellipsoids. Ray exits come from their back faces,
// so clipping still works when the camera dives into one of the banks.
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D weather_map : repeat_enable, filter_linear_mipmap;
uniform int hour=0;
uniform bool fine=true;
instance uniform vec4 cloud;
instance uniform vec3 bank;
varying vec3 cell;
varying flat vec3 eye;
varying flat vec2 wind;

void vertex(){
	cell=VERTEX;
	eye=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
	vec3 air=air_wind(MODEL_MATRIX[3].xz,TIME*.29,0.);
	wind=air_current(0.)*(.73*sin(TIME*.074+bank.z)+.52*cos(TIME*.051))+air.xy*.17;
}
float field(vec2 p){
	return textureLod(weather_map,p,.0).r;
}
// A cold bank at the base of each pinnacle. ZY drift breaks the outline
// of the waterfall while XZ drift separates billows in the long valley.
vec2 valley(vec3 q, bool spilling){
	vec2 advec=wind*.12+bank.zz;
	vec2 uv=spilling ? vec2(q.x+.38*q.z,q.y+.36*q.z+TIME*.156)*vec2(.46,.21) :
		(q.xz+vec2(q.y*.044,.0))*vec2(.87,.43);
	float head=field(uv-advec);
	float tail=field(uv*2.38+vec2(head*.086,q.z*.091)-advec*1.26);
	float fractal=.694*head+.306*tail;
	float h=spilling ? abs(q.x+.62*(head-.5)+q.y*.257) : abs(q.y+.61*(fractal-.54));
	float density=smoothstep(.271,.725,fractal)*(1.-smoothstep(.015,spilling?.71:.56,h));
	if(spilling && cloud.y>28.){
		// On the flanks of the stone sword two chilled streams divide
		// into narrow fingers above the pass and spread into a low eddy.
		float fall=1.-smoothstep(-.73,.51,q.y);
		float u=q.x+.33*q.z+.21*q.y+.34*(tail-.5)-wind.x*fall*.22;
		float v=q.y+.29*q.z+.42*TIME;
		float split=field(vec2(u*1.93+bank.z,v*.113));
		float filament=field(vec2(u*5.4+.41*split,v*.34+bank.z)-advec*.24);
		float return_flow=field(q.xz*.89+q.y*.064-advec*1.83);
		float finger=smoothstep(.23,.77,split*.52+filament*.48);
		float shoulder=1.-smoothstep(.08,.35+.52*fall,abs(u));
		float cap=finger*shoulder*(.48+.77*head);
		float pool=return_flow*fall*fall*(1.-smoothstep(.17,.89,h));
		density=mix(density,cap,.62-.34*fall)+pool*.57;
		return vec2(density,.32+.47*head+.21*filament+.16*q.y+.23*fall);
	}
	return vec2(density,.19+.55*head+.29*tail+.21*q.y);
}
// Off-axis currents rise from the blade to the jade in the crossguard.
// One curls faster than the other. Broken filaments catch short glints
// where they cross, while the outer vapour disperses into the ravine.
vec2 sword(vec3 q){
	float spread=.079+.182*smoothstep(-.43,.76,q.y);
	vec2 flow=vec2(q.x+.264*q.z,q.y-TIME*.052);
	float f=field(flow*vec2(.64,.34)-wind*.041);
	float g=field((flow+f*.051)*vec2(1.83,.21)+q.z*.043);
	float wave=q.y*6.4-TIME*.36+f*1.47;
	vec2 band=(q.x+.124*(f-.51)+.141*q.z)+vec2(sin(wave),-sin(wave*.847))*(spread+.18*(g-.47));
	float vapour=exp(-q.x*q.x*4.1)*smoothstep(.16,.84,f+.41*g-.15);
	float tide=dot(exp(-band*band*91.),vec2(.74,.83));
	float beam=field(vec2(q.x*2.13+.117*sin(q.y*3.81+TIME*.26)+.19*g+.06*q.z,q.y*.061-TIME*.013));
	float fuel=smoothstep(.28,.79,beam);
	float concentration=exp(-abs(q.x)*5.73);
	float sparks=pow(fuel,3.)*tide*.78;
	return vec2((.409*vapour+tide*(.097+.49*g)+fuel*concentration*1.18)*(.39+.64*smoothstep(-.38,.21,q.y)),
		.19+concentration*.61+sparks+.31*tide+.43*fuel);
}
vec2 glade(vec3 q,bool low){
	if(low){
		float first=field(q.xz*.571-wind*.083);
		float fray=field(q.xz*1.634+q.y*.057+first*.22-wind*.16);
		float h=abs(q.y+.406+.61*(first-.46)+.37*(fray-.5));
		float density=smoothstep(.22,.72,.65*first+.35*fray)*(1.-smoothstep(.0,.489,h));
		return vec2(density,.4+.47*first+.2*fray);
	}
	// A tall crown acts as a moving aperture. Use the slope of the
	// incoming light so the halos shear towards the sunset instead of
	// following the camera. The lower clearing stays open.
	vec2 bearing=hour==0?vec2(1.03,.38):hour==1?vec2(-1.24,-.92):
		hour==2?vec2(.46,-.88):vec2(1.26,-1.1);
	vec2 shaft=q.xz-bearing*q.y*.785;
	vec2 uv=shaft+wind*.018;
	float gnarl=field(uv*.616);
	float leaves=field(uv*1.41+.015*gnarl);
	float aperture=smoothstep(.52,.741,.68*gnarl+.32*leaves);
	// Let just a pair of canopy gaps admit shafts. All shafts share
	// the slant of the key light and disperse above the drier roots.
	vec2 axis=shaft-vec2(hour==1?-.714:.391,-.093);
	float first=1.-smoothstep(.093,.43,length(axis));
	float second=1.-smoothstep(.013,.24,length(axis+vec2(hour==1?-.583:.669,-.336)));
	float clear=smoothstep(.127,.37,length(q.xz));
	float w=clear*(first+.39*second)*(.062+aperture)*(.69+.79*smoothstep(-.51,.19,q.y));
	return vec2(w,.46+.72*gnarl+.44*leaves);
}
void fragment(){
	vec3 ray=normalize(cell-eye);
	vec3 origin=eye/cloud.xyz;
	vec3 travel=ray/cloud.xyz;
	float qa=dot(travel,travel);
	float qb=dot(origin,travel);
	float qc=dot(origin,origin)-1.;
	float core=qb*qb-qa*qc;
	if(core<=0.) discard;
	float start=max(.0,(-qb-sqrt(core))/qa);
	float stop=(-qb+sqrt(core))/qa;
	float z=textureLod(depth_map,SCREEN_UV,.0).r;
	vec4 wall=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	stop=min(stop,length(wall.xyz)/max(.000001,wall.w));
	if(stop<=start)discard;
	int mode=int(cloud.w+.5);
	int count=fine?(mode==2?10:7):5;
	float stride=(stop-start)/float(count);
	float depth=0.;
	float energy=0.;
	for(int i=0;i<count;i++){
		vec3 q=origin+travel*(start+(float(i)+.5)*stride);
		float edge=1.-smoothstep(.365,1.,dot(q,q));
		vec2 density;
		if(mode<2)density=valley(q,mode==0);
		else if(mode==2)density=sword(q);
		else density=glade(q,mode==3);
		depth+=density.x*edge;
		energy+=density.x*edge*density.y;
	}
	float light=energy/max(.0001,depth);
	float intensity=mode<2?.039:mode==2?.048:mode==3?.125:.102;
	float opacity=1.-exp(-stride*depth*intensity);
	vec3 hue;
	if(mode==2){
		vec3 violet=hour==0?vec3(.712,.664,1.16):hour==1?vec3(.88,.393,.71):
			hour==2?vec3(.099,.052,.297):vec3(.414,.51,.849);
		vec3 pearl=hour==0?vec3(1.87,2.029,2.32):hour==1?vec3(2.54,1.75,.87):
			hour==2?vec3(.21,.47,.73):vec3(1.78,1.57,1.68);
		hue=mix(violet,pearl,smoothstep(.62,1.65,light))*(.75+.61*light);
		opacity*=.88;
	}else if(mode==4){
		hue=hour==0?vec3(1.14,1.05,.765):hour==1?vec3(1.51,.764,.318):
			hour==2?vec3(.083,.132,.218):vec3(1.45,1.03,.754);
		hue*=light;
		opacity*=.61*(1.-.61*planet_weather.x);
	}else{
		hue=hour==0?vec3(.49,.672,.803):hour==1?vec3(.882,.514,.36):
			hour==2?vec3(.048,.135,.224):vec3(.654,.722,.785);
		hue*=light;
		if(mode==3){
			opacity*=.64;
			if(hour==1)hue=mix(hue,vec3(.332,.422,.536),.83);
		}
	}
	float fade=1.-smoothstep(.69,1.,length(eye)/bank.y);
	ALBEDO=hue;
	ALPHA=opacity*bank.x*fade;
}
