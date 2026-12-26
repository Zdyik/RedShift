// Foliage. mode 0: cards of small leaves on a crown, lit as one soft mass. mode 1: blades of grass and reeds.
// COLOR is the leaf's own tone; UV2 is a seed and how freely it moves.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform int mode = 0;
// Mode 2 is reserved for the curved park. Other decks don't bind a root map.
uniform sampler2D roots : hint_default_black, repeat_disable, filter_linear;
uniform vec3 tint : source_color = vec3(1.);
uniform float wind = 1.;
uniform float petals = 0.;               // share of the cards that are blossom
uniform vec3 petal : source_color = vec3(.95,.62,.70);
uniform vec3 fill : source_color = vec3(0.);   // light that is everywhere, where no sun reaches
varying vec3 tone;
varying float seed;
varying float up_;
void vertex(){
	// A clustered MultiMesh can survive culling well beyond its last blade.
	// Once the entire tuft has folded into the ground, skip wind and soil
	// sampling and submit degenerate triangles, including in the depth pass.
	float reach=COLOR.a>.30?84.:(COLOR.a<.12?9.8:mix(18.,26.,smoothstep(.17,.24,COLOR.a)));
	if(mode==2 && length(MODELVIEW_MATRIX[3].xyz)>reach+1.96){
		VERTEX=vec3(0.);
		seed=0.;
		up_=0.;
		tone=vec3(0.);
	}else{
		vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float t=TIME*wind;
		float gust=sin(t*.6+w.x*.05+w.z*.07)*.5+.5;
		float a=sin(t*1.7+w.x*.8+UV2.x*9.)*.6+sin(t*3.9+w.z*1.7+UV2.x*31.)*.3;
		float sway=UV2.y*(.35+gust)*(mode==0?.044:.019);
		VERTEX.xz+=vec2(a,a*.7)*sway;
		VERTEX.y+=a*UV2.y*.012;
		if(mode!=0){
			float d=length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
			// Collapse only the tips into the turf before the cell retires.
			VERTEX.y-=max(VERTEX.y+.018,0.)*smoothstep(.58*reach,reach,d);
		}
		tone=pow(COLOR.rgb,vec3(2.2))*tint;
		float age=mode==0?fract(sin(dot(MODEL_MATRIX[3].xz,vec2(.233,8.347)))*3451.):.53+.32*sin(w.x*1.39+w.z*.75)+.15*sin(w.z*4.+w.x*3.);
		tone*=mix(vec3(.59,.69,.91),vec3(1.26,1.05,.86),age);
		if(mode==2){
			vec2 axis=INSTANCE_CUSTOM.zw;
			vec2 patch_pos=INSTANCE_CUSTOM.xy+mat2(vec2(axis.y,axis.x),vec2(-axis.x,axis.y))*VERTEX.xz;
			float root=textureLod(roots,(patch_pos-vec2(-512.,366.))/vec2(1024.,128.),0.).r;
			float tuft=vnoise2(patch_pos*.68);
			float vigour=smoothstep(.21,.82,tuft+.16*sin(dot(patch_pos,vec2(.64,-.41))));
			float old=smoothstep(.49,.85,UV2.x*.52+tuft*.48);
			// Taller pale seed heads grow in small colonies. The shaded crowns
			// thin out continuously down to the soil at each tree.
			VERTEX.y+=max(VERTEX.y+.014,0.)*(mix(.51,1.48,vigour)*(1.-.94*root)-1.);
			tone*=mix(vec3(.58,.81,.88),vec3(1.18,1.03,.86),vigour)*(1.-root*.61);
			tone=mix(tone,vec3(.212,.156,.054),old*.48*UV.y);
		}
		seed=UV2.x;
		up_=UV.y;
	}
}
float leaf(vec2 p, float a, vec2 size, out vec2 chart){
	float s=sin(a), c=cos(a);
	p=vec2(p.x*c+p.y*s,p.y*c-p.x*s)/size;
	p.y=p.y*.5+.5;
	chart=p;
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
		vec2 blade=vec2(0.);
		for(int i=0;i<8;i++){
			float fi=float(i);
			vec2 h=hash22(vec2(fi*3.1,seed*97.+fi));
			vec2 chart;
			float hit=leaf(q-(h-.5)*.62,h.x*6.28+fi,vec2(.064,.184)*(.8+.6*h.y),chart);
			if(hit>on){ on=hit; vary=h.y; blade=chart; }
		}
		float far=smoothstep(.035,.20,px);
		float bloom=step(hash11(seed*13.+.35),petals);
		float crown=.5+seed*.5;
		vec3 leaf_c=c*mix(vec3(.57,.66,.73),vec3(1.26,1.09,.79),vary)*(.52+.61*crown);
		// Preserve local coordinates of the foremost leaf. Shade the
		// folded blade only once, fading the rib before it aliases.
		float width=abs(blade.x);
		float small=1.-smoothstep(.001,.014,px);
		float rib=1.-smoothstep(.014,.049,width);
		float veins=abs(fract((blade.y-.196*width)*8.)-.5);
		float trace=(1.-smoothstep(.014,.073,veins))*(1.-width);
		leaf_c*=1.+small*(.34*rib+.19*trace-.23*width+.126*blade.x);
		if(bloom>.5){
			// Offset five-lobed flowers with a warm eye and a darker throat.
			vec2 f=q*(5.33+seed*1.91)+seed*12.23;
			vec2 id=floor(f);
			vec2 j=hash22(id+seed*18.);
			vec2 d=fract(f)-.5+(j-.5)*.34;
			float rad=length(d);
			float angle=atan(d.y,d.x)+j.y*PI;
			float edge=.272+.151*j.x+.094*cos(angle*5.)-.055*pow(max(0.,cos(angle*5.)),8.);
			float flower=step(rad,edge)*step(length(q),.49);
			float throat=1.-smoothstep(.035,.29,rad);
			vec3 colour=mix(petal,petal*vec3(.92,.26,.41),throat);
			colour=mix(colour,vec3(.86,.53,.19),1.-smoothstep(.039,.066,rad));
			c=mix(leaf_c,colour*(.42+.54*j.x)*(.51+.52*seed),flower);
			on=max(flower,on*.72);
		}else c=leaf_c;
		on=max(on,far*step(length(q),.395));
		if(on<.5) discard;
		c=mix(c,mix(leaf_c,petal*(.25+.33*seed),bloom),far);
	} else {
		c*=mix(.29,1.47,up_)*(.78+.47*seed);
		if(mode==2){
			c*=vec3(.78,.79,.89)*(.78+.22*up_);
			c+=vec3(.018,.027,.009)*up_*up_;
		}else c+=vec3(.034,.059,.015)*up_*up_;
		// Preserve the upward bent normal on both sides of a grass blade.
		vec3 up=normalize((VIEW_MATRIX*MODEL_MATRIX)[1].xyz);
		NORMAL=normalize(up+(mode==2?.55:.23)*NORMAL);
	}
	ALBEDO=c;
	ROUGHNESS=.62;
	SPECULAR=.22;
	if(!FRONT_FACING && mode==0) NORMAL=-NORMAL;
	BACKLIGHT=c*vec3(1.,.88,.51)*(mode==0?.62:.29);
	EMISSION=c*(fill*2.2+(mode==0?.0:.081));
	AO=mode==0?.85:mix(.63,1.,up_);
	AO_LIGHT_AFFECT=.6;
}
