shader_type spatial;
render_mode unshaded;
#include "burner.gdshaderinc"

uniform bool ashpan = false;
varying vec3 body;
varying flat vec3 across;
varying flat vec3 vertical;
varying flat vec3 outward;
varying flat vec3 draught;

void vertex(){
	body = VERTEX * 2.;
	vec3 x = normalize(MODELVIEW_MATRIX[0].xyz);
	vec3 y = normalize(MODELVIEW_MATRIX[1].xyz);
	vec3 z = normalize(MODELVIEW_MATRIX[2].xyz);
	across = ashpan ? z : x;
	vertical = ashpan ? y : -z;
	outward = ashpan ? x : y;
	float phase = INSTANCE_CUSTOM.z*TAU;
	float t = air_seconds(TIME)*.72;
	draught = vec3(t,phase,burner_pulse(t,phase));
}

float coal_noise(vec2 q){
	vec2 a = floor(q);
	vec2 b = fract(q);
	b = b*b*(3.-2.*b);
	return mix(mix(furnace_hash(a).x,furnace_hash(a+vec2(1.,0.)).x,b.x),
		mix(furnace_hash(a+vec2(0.,1.)).x,furnace_hash(a+vec2(1.)).x,b.x),b.y);
}

// Clinkers are fixed in the grate. Only the temperature of their seams
// changes with the flow of air. Do not scroll the bed with the flame.
vec3 coals(vec2 p,float t,float aa){
	vec2 q = p*vec2(9.,12.);
	q += vec2(coal_noise(q*1.8),coal_noise(q*3.7))*.26;
	vec2 f = fract(q);
	vec2 best = vec2(10.);
	float ash = 0.;
	for(int i=-1;i<=1;i++){
		for(int j=-1;j<=1;j++){
			vec2 offset = vec2(float(i),float(j));
			vec2 seed = furnace_hash(floor(q)+offset);
			vec2 d = offset+.1+.8*seed-f;
			float d2 = dot(d,d);
			if(d2<best.x){
				best = vec2(d2,best.x);
				ash = seed.y;
			}else{
				best.y = min(best.y,d2);
			}
		}
	}
	float fissure = sqrt(best.y)-sqrt(best.x);
	float crack = 1.-smoothstep(.0,.17+aa*5.,fissure);
	float ember = coal_noise(p*4.9+vec2(.16*t,.0));
	float hot = clamp(.31+.8*ember-.57*ash+.46*crack,0.,1.);
	float grain = coal_noise(q*4.5);
	hot = mix(hot,.47+.12*ember,smoothstep(.015,.06,aa));
	return vec3(.023,.004,.002)+vec3(.89,.066,.003)*hot*hot
		+vec3(3.2,.73,.063)*pow(hot,6.)*(.36+.91*grain);
}

// Offset two sheets of luminous gas behind the aperture. Each sheet
// curls at a different rate and turns into a thin rim as it cools.
vec3 plume(vec2 p,float t,float pulse,float aa){
	vec2 rise = p*(ashpan?vec2(4.5,2.6):vec2(8.4,4.1))-vec2(.0,t*1.67);
	float wake = coal_noise(rise*.91+vec2(3.,t*.61));
	vec2 turn = vec2(wake,coal_noise(rise*2.23+11.))-.5;
	rise += turn*vec2(1.93,1.06);
	float gas = coal_noise(rise);
	float detail = 1.-smoothstep(.008,.046,aa);
	gas += .47*(coal_noise(rise*2.33+turn)-.5);
	gas += .22*(coal_noise(rise*5.71)-.5)*detail;
	float front = gas-.38*p.y+.048*pulse-.034;
	float band = abs(front-.52);
	float mix_air = 1.-smoothstep(.0,.052+aa*3.,band);
	float hot = smoothstep(.41,.872,front);
	float smoke = smoothstep(.38,1.1,p.y+.46*(wake-.5));
	vec3 outer = vec3(.41,.021,.001)*smoothstep(.09,.56,front);
	vec3 inner = vec3(1.95,.204,.005)*hot+vec3(2.77,.85,.077)*hot*hot;
	vec3 tongue = vec3(1.39,.17,.009)*mix_air*(.22+wake)*detail;
	return (outer+inner+tongue)*(1.-.83*smoke);
}

// A few hot cinders ride the rising gas, confined behind the iron slats.
float cinders(vec2 p,float t,float aa){
	vec2 q = p*vec2(21.,9.)-vec2(.0,t*2.47);
	q.x += .55*sin(p.y*4.4+t*2.1);
	vec2 seed = furnace_hash(floor(q));
	vec2 d = fract(q)-.17-.66*seed;
	float mask = smoothstep(.71,.99,seed.y);
	float radius = .051+aa*13.;
	return mask*(1.-smoothstep(.0,radius,length(d)))*(.051/radius);
}

void fragment(){
	vec2 frame = ashpan ? body.zy : vec2(body.x,-body.z);
	float edge = ashpan ? max(abs(frame.x),abs(frame.y)) : length(frame);
	float depth = abs(dot(VIEW,outward));
	vec2 ray = vec2(dot(VIEW,across),dot(VIEW,vertical))/max(depth,.35);
	vec2 p = frame*vec2(1.,ashpan?.33:1.);
	vec2 fuel = p-.067*ray;
	float aa = max(length(dFdx(fuel)),length(dFdy(fuel)));
	float resolve = 1.-smoothstep(.034,.135,aa);
	float t = draught.x+draught.y;
	float pulse = draught.z;
	vec3 average = vec3(.94,.142,.013);
	vec3 colour = average;
	if(resolve>.001 && edge<1.){
		float base = ashpan ? .076 : -.38;
		// The hot air sits behind the slats. Only the sample rays into
		// the firebox move, in proportion to each layer's optical depth.
		vec2 bend = vec2(.0);
		float path = smoothstep(base-.24,base+.08,fuel.y)*(1.-smoothstep(.72,.97,edge));
		path *= smoothstep(.19,.57,depth)*(1.-smoothstep(.006,.023,aa));
		if(path*heat_refraction>.001){
			float spread = min(2.4*aa,ashpan?.007:.0032);
			bend = burner_bend(fuel*(ashpan?13.:27.),t*3.9)*path*spread*(.90+.10*pulse);
			fuel += bend*.32;
		}
		float bed = 1.-smoothstep(base-.09,base+.045,fuel.y+.16*(coal_noise(fuel*8.)-.5));
		vec3 hot = vec3(.0);
		if(bed<1.){
			vec3 far_gas = plume(p-.206*ray+bend,t*.81+7.,pulse,aa);
			vec3 near_gas = plume(p-.091*ray+bend*.44,t,pulse,aa);
			hot = near_gas*.88+far_gas*.26;
			if(aa<.012){
				hot += vec3(6.9,2.17,.39)*cinders(p-.078*ray+bend*.38,t,aa)*(1.-smoothstep(.004,.012,aa));
			}
		}
		if(bed>.0)hot = mix(hot,coals(fuel,t,aa),bed);
		colour = mix(average,hot,resolve);
	}
	float rim = 1.-smoothstep(.81,1.,edge);
	float wall = smoothstep(.0,.32,depth);
	ALBEDO = vec3(.047,.006,.002)+colour*(.21+.79*rim)*wall*(1.+pulse*.21);
}
