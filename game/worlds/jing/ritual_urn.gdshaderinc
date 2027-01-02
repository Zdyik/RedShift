#include "res://worlds/jing/urn_engraving.gdshaderinc"

// Artwork belongs to the cast vessel only. The tabs, cast ribs and eye rims
// stay warm where touched. Verdigris and soot collect in the ground.
vec2 urn_bronze(vec3 p,float zone,vec2 uv,float variant,float near,float hand,
		inout vec3 base,inout float rough,inout float metal,inout float height,inout float shelter){
	float a=atan(p.x,p.z+.000001)/TAU;
	float r=length(p.xz);
	float pixel=length(fwidth(p));
	vec2 st=vec2(a*5.,p.y)+variant;
	if(zone==4. || zone==3.)st=vec2(p.z+.59*p.x,p.y-.23*p.x)+variant;
	if(zone==2. && p.y>1.53)st=p.xz+variant;
	float fleck=texture(grit,st*2.54).g;
	float pock=texture(pits,st*3.28).r;
	float salt=texture(spall_arm,st*1.31).r;
	float stain=vnoise3(p*vec3(19.,4.7,19.)+variant*26.);
	float scuff=texture(scoring,st*vec2(.88,1.57)).g;
	float edge=zone==1. ? smoothstep(.41,.74,abs(uv.x)) : 0.;
	float polish=zone==0. ? .05 : (zone==1. ? .35+.35*edge : .43);
	if(zone==3.)polish=.18;
	if(zone==4.)polish=.13+.54*smoothstep(.57,.85,abs(uv.x));
	if(zone==6.)polish=.72;
	float soot=zone==5. ? 1. : (1.-smoothstep(.72,.858,r+.033*(stain-.5)))*smoothstep(1.35,1.48,p.y);
	float ditch=min(abs(p.y-1.312),min(abs(p.y-1.41),abs(p.y-.87)));
	float grime=(1.-smoothstep(.009,.046,ditch))*(1.-polish);
	float wash=clamp(.96*soot+.41*grime+.22*stain,.0,1.);
	cast_metal(st,polish,wash,near,base,rough,metal,height);
	bronze_skin(st,polish,near,base,rough,metal,height);
	float oxide=smoothstep(.33,.91,.72*stain+.55*pock+.68*fleck+.41*(1.-salt)-.39*polish);
	vec3 green=mix(vec3(.013,.054,.043),vec3(.087,.228,.166),smoothstep(.18,.65,fleck+.24*pock));
	float exposed=clamp(polish*(.65+.48*scuff+.23*salt),0.,1.);
	base=mix(base,vec3(.275,.154,.066),.48*exposed);
	base=mix(base,green,oxide*.79*near)*(.69+.61*fleck+.19*stain);
	metal=mix(metal,.14,oxide*.83);
	rough=clamp(rough+.18*oxide+.14*(pock-.5)-.055*exposed,.27,.91);
	height+=(.00126*fleck-.0013*(1.-salt)-.00048*scuff)*near;
	vec2 pattern=urn_engraving(p,zone,uv,a,pixel,fleck,pock);
	float incision=pattern.x;
	float shine=pattern.y;
	shine*=hand*(.76+.23*scuff)*(1.-.7*oxide);
	base*=1.-.52*incision;
	base+=vec3(.138,.081,.036)*shine;
	height+=.0011*shine-.0022*incision;
	rough=clamp(rough+.13*incision-.11*shine,.24,.94);
	shelter=clamp(.19*incision+.32*grime+.55*soot,0.,.8);
	base*=1.-.63*soot-.21*grime;
	return st;
}
