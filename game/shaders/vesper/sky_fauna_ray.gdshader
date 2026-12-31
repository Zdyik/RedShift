// The stroke travels outward from the pectoral girdle. Bend the wing
// along an arc rather than stretching the tips vertically.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"

instance uniform float tide = 0.;
varying flat int organ;
varying vec3 origin;
varying float height;
varying float clock;
const vec3 OCEAN = vec3(.038,.116,1.18);
const vec3 JADE = vec3(.012,1.42,1.53);
const vec3 PEARL = vec3(.85,1.67,1.91);
const vec3 AMBER = vec3(2.9,.99,.17);

mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex(){
	organ = int(round(UV2.x));
	origin = VERTEX;
	float t = TIME*(TAU/4.5)+tide*TAU;
	clock = t;
	float wing = max(0.,abs(origin.x)-.083);
	float side = sign(origin.x);
	float stroke = t-5.4*origin.z-wing*.97;
	float bend = wing*(3.12*sin(stroke)+.58);
	float arc = wing*(1.-bend*bend*(.16666667-bend*bend*.0083333));
	VERTEX.x += side*(arc-wing);
	VERTEX.y += wing*bend*(.5-bend*bend*(.0416667-bend*bend*.00138889));
	NORMAL.xy = turn(bend*side)*NORMAL.xy;
	if(organ==4){
		VERTEX.x += .073*UV.x*UV.x*sin(t-5.6*UV.x);
		VERTEX.y += .047*UV.x*sin(t*.75-4.4*UV.x);
	}
	if(organ==1){
		VERTEX.y += .018*UV.x*UV.x*cos(t*1.5+side);
	}
	mat2 roll = turn(.18+.21*sin(t*.5));
	mat2 tilt = turn(-.15+.14*cos(t*.5));
	mat2 steer = turn(.34*sin(t*.25+.41));
	VERTEX.xy = roll*VERTEX.xy;
	VERTEX.yz = tilt*VERTEX.yz;
	VERTEX.xz = steer*VERTEX.xz;
	NORMAL.xy = roll*NORMAL.xy;
	NORMAL.yz = tilt*NORMAL.yz;
	NORMAL.xz = steer*NORMAL.xz;
	VERTEX += vec3(.02*cos(t*.25),.034*sin(t+.27),-.058*sin(t*.5));
	height = VERTEX.y;
}

float stripe(float d, float half_width, float pixel){
	return (1.-smoothstep(max(0.,half_width-pixel*.5),half_width+pixel*.5,abs(d)))
		*min(1.,2.*half_width/max(.00001,pixel));
}

vec3 mantle(vec3 p, vec2 st, float facing, float px, float t, float hemisphere){
	float x = abs(p.x);
	float boundary = min(st.y,1.-st.y);
	float rough = vnoise2(vec2(x,p.z)*31.+tide*47.);
	float wave = .5+.5*sin(st.x*13.-p.z*26.-t*2.+rough*.77);
	float pigment = smoothstep(.055,.38,x+.078*cos(22.*p.z+rough*3.));
	float ink = .5+.5*sin(22.*p.z+1.3*sin(x*34.)+2.3*rough);
	vec3 flux = mix(OCEAN,JADE,.68*pigment+.27*ink)*(.29+.29*wave+.23*rough);
	float pad = smoothstep(.013,.068,boundary);
	float cheek = smoothstep(.07,.14,x);
	float lines = 24.*(st.y+.14*st.x+.032*sin(PI*st.y*1.8+st.x*3.));
	float rays = pow(.5+.5*cos(lines*TAU),11.)*(1.-smoothstep(.18,.68,fwidth(lines)));
	flux += JADE*.48*rays*pad*cheek;
	// A spotted shoulder patch and a band of paired gills on the belly.
	float ventral = 1.-smoothstep(-.09,.09,hemisphere);
	float breast = (1.-smoothstep(.075,.175,x+.015*rough+.013*sin(19.*p.z)))*ventral;
	flux += mix(OCEAN,PEARL,.47)*breast*(.33+.24*ink);
	float g = p.z+.128-.024*cos(x*33.);
	float gill = smoothstep(.019,.035,x)*(1.-smoothstep(.085,.095,x))*
		(1.-smoothstep(.054,.064,abs(g-.047)))*ventral;
	float slit = stripe(fract(g*43.+.5)-.5,.12,px*43.);
	flux *= 1.-.93*gill*slit;
	vec2 field = vec2(x,p.z-.42*x)*42.;
	vec2 key = floor(field);
	float seed = hash12(key);
	vec2 offset = fract(field)-.5+.35*(hash22(key)-.5);
	float spots = stripe(length(offset),.065+.143*seed,px*42.);
	float ripple = .5+.5*cos(t*2.-st.x*9.+seed*3.);
	flux += mix(PEARL,AMBER,seed)*spots*pad*cheek*(.51+1.26*ripple);
	float loop = st.y+.041*cos(12.*x)+.012*rough;
	float edging = stripe(loop-.128,.008,fwidth(loop))+.43*stripe(loop-.16,.005,fwidth(loop));
	flux += mix(AMBER,JADE,wave)*edging*cheek;
	flux += PEARL*stripe(boundary,.013,fwidth(st.y))*.62;
	flux += JADE*pow(1.-abs(facing),2.)*.42;
	float lips = stripe(p.y+.006,.009,px)*(1.-smoothstep(.036,.057,x));
	flux *= 1.-.96*lips*(1.-smoothstep(-.233,-.225,p.z));
	return flux;
}

void fragment(){
	float px = max(.00001,.65*length(fwidth(origin)));
	float facing = clamp(dot(normalize(NORMAL),VIEW),-1.,1.);
	float t = clock;
	vec3 glow;
	float strength;
	if(organ==0){
		glow = mantle(origin,UV,facing,px,t,UV2.y);
		strength = .81*float(FRONT_FACING);
	}else if(organ==1 || organ==3){
		float rib = .5+.5*cos(UV.y*TAU*6.);
		glow = mix(OCEAN,JADE,UV.x)*(.36+.53*rib);
		glow += AMBER*stripe(min(UV.y,1.-UV.y),.056,fwidth(UV.y));
		strength = .62;
	}else if(organ==2){
		glow = AMBER*stripe(UV.x-.62,.25,px/.016);
		glow += PEARL*stripe(length(UV.x*vec2(cos(UV.y),sin(UV.y))-vec2(.22,.18)),.15,px/.016);
		strength = .94*smoothstep(.0,.22,facing);
	}else{
		glow = mix(JADE,AMBER,pow(.5+.5*cos(21.*UV.x-4.*t),4.));
		strength = .45;
	}
	float row = height*159.;
	float scan = 1.+.21*cos(TAU*row-2.*t)*(1.-smoothstep(.21,.56,fwidth(row)));
	float pass = exp(-37.*abs(fract(height*.81-.5*t/TAU)-.5));
	float dist = length(VERTEX);
	ALBEDO = glow*vec3(.58,.68,.83)*scan*(1.02+.47*pass)+JADE*.13*pass;
	ALPHA = strength*smoothstep(3.,16.,dist)*(1.-smoothstep(489.,842.,dist));
}
