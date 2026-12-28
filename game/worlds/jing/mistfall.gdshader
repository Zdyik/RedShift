shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, unshaded;
#include "res://shaders/common.gdshaderinc"
varying float progress;
varying float strand;
uniform bool photo = false;
uniform float energy = 1.;
instance uniform vec4 stream = vec4(60.,1.,0.,0.);
void vertex() {
	progress = .5-VERTEX.y;
	strand = 0.;
	if (photo) {
		strand = VERTEX.z;
		progress = VERTEX.y;
		float t = max(.0,progress);
		float upstream = max(.0,-progress*3.);
		float phase = stream.w+strand*2.81;
		float duration = sqrt(2.*stream.x/9.81);
		float lane = abs(strand);
		float speed = 4.89+.65*sin(stream.w)+sign(strand)*.57*sin(lane*1.28+phase);
		float arrival = t*duration-upstream*stream.z/4.89-TIME;
		float churn = sin(phase+arrival*4.2);
		float wind = t*t*(4.8+1.18*sin(phase+t*9.+TIME*.45));
		float bend = sin(upstream*6.1+phase)*.45*upstream;
		float width = 1.38-.63*upstream+.38*sin(PI*upstream);
		float lateral = sign(strand)*(1.43-.421*lane+t*(3.6-lane)+.072*sin(phase+arrival*3.));
		float span = 2.*width+t*t*8.4;
		if(lane>.5) span = (.78-.14*lane+t*t*3.1)*(.87+.17*churn);
		float fold = vnoise2(vec2(8.*UV.x+phase,arrival*2.9))-.5;
		float curl = vnoise2(vec2(15.*UV.x+phase,arrival*7.3))-.5;
		VERTEX.x = stream.y*(VERTEX.x*span+lateral+bend)+wind+.54*churn*t+.084*fold;
		VERTEX.y = .114-stream.x*t*t-.13*t+.078*upstream+.12*fold+.061*curl;
		VERTEX.z = t*duration*speed-stream.z*upstream+.063*strand+.083*sin(UV.x*8.+phase)+churn*t*.47;
		VERTEX.z += (.24+1.63*t)*fold+.093*curl;
	} else {
		VERTEX.x += (sin(progress*5.+TIME*.65)*1.8+4.)*progress;
		VERTEX.z += 2.1*progress*progress;
	}
}
void fragment() {
	if (photo) {
		float t = progress;
		float phase = stream.w+strand*2.81;
		float span = min(UV.x,1.-UV.x);
		float flow = t*(t<0. ? 3.*stream.z/4.89 : sqrt(2.*stream.x/9.81))-TIME;
		float jet = step(.5,abs(strand));
		float lip = smoothstep(-.062,.041,t);
		float fall = smoothstep(.015,.28,t);
		float scale = mix(1.,.36,jet);
		// Flow is elapsed flight time, so an eddy crosses the brink at
		// spring speed and stretches vertically as the water accelerates.
		float bend = vnoise2(vec2(UV.x*7.3*scale+phase,flow*2.7));
		float u = UV.x*scale+.046*(bend-.5);
		float swirl = fbm2(vec2(12.*u+phase,flow*7.6),2);
		float chute = vnoise2(vec2(8.1*u+phase+.69*swirl,flow*1.86+phase));
		float threads = fbm2(vec2(37.*u+1.41*swirl,flow*6.8)+phase,2);
		float burst = vnoise2(vec2(43.*u+1.26*threads,flow*19.6)+phase);
		float detail = 1.-smoothstep(22.,77.,length(VERTEX));
		float fizz = .5;
		if(detail>0.){
			fizz = mix(.5,vnoise2(vec2(124.*u+2.*threads,flow*56.+swirl*1.67)),detail);
		}
		float aeration = .45*swirl+.29*threads+.26*burst+.23*(fizz-.5);
		float edge = smoothstep(.006,.137,span+.15*(bend-.5)+.15*(swirl-.5));
		float banks = 1.-smoothstep(.05,.29,span);
		float rolling = 1.-smoothstep(.0,.088,abs(t+.012+.072*(bend-.5)));
		float foam = smoothstep(.5,.735,aeration+.142*banks+.135*rolling);
		float weave = .56*chute+.31*threads+.13*burst;
		float gap = smoothstep(.19+.19*fall,.62+.12*fall,weave);
		float plume = 1.-smoothstep(.33,.96,t+.4*(swirl-.43)+.14*jet);
		// Thin blue-green hollows alternate with bright broken crests.
		// Capillary ripples in the run become narrow highlights on the jets.
		float glint = smoothstep(.63,.865,.39*threads+.42*burst+.19*fizz);
		vec3 under = mix(vec3(.021,.061,.054),vec3(.114,.204,.21),bend);
		vec3 run = mix(under,vec3(.196,.291,.303),smoothstep(.37,.68,swirl));
		run *= .63+.69*threads-.32*banks;
		vec3 falling = mix(vec3(.063,.139,.147),vec3(.48,.629,.677),
				smoothstep(.2,.83,weave+.13*fall));
		vec3 water = mix(run,falling,lip);
		water = mix(water,vec3(.81,.91,.95),foam*(.67+.31*fizz));
		water += vec3(.52,.62,.67)*glint;
		float opacity = .075+.54*gap+.36*foam+.14*glint;
		opacity *= mix(1.,smoothstep(.14,.49,weave+.09*foam),fall);
		ALBEDO = energy*water;
		ALPHA = edge*plume*mix(.91,min(.92,opacity),lip)*mix(1.,.77,jet);
	} else {
		vec2 p=vec2(UV.x*38., progress*6.3-TIME*1.3);
		float streak=fbm2(p,3);
		float burst=fbm2(p*vec2(.29,4.1)+TIME*.32,3);
		float fade = (1.-smoothstep(.14,.96,progress+.29*burst-.12)) * smoothstep(0.,.032,progress+.016);
		ALBEDO = mix(vec3(.046,.34,.46),vec3(.68,.92,.89),streak);
		ALPHA = fade * (.063+1.35*streak*streak) * (.52+.67*burst);
	}
}
