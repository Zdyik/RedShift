// Tea under field: a column or a ball of lit liquid with slow convection and bubbles rising through it.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.,.45,.12);
uniform float power = 1.;
uniform float bob = 0.;                  // metres of float for balls
uniform bool infusion = false;           // keep street luminaires on their original finish
uniform float fill_height = -2.;         // local meniscus; negative sentinel for the orbs
varying vec3 q;
void vertex(){
	q=VERTEX;
	float phase=MODEL_MATRIX[3].x*1.7+MODEL_MATRIX[3].z*2.3;
	VERTEX.y+=bob*sin(TIME*1.2+phase);
	VERTEX+=NORMAL*bob*.12*sin(TIME*3.1+q.y*30.+phase);
}
vec3 lamp_glow(float a) {
	float n=vnoise2(vec2(a*1.6+sin(q.y*3.-TIME*.7),q.y*2.6-TIME*.42));
	float m=vnoise2(vec2(a*3.-TIME*.2,q.y*7.-TIME*.9));
	vec2 g=vec2(a*3.2,q.y*5.-TIME*(.8+.5*hash11(floor(a*3.2))));
	vec2 id=floor(g);
	float bubble=step(.72,hash12(id))*(1.-smoothstep(.07,.11,length((fract(g)-.5)*vec2(.32,.2))));
	return tint*(.30+.75*n*n+.35*m*n)+mix(tint,vec3(1.),.6)*bubble*.8;
}

float effervescence(vec3 p,float px,float count,float rate) {
	float u=(atan(p.x,p.z+.000001)/TAU+.5)*count;
	u=mod(u+.127*sin(p.y*6.+TIME*1.82),count);
	vec2 cell=vec2(u,p.y*count*.58-rate*TIME*(.68+.71*hash11(floor(u))));
	vec2 id=floor(cell);
	float size=hash12(id+17.);
	vec2 local=fract(cell)-.5+.5*(hash22(id)-.5);
	float d=length(local)-.038-.124*size;
	float aa=.009+.58*px*count;
	float film=1.-smoothstep(.018,.038+aa,abs(d));
	float glint=1.-smoothstep(.02,.055+aa,length(local+vec2(.051,-.06)));
	return (film*.47+.93*glint)*smoothstep(.49,.73,size);
}

void fragment(){
	float r=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 c;
	if(infusion){
		// Two virtual depths along the refracted ray. The tube has a
		// rising warm core, a slower returning layer and bubbles carried
		// upwards by both. Use continuous 3D noise across the back seam.
		vec3 look=normalize(VIEW*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX));
		vec3 facet=vec3(q.x,bob>0.?q.y:0.,q.z);
		if(fill_height>0. && length(q.xz)<.299) facet=vec3(.0,1.,.0);
		vec3 inward=refract(-look,normalize(facet),.751);
		float scale=bob>0. ? .135 : .306;
		vec3 core=q+scale*.63*inward;
		vec3 skin=q+scale*.11*inward;
		float seed=dot(tint,vec3(17.63,7.11,19.07));
		float t=TIME+seed;
		float drift=vnoise3(core*vec3(9.,2.,9.)-vec3(.09,.31,.063)*t);
		core.xz+=.046*vec2(sin(t+core.y*5.),cos(t*.7-core.y*6.))*drift;
		float leaf=vnoise3(core*vec3(12.,3.4,12.)-vec3(0.,t*.47,0.));
		float curl=vnoise3(skin*vec3(19.,8.,19.)+vec3(.1,t*.31,0.)+leaf*1.6);
		float px=length(fwidth(q));
		float bubbles=0.;
		if(px<.019){
			float fade=1.-smoothstep(.003,.019,px);
			bubbles=effervescence(skin,px,32.,2.35)+.37*effervescence(core,px,21.,1.27);
			bubbles*=fade*smoothstep(.018,.094,length(core.xz));
		}
		c=tint*(.203+.77*leaf*leaf+.26*drift+.38*curl);
		c+=mix(tint,vec3(1.),.72)*bubbles*.74;
	}else{
		c=lamp_glow(atan(q.x,q.z));
	}
	ALBEDO=tint*.12;
	ROUGHNESS=.06;
	SPECULAR=.7;
	EMISSION=(c*(1.-.45*r)+mix(tint,vec3(1.),.35)*pow(r,3.)*.9)*power;
	if(fill_height>.0){
		// Short optical paths pick up the warm backlight while the
		// centre retains the saturated, darker body of the infusion.
		float depth=fill_height-q.y;
		float path=sqrt(max(.0,1.-r*r));
		float foot=smoothstep(-1.441,-.57,q.y);
		float ripple=.002*sin(q.x*44.+TIME*2.8)*sin(q.z*37.+TIME*1.32);
		float edge=abs(depth+ripple);
		float aa=clamp(fwidth(q.y),.001,.037);
		float lip=1.-smoothstep(.008,.019+aa,edge);
		float head=exp(-max(.0,depth)*9.8);
		float scum=smoothstep(.39,.711,vnoise3(q*vec3(57.,114.,57.)+TIME*.14))*head;
		float shade=1.-.56*exp(-abs(q.y+.372)*17.);
		float dist=length(q.xz);
		float surface=1.-smoothstep(.271,.3,dist);
		vec3 amber=mix(tint,vec3(.98,.68,.29),.174);
		vec3 transmission=exp(-(.27+.83*path)*(vec3(1.37)-.649*tint));
		vec3 light=c*transmission*(.46+.68*foot)*shade;
		light+=amber*(.069+head*.36+surface*.21)*(.56+.44*foot);
		light+=mix(amber,vec3(1.,.847,.551),.6)*(.37*scum+.65*lip);
		// Reflections of the two vertical inspection strips turn with
		// the cylindrical profile. Hold the hottest flare below the collar.
		float flank=abs(dot(NORMAL,VIEW));
		float stripe=exp(-abs(flank-.362)*41.)+.35*exp(-abs(flank-.53)*74.);
		light+=vec3(.21,.272,.327)*stripe*shade;
		ALBEDO=mix(tint*.077,amber*.26,head);
		EMISSION=light*power;
		ROUGHNESS=.126+.054*scum;
		SPECULAR=.43;
	}
}
