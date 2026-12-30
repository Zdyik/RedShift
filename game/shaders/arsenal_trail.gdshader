// The first coordinate is distance travelled by the tip in metres. The second
// runs from the hilt to 1 at the edge, with a narrow lip beyond for spray.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 energy : source_color = vec3(1., .24, .30);
uniform vec3 core : source_color = vec3(1., .94, .92);
uniform vec3 deep : source_color = vec3(.55, .03, .09);
uniform float gain = 1.;
uniform int family = 0;
uniform bool projectile = false;
uniform float drift = 0.;

float thread(float d, float half_width) {
	float aa = max(.001, fwidth(d)*.55);
	return (1.-smoothstep(half_width-aa,half_width+aa,abs(d)))*min(1.,half_width/aa);
}
float wash(float d,float decay){
	return exp(-abs(d)*decay);
}

// The blade's inlaid crescent separates into a fine leading edge, a dark
// bevel and two strands that converge as the cut slows. Coordinates stay
// attached to the sampled path, so moving the camera cannot drag the texture.
vec4 wisp(float u, float h, float age, float pace, float phase) {
	float fast = smoothstep(.24, .97, pace);
	float focus = 1.-smoothstep(.02,.45,age);
	float tip = 1.-abs(phase*2.-1.);
	float span = smoothstep(.03,.78,tip);
	float breadth = (.27+.73*span)*(.36+.64*fast)*(1.-.51*age);
	float x = u - age*(.28+1.16*fast);
	if (projectile) {
		x = abs(u-3.) - drift*4.1;
		breadth = 1.02;
	}
	float grain = vnoise2(vec2(1.45*x,5.3*h));
	float breaks = vnoise2(vec2(4.62*x+grain,18.*h));
	float taper = sin(3.6*x+1.8*grain);
	float contrast = smoothstep(.21,.77,grain*.63+breaks*.37);
	float d = h-(.973-.051*age+.008*taper);
	float edge = thread(d,.007+.011*fast+.010*focus);
	float glint = wash(d,32.);
	float inner = d + breadth*(.22+.062*taper+.067*grain);
	float split = inner + breadth*(.14-.084*taper+.078*breaks);
	float vein = thread(inner,.005+.010*contrast)*(.09+.91*contrast);
	float hair = thread(split,.008)*smoothstep(.30,.67,grain);
	float facet = smoothstep(-.12,.02,inner)*(1.-smoothstep(-.08,.015,d));
	float grainline = vnoise2(vec2(x*1.42, (inner+.032*grain)*46.));
	float accent = smoothstep(.34,.87,grainline+.13*contrast);
	// A moving highlight runs down the bevel, separating into long,
	// uneven glints after the instant of maximum speed.
	float bevel = wash(inner+.095*grain,24.)*accent;
	float flash = smoothstep(.42,.84,grain)*smoothstep(.1,.78,contrast);
	float sliver = thread(d-.047-.023*taper,.006)*flash;
	float pulse = .68+.58*focus+.36*fast;
	float rim = thread(d+.052+.047*span,.005+.005*accent);
	vec3 light = core*(edge*(.53+.84*focus)+.41*rim*accent+.42*sliver);
	light += energy*(glint*.65+wash(d,13.)*.12+vein*.65+hair*.56+bevel*.48);
	light += deep*(facet*(.17+.70*accent)+wash(inner,25.)*.37);
	float fade = (1.-smoothstep(.08,.91,age)) * (.46+.54*fast);
	float fray = 1.-smoothstep(.13,.55,age-.44*contrast-.22*accent);
	float window = (1.-smoothstep(1.065,1.20,h))*smoothstep(.035,.27,h);
	if (!projectile) {
		window *= smoothstep(.0,.052,age) + (1.-smoothstep(.0,.052,age))*wash(d,17.);
		fray *= 1.-smoothstep(.13,.6,age)*(1.-contrast)*.75;
	}
	float cover = .31*facet+.14*glint;
	return vec4(light*pulse,cover) * fade * fray * window;
}

void fragment(){
	float t = COLOR.r;
	float force = COLOR.g*2.;
	float u = UV.x, h = UV.y;
	float phase = COLOR.b;
	if (family==4) {
		if (projectile) {
			force = 1.;
			phase = clamp(.5+(u-3.)/3.2,0.,1.);
			t = .035+.38*pow(abs(phase*2.-1.),3.);
		}
		vec4 gleam = wisp(u,h,t,COLOR.a,phase);
		float strength = force * gain;
		ALBEDO = gleam.rgb * strength;
		ALPHA = min(.76, gleam.a * strength);
	} else {
		float life = max(0.,1.-t);
		float strong = smoothstep(1.,1.4,force);
		float attack = smoothstep(0.,.235,phase)*(1.-smoothstep(.75,1.,phase));
		// Faster movement at the rim than at the hilt stretches the internal streaks.
		float current = u-t*(.22+.66*h);
		float shear = sin(2.65*current+4.7*h-3.*t)*.073*t;
		h += shear*(1.-smoothstep(.59,.96,h));
		float roll = vnoise2(vec2(current*1.84,h*4.2+t*1.25));
		float foam = vnoise2(vec2(current*4.1, h*13.-roll*3.4+t*2.));
		float rag = vnoise2(vec2(current*11.2,h*24.+roll*7.));
		float tear = foam*.41+rag*.22+roll*.37;
		// Stretch noise along the path, then curl and break it across the width.
		float flow = h + .15*roll + .053*foam + .031*sin(2.4*current+5.*h) - t*.12;
		float grain = vnoise2(vec2(current*1.19 - t*.9,flow*31.));
		float wisps = vnoise2(vec2(current*2.83,flow*62.+foam*3.4));
		float fibres = smoothstep(.34,.81,grain*.64+wisps*.36);
		float gaps = smoothstep(.27,.66,tear*.58 + grain*.42 + (h-.71)*.26 - t*.17);
		float lip = .96-.09*t+.036*(roll-.5)+.012*(foam-.5);
		float d = h-lip;
		float melt = smoothstep(t*.91-.04,t*.91+.21,tear*.68+h*.34);
		float fringe = smoothstep(.02,.31,h)*(1.-smoothstep(1.09,1.206,h));
		float band = smoothstep(.02,.80,h+tear*.57-.43)*(1.-smoothstep(.82,1.,h));
		float glint = thread(d,.006+.009*life);
		float haze = wash(d,23.);
		float trace = 0.;
		float alpha = 0.;
		vec3 light = vec3(0.);
		vec3 white = mix(core,vec3(1.),.54);

		if(family==0){ // Crimson lacquer, with a dark fold and two hot filaments.
			float smoke = smoothstep(.25,.73,tear+.19*h-.22*t)*band*gaps;
			float hot = thread(d+.09+.12*(1.-roll),.007+.024*foam)*smoothstep(.18,.63,rag);
			trace = thread(d-.11-.044*foam,.006)*smoothstep(.37,.57,roll);
			float vein = wash(d+.045+.16*(1.-foam),19.);
			float fray = thread(d+.32+.18*roll+.09*grain,.008+.01*rag)*fibres;
			float flame = wash(d+.12+.34*foam+roll*.08,31.)*fibres;
			alpha = smoke*.62+band*.14*fibres;
			light = deep*smoke*(.17+foam*.37)+energy*(1.25*haze+smoke*fibres*.53+vein*.39*gaps);
			light += vec3(1.,.20,.036)*(hot*.87+trace*.69+fray+flame*.87);
			light += white*glint*(1.76+strong);
		}else if(family==1){ // Ice. Paired razor edges, broken into facets.
			float facet = fract(u*3.4-h*.53);
			float shard = smoothstep(.26,.86,facet)*smoothstep(.33,.6,foam);
			float edge = thread(h-.594,.016)+.66*thread(h-.509,.009);
			trace = thread(d-.105,.013)*step(.27,fract(u*5.7));
			float glass = smoothstep(.44,.61,h)*(1.-smoothstep(.836,.94,h));
			alpha = .43*glass*gaps;
			light = deep*(.4+shard)*glass+energy*(haze+edge*(.45+shard)+.51*trace);
			light += white*(glint*1.62+shard*glass*.35);
		}else if(family==2){ // Two counter-running currents on the charge blade.
			float zig = abs(fract(u*3.1+.13*t)-.5);
			float arc = h-.526-.22*zig;
			float rail = thread(arc,.016+.021*strong);
			float teeth = smoothstep(.27,.41,zig)*smoothstep(.55,.69,h)*(1.-smoothstep(.75,.83,h));
			float second = wash(arc,12.);
			alpha = .49*band*gaps;
			light = deep*(1.62*second+.62*band)+energy*(1.69*haze+.62*teeth+.18*band);
			light += white*(1.43*glint+.59*rail)+energy*thread(d-.115,.008);
		}else if(family==3){ // Compression fronts on the hammer head.
			float compressed = h+t*.29-.059*roll;
			float ridges = thread(compressed-.46,.022)+thread(compressed-.72,.035);
			float fold = smoothstep(.22,.62,h)*(1.-smoothstep(.8,.98,h));
			alpha = fold*.48*gaps;
			light = deep*fold*(.71+foam*.53)+energy*(haze+fold*.38+ridges*.84);
			light += white*(glint+.58*thread(d+.078,.02));
		}
		float fade = life*fringe*melt*gain*force*mix(.65,1.,attack);
		// The hot edge holds for the first instant. The rest erodes into strands.
		float wet = 1.-smoothstep(.045,.48,t);
		float preserve = max(wet*.50,1.-smoothstep(.0,.13,abs(d)));
		float shred = mix(.09+.65*gaps+.47*fibres,1.,preserve);
		float erode = 1.-smoothstep(.03,.23,t*.69-(.34*gaps+.28*grain+.26*tear));
		fade *= min(1.24,shred)*erode;
		ALBEDO=light*fade;
		ALPHA=clamp(alpha*fade,0.,.79);
	}
}
