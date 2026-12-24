// The canyon's sky: a vault that shows slow light instead of a ceiling. Three conduits along it are what
// lights the street. UV is metres along the ring and across the vault, UV2.y is 0..1 across.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform float power = 1.;
float thin(float d, float w, float a){ return (1.-smoothstep(w,w+a,abs(d)))*min(1.,w*2./a+.08); }
void fragment(){
	float v=UV2.y;
	vec2 q=vec2(UV.x/240.,(v-.5)*2.2);
	float warp=vnoise2(q*1.7+vec2(TIME*.012,4.));
	float n=fbm2(vec2(q.x*1.2+warp*1.4+TIME*.01,q.y*1.4-warp),3);
	float curtain=pow(smoothstep(.42,.80,n),1.6);
	float fine=.6+.4*vnoise2(vec2(UV.x/7.+warp*12.,q.y*3.));
	vec3 c=mix(vec3(.004,.010,.030),vec3(.012,.030,.075),smoothstep(0.,.5,v)*smoothstep(1.,.5,v));
	c+=mix(vec3(.05,.34,.62),vec3(.40,.12,.62),smoothstep(.35,.7,vnoise2(q*.9+9.)))*curtain*fine*.62;
	c+=vec3(.05,.50,.42)*pow(smoothstep(.5,.9,fbm2(q*2.1-vec2(TIME*.014,2.),3)),2.)*fine*.4;
	// Stars and the hexes of the vault itself.
	vec2 s=UV/3.1;
	float star=step(.992,hash12(floor(s)))*smoothstep(.35,.0,length(fract(s)-.5));
	c+=vec3(.8,.9,1.)*star*(.5+.5*sin(TIME*2.+hash12(floor(s))*900.))*.9;
	float across=UV2.x;
	float px=max(fwidth(UV.y),.01);
	float run=fract(UV.x/900.-TIME*.22);
	float comet=pow(run,7.)*smoothstep(1.,.98,run);
	for(int i=0;i<3;i++){
		float at=i==0?.22:(i==1?.5:.78);
		float d=(v-at)*across;
		c+=vec3(.80,.92,1.)*thin(d,.55,px)*(1.5+2.*comet)+vec3(.25,.55,1.)*exp(-abs(d)*.16)*(.10+.35*comet);
	}
	float rib=thin((fract(UV.x/49.9)-.5)*49.9,.22,max(fwidth(UV.x),.01));
	c=mix(c,vec3(.006,.008,.014),rib*.9);
	ALBEDO=c*power;
}
