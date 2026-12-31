// A traveling contraction rolls around the bell. The arms lag behind
// each upward pulse. One additive draw keeps the inner frills visible.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"

instance uniform float tide = 0.;
varying flat int organ;
varying float height;
varying float beat;
varying vec3 rest;
const vec3 CORAL = vec3(2.45,.097,.076);
const vec3 AZALEA = vec3(1.46,.045,.83);
const vec3 GOLD = vec3(2.85,1.14,.24);
const vec3 IRIS = vec3(.38,.15,2.31);
const vec3 ICE = vec3(.11,1.05,1.94);

void vertex(){
	organ = int(round(UV2.x));
	rest = VERTEX;
	float t = TIME*(TAU/3.6)+tide*TAU;
	beat = t;
	float trail = clamp((.23-rest.y)/.69,0.,1.);
	float lag = t+4.8*rest.y;
	float pulse = pow(.5+.5*cos(lag),1.75);
	float rim = smoothstep(.0,.22,length(rest.xz));
	float stroke = (1.-trail)*rim;
	VERTEX.xz *= 1.+(.057-.214*pulse)*stroke;
	VERTEX.y += (.029*pulse-.016)*stroke;
	if(organ!=0){
		float a = UV2.y;
		float flex = 5.*UV.x-1.08*sin(t*.5+a);
		VERTEX.xz += UV.x*.029*vec2(sin(t-flex+a),cos(t-flex*1.2-a));
		VERTEX.y += .014*UV.x*cos(2.*t-flex);
	}
	// The oral arms drift in the same current as the outer filaments.
	VERTEX.xz += vec2(.092*sin(.5*t-4.*trail),.046*cos(.75*t-3.*trail))*trail;
	float drift = .145*sin(.5*t);
	mat2 tilt = mat2(vec2(cos(drift),sin(drift)),vec2(-sin(drift),cos(drift)));
	VERTEX.xy = tilt*VERTEX.xy;
	NORMAL.xy = tilt*NORMAL.xy;
	VERTEX += vec3(.023*cos(.5*t),.032*sin(t-.4)+.019*sin(.25*t),.018*cos(.25*t));
	height = VERTEX.y;
}

float fibre(float d, float width, float px){
	return (1.-smoothstep(max(0.,width-px*.5),width+px*.5,abs(d)))
		*min(1.,2.*width/max(.00001,px));
}

vec3 canopy(vec2 uv, float t, float rim){
	float edge = smoothstep(.18,.9,uv.y);
	float angle = uv.x*TAU;
	float noise = vnoise3(rest*28.+tide*38.);
	float canal = uv.x*16.+edge*(.07*sin(16.*uv.y)+.12*noise);
	float rib = fract(canal+.5)-.5;
	float power = .5+.5*cos(uv.y*6.2-t*2.);
	float thread = fibre(rib,.041,fwidth(canal));
	float branch = abs(rib)-.28*abs(sin(uv.y*7.+.59*noise));
	float forks = fibre(branch,.013,fwidth(branch));
	float lace = canal*5.+sin(uv.y*30.)*.26+noise*.74;
	float silk = fibre(fract(lace+.5)-.5,.053,fwidth(lace));
	float jewels = length(vec2(rib,fract(uv.y*18.+.5)-.5));
	float studs = fibre(jewels,.129,.73*length(fwidth(vec2(canal,uv.y*18.))));
	float striation = .5+.5*cos(8.*angle+sin(uv.y*15.)*.39+noise);
	vec3 dome = mix(CORAL,AZALEA,striation*.46+edge*.33)*(.19+.24*noise+.16*power);
	dome += GOLD*pow(striation,5.)*(.23+.18*power);
	dome += mix(GOLD,ICE,edge)*(.68*thread+.37*forks+.22*silk)*edge*(.57+.43*power);
	dome += GOLD*studs*1.86;
	dome += mix(GOLD,IRIS,edge)*(.73*rim+.82*fibre(uv.y-.94,.018,fwidth(uv.y)));
	dome += ICE*fibre(uv.y-.868,.009,fwidth(uv.y))*.58;
	return dome;
}

void fragment(){
	float t = beat;
	float facing = abs(dot(normalize(NORMAL),VIEW));
	float rim = pow(max(0.,1.-facing),2.);
	float strength;
	vec3 glow;
	if(organ==0){
		glow = canopy(UV,t,rim);
		strength = mix(.383,.175,smoothstep(.93,1.14,UV.y));
	}else if(organ==1){
		float selvedge = fibre(1.-abs(UV.y),.083,fwidth(UV.y));
		float grain = .5+.5*sin(15.*UV.y+2.*sin(UV.x*28.-2.*t));
		float pulse = .5+.5*sin(UV.x*14.-2.*t+UV2.y);
		glow = mix(GOLD,IRIS,smoothstep(.01,.85,UV.x));
		glow = mix(glow,AZALEA,pulse*.46)*(.52+.43*grain+.32*rim);
		glow += mix(GOLD,ICE,UV.x)*selvedge*.92;
		strength = (.245+.117*grain)*(.42+.58*smoothstep(.0,.46,UV.x))*(1.-smoothstep(.72,1.,UV.x));
	}else{
		float pulse = pow(.5+.5*cos(UV.x*28.-t*4.+UV2.y*3.),8.);
		float strand = .5+.5*cos(UV2.y*9.);
		glow = mix(mix(CORAL,AZALEA,strand),mix(IRIS,ICE,strand),UV.x);
		glow += mix(GOLD,ICE,UV.x)*pulse*.94;
		strength = (.42+.18*strand)*(1.-smoothstep(.86,1.,UV.x));
	}
	float line = height*147.;
	float scan = 1.+.19*cos(TAU*line-2.*t)*(1.-smoothstep(.18,.58,fwidth(line)));
	float sweep = exp(-41.*abs(fract(height*.84-.5*t/TAU)-.5));
	float dist = length(VERTEX);
	ALBEDO = glow*vec3(.84,.65,.78)*scan*(1.+.49*sweep)+GOLD*.14*sweep;
	ALPHA = strength*smoothstep(3.,16.,dist)*(1.-smoothstep(480.,842.,dist));
}
