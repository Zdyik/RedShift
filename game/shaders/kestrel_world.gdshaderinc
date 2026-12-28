#include "res://shaders/common.gdshaderinc"

// The flight computer and the physical orbital body share a planet-fixed
// coordinate system. The terminator and highlights move independently.
vec3 air_color(int id) {
	return id==0 ? vec3(.29,.64,1.) : (id==1 ? vec3(.20,.83,.99) : (id==2 ? vec3(.94,.69,.43) : vec3(.62,.8,1.)));
}
float sampled_dust(float r,float span) {
	float disks=smoothstep(1.21,1.24,r)*(1.-smoothstep(1.77,1.96,r));
	float detail=1.-smoothstep(.002,.008,span);
	float bands=.39+.32*fbm2(vec2(r*41.,.31),3)+.16*mix(.5,fbm2(vec2(r*155.,.31),3),detail);
	bands+=.074*sin(r*521.)*detail;
	bands*=1.-.86*smoothstep(1.506,1.51,r)*(1.-smoothstep(1.552,1.56,r));
	bands*=1.-.69*smoothstep(1.764,1.769,r)*(1.-smoothstep(1.781,1.79,r));
	return disks*bands;
}
float density(float r){return sampled_dust(r,.004);}
vec3 marble(vec3 n, vec3 sun, vec3 eye, int id, float phase) {
	vec3 air=air_color(id);
	float incidence=dot(n,sun);
	float v=max(0.,dot(n,eye));
	float day=smoothstep(-.14,.26,incidence);
	float light=day*(.16+.92*max(0.,incidence));
	float fres=1.-v;
	vec3 tex=n;
	tex.xz=mat2(vec2(cos(phase),-sin(phase)),vec2(sin(phase),cos(phase)))*tex.xz;
	vec3 surface;
	vec3 cities=vec3(0.);
	if(id==0){
		vec2 q=tex.xy;
		float cyclone=length((q-vec2(-.28,-.21))*vec2(1.,2.35));
		float wave=fbm3(tex*5.,5)-.5;
		float y=q.y+.024*wave+.017*sin(86.*cyclone)*exp(-6.*cyclone)+.004*fbm3(tex*73.,3);
		float turbulence=fbm3(vec3(tex.x*7.,y*34.,tex.z*6.),6);
		float bands=.35*fbm3(vec3(tex.x*18.,y*104.,tex.z*22.),5)+.65*turbulence;
		surface=mix(vec3(.025,.078,.174),vec3(.43,.68,.84),smoothstep(.28,.63,bands));
		surface=mix(surface,vec3(.95,.91,.77),smoothstep(.53,.76,turbulence+.056*sin(y*95.)));
		surface*=.92+.09*sin(y*562.+wave*8.)+.036*sin(1250.*y);
		float crossing=-n.y/(sun.y+.00001);
		if(crossing>0.) light*=1.-.88*density(length(n+sun*crossing));
	} else {
		bool jade=id==1;
		vec3 l=tex*4.7+vec3(18.,12.,float(id)*19.);
		float ridge=fbm3(l+2.1*fbm3(l*.82,4),7);
		float detail=fbm3(l*14.,5);
		float terrain=ridge+detail*.16;
		float land=smoothstep(.552,.576,terrain);
		vec3 ocean=mix(vec3(.004,.019,.064),jade?vec3(.01,.41,.48):vec3(.036,.16,.225),smoothstep(.4,.59,terrain));
		vec3 rock=mix(jade?vec3(.054,.26,.09):vec3(.235,.106,.058),jade?vec3(.57,.59,.31):vec3(.95,.59,.28),smoothstep(.47,.74,ridge));
		rock*=.6+1.4*detail;
		surface=mix(ocean,rock,land);
		surface+=vec3(1.,.85,.6)*1.4*pow(max(0.,dot(reflect(-sun,n),eye)),86.)*(1.-land);
		vec3 w=tex*vec3(7.,11.,7.)+vec3(phase*.85,0.,1.);
		w+=fbm3(w*.63,5)*1.86;
		float clouds=fbm3(w+vec3(0.,0.,2.),7)+detail*.115;
		float vapor=smoothstep(.535,.797,clouds);
		float ice=smoothstep(.83,.978,abs(n.y)+.24*(detail-.49));
		surface=mix(surface,vec3(1.,.993,.978),max(vapor,ice));
		float town=(1.-smoothstep(.0,.058,abs(terrain-.585)))*smoothstep(.6,.77,detail);
		cities=vec3(1.,.49,.11)*town*pow(hash13(floor(tex*560.)),4.)*1.36*(1.-vapor);
	}
	vec3 limb=air*(.31*pow(fres,2.7)+1.36*pow(fres,9.))*(.046+smoothstep(-.42,.43,incidence));
	return surface*(.008+light)+limb+vec3(.0014,.0032,.007)+cities*(1.-day);
}