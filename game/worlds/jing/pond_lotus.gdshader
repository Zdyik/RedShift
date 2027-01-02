shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air_field.gdshaderinc"
#include "res://worlds/jing/river_level.gdshaderinc"
#include "res://worlds/jing/bank_film.gdshaderinc"
uniform float waterline=.311;
varying flat int part;
varying flat float age;
varying vec3 dye;

void vertex(){
	part=int(round(CUSTOM0.w*32.));
	// Keep the cultivar and layout stable across 512 m origin changes.
	// The canal shares a route with boats, so only turn the garden colonies.
	float cultivar=hash12(mod(round(MODEL_MATRIX[3].xz*4.),vec2(2048.)));
	if(waterline>.307 && cultivar>.5){
		VERTEX.xz=-VERTEX.xz;
		NORMAL.xz=-NORMAL.xz;
	}
	age=fract(UV2.x+.61*cultivar);
	dye=pow(COLOR.rgb,vec3(2.2));
	if(part==1)dye*=mix(vec3(.78,.91,1.13),vec3(1.24,1.03,.78),cultivar);
	if(part==2)dye=mix(dye,vec3(.861,.804,.712),.57*smoothstep(.58,.89,cultivar));
	vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	float h=max(VERTEX.y-waterline,0.);
	vec3 wind=air_wind(p,TIME,0.); // local stems share the courtyard gust
	float flick=sin(3.12*TIME+age*TAU+dot(p,vec2(38.,56.)*(TAU/512.)));
	float r=part==1 ? dot(UV,UV) : 0.;
	float afloat=part==1 ? 1.-UV2.y : 0.;
	vec2 lean=wind.xy*(.112*h*h+.014*r*afloat);
	VERTEX.xz+=vec2(dot(MODEL_MATRIX[0].xz,lean),dot(MODEL_MATRIX[2].xz,lean));
	VERTEX.y+=r*(.002+.0045*UV2.y)*flick*(.51+wind.z*.45);
	if(waterline<.001){
		// On the river the petiole ends in the riverbed. The crown follows
		// the same height and wake as the ferry, per vertex along its lip.
		float root=1.-smoothstep(-.68,-.33,VERTEX.y);
		VERTEX.y-=root*max(.0,INSTANCE_CUSTOM.r-.68);
		vec2 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
		VERTEX.y+=(1.-root)*level_at(world,0.);
		if(afloat>.5){
			vec2 at=world+river_grid.xy;
			vec2 distance_to_grid=abs(at-river_grid.zw);
			float fade=1.-smoothstep(16.,23.,max(distance_to_grid.x,distance_to_grid.y));
			vec2 slope;
			surface_swell(at,slope);
			slope=slope*fade-wake_slope(at);
			NORMAL=normalize(NORMAL+vec3(dot(MODEL_MATRIX[0].xz,slope),0.,dot(MODEL_MATRIX[2].xz,slope)));
		}
	}
}

void fragment(){
	vec3 n=dot(NORMAL,VIEW)<0. ? -NORMAL : NORMAL;
	float near=1.-smoothstep(5.,21.,length(VERTEX));
	vec3 c=dye;
	float rough=.58;
	float thin=.17;
	float height=0.;
	float gloss=0.;
	if(part==1){
		float r=length(UV);
		vec2 p=UV+age*13.;
		float fleck=mix(.5,vnoise2(p*43.),near);
		float stain=vnoise2(p*5.3);
		float edge=smoothstep(.918,1.,r+.04*(fleck-.51));
		// Unequal forks branch from the same peltate centre as the stalk.
		float a=atan(UV.y,UV.x+.000001)/TAU;
		float sector=abs(fract(16.*a+.126*stain+.5)-.5);
		float px=max(.0001,length(fwidth(UV)));
		float rib=(1.-smoothstep(.002,.019+px,sector*r))*smoothstep(.01,.06,r);
		float branch=abs(fract(9.*r-1.7*sector+.23*stain)-.5);
		float detail=1.-smoothstep(.004,.018,px);
		float fork=(1.-smoothstep(.007,.076,branch))*(1.-smoothstep(.24,.51,sector));
		float veins=near*(rib+.52*fork*detail);
		float film=edge*(.38+.52*fleck)*(1.-UV2.y);
		float scar=smoothstep(.69,.86,.66*fleck+.34*stain);
		c*=.54+.59*stain+.28*fleck;
		c*=.81+.21*r-.32*film;
		c+=vec3(.062,.074,.026)*veins;
		c=mix(c,vec3(.18,.092,.021),clamp(.74*scar+.24*edge,0.,1.));
		height=.00043*veins+.00019*fleck+.00069*stain;
		rough=.41+.19*fleck-.16*film;
		thin=.28+.22*edge-.12*rib;
		vec2 cell=p*6.34;
		vec4 lens=deposit(cell,.56*length(fwidth(cell)),.1+.69*planet_weather.x,0.,1.37);
		lens*=detail*(1.-edge)*smoothstep(.19,.68,stain);
		height+=.0042*sqrt(max(0.,lens.z*lens.z-dot(lens.xy,lens.xy)));
		gloss=lens.z;
		rough=mix(rough,.065,gloss);
		c*=1.-.52*gloss+max(.0,lens.y);
	}else if(part==2){
		float line=sin(43.*UV.x+3.*UV.y);
		vec3 root=vec3(.62,.334,.126);
		c=mix(root,vec3(.92,.73,.615),smoothstep(.03,.42,UV.y));
		c=mix(c,dye,smoothstep(.31,.84,UV.y));
		c=mix(c,vec3(.712,.128,.215),smoothstep(.77,1.,UV.y)*.69);
		c*=.71+.24*UV.y+.052*near*line;
		thin=.58;
		height=.000088*line;
	}
	NORMAL=bump_dd(VERTEX,n,height,near);
	ALBEDO=c;
	ROUGHNESS=rough;
	SPECULAR=.31+.12*gloss;
	CLEARCOAT=gloss;
	CLEARCOAT_ROUGHNESS=.078;
	BACKLIGHT=c*vec3(1.,.86,.66)*thin;
}
