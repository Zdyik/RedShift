// Foliage. mode 0: cards of small leaves on a crown, lit as one soft mass. mode 1: blades of grass and reeds.
// COLOR is the leaf's own tone; UV2 is a seed and how freely it moves.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform int mode = 0;
uniform vec3 tint : source_color = vec3(1.);
uniform float wind = 1.;
uniform float petals = 0.;               // share of the cards that are blossom
uniform vec3 petal : source_color = vec3(.95,.62,.70);
uniform vec3 fill : source_color = vec3(0.);   // light that is everywhere, where no sun reaches
varying vec3 tone;
varying float seed;
varying float up_;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float t=TIME*wind;
	float gust=sin(t*.6+w.x*.05+w.z*.07)*.5+.5;
	float a=sin(t*1.7+w.x*.8+UV2.x*9.)*.6+sin(t*3.9+w.z*1.7+UV2.x*31.)*.3;
	VERTEX.xz+=vec2(a,a*.7)*UV2.y*(.35+gust)*(mode==0?.064:.026);
	VERTEX.y+=a*UV2.y*.02;
	tone=pow(COLOR.rgb,vec3(2.2))*tint;
	seed=UV2.x;
	up_=UV.y;
}
float leaf(vec2 p, float a, vec2 size){
	float s=sin(a), c=cos(a);
	p=vec2(p.x*c+p.y*s,p.y*c-p.x*s)/size;
	p.y=p.y*.5+.5;
	float w=sin(clamp(p.y,0.,1.)*3.14159)*(1.1-.45*p.y);
	float serration=1.+.053*sin(p.y*57.);
	return step(0.,p.y)*step(p.y,1.)*step(abs(p.x),w*serration);
}
void fragment(){
	vec3 c=tone;
	if(mode==0){
		vec2 q=UV-.5;
		float px=length(fwidth(UV));
		float on=0.;
		float vary=0.;
		for(int i=0;i<8;i++){
			float fi=float(i);
			vec2 h=hash22(vec2(fi*3.1,seed*97.+fi));
			float hit=leaf(q-(h-.5)*.62,h.x*6.28+fi,vec2(.064,.184)*(.8+.6*h.y));
			if(hit>on){ on=hit; vary=h.y; }
		}
		float far=smoothstep(.035,.20,px);
		float bloom=step(hash11(seed*13.+.35),petals);
		vec3 leaf_c=c*(.68+.87*vary);
		if(bloom>.5){
			// Offset five-lobed flowers with a warm eye and a darker throat.
			vec2 f=q*5.9;
			vec2 id=floor(f);
			vec2 j=hash22(id+seed*18.);
			vec2 d=fract(f)-.5+(j-.5)*.19;
			float rad=length(d);
			float angle=atan(d.y,d.x)+j.y*PI;
			float edge=.389+.074*cos(angle*5.)-.055*pow(max(0.,cos(angle*5.)),8.);
			float flower=step(rad,edge)*step(length(q),.49);
			float throat=1.-smoothstep(.035,.29,rad);
			vec3 colour=mix(petal,petal*vec3(.92,.26,.41),throat);
			colour=mix(colour,vec3(.86,.53,.19),1.-smoothstep(.039,.066,rad));
			c=mix(leaf_c,colour*(.53+.47*j.x)*(.66+.49*seed),flower);
			on=max(flower,on*.72);
		}else c=leaf_c;
		on=max(on,far*step(length(q),.395));
		if(on<.5) discard;
		c=mix(c,mix(leaf_c,petal*.57,bloom),far);
	} else {
		c*=mix(.27,1.51,up_)*(.79+.48*seed);
		c+=vec3(.027,.041,.009)*up_*up_;
	}
	ALBEDO=c;
	ROUGHNESS=.62;
	SPECULAR=.22;
	if(!FRONT_FACING && mode==0) NORMAL=-NORMAL;
	BACKLIGHT=c*(mode==0?.54:.38);
	EMISSION=c*fill*2.2;
	AO=mode==0?.85:mix(.35,1.,up_);
	AO_LIGHT_AFFECT=.6;
}
