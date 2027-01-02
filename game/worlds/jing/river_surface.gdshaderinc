// The wind, atlas currents and moving hull are shared by both render modes.
// PSRD's analytic derivatives are from Gustavson & McEwan (MIT, see file).
#include "res://worlds/jing/psrdnoise2.gdshaderinc"
#include "res://worlds/jing/river_films.gdshaderinc"
#include "res://worlds/jing/river_displacement.gdshaderinc"
#include "res://worlds/jing/surface_rain.gdshaderinc"
varying vec2 river_xz;
varying vec2 river_local;
varying vec2 long_slope;

varying vec2 aeration; // cloudy underwater trail and breaking crest
varying vec2 wash_shift;
varying float elevation;

void vertex() {
	VERTEX.xz = river_node(round(VERTEX.xz*(128./5250.)));
	river_local = VERTEX.xz;
	river_xz = (MODEL_MATRIX*vec4(VERTEX,1.)).xz+origin;
	vec2 tilt, air, shift;
	elevation = river_displacement(river_xz,VERTEX.xz,tilt,air,shift);
	wash_shift = shift;
	VERTEX.y += elevation;
	long_slope = tilt;
	aeration = air;
}

// Follow the inverse of the two river equations used by Atlas.sample().
// The transverse derivative changes the heading in a bend. Where the
// distance to the channel is high only the wind remains (still lakes).
vec2 atlas_current(vec2 p,vec2 bridge,out vec2 chart,out float vortices) {
	float x = abs(bridge.x);
	vortices = 0.;
	if (x<995. && abs(bridge.y)<355.) {
		float u = clamp((x-40.)/760.,0.,1.);
		float blend = u*u*(3.-2.*u);
		float arc = sin(bridge.x*.008)*96.+65.;
		float rise = cos(bridge.x*.008)*.768*blend + arc*(6./760.)*u*(1.-u)*sign(bridge.x);
		// Integrate in a downstream chart: labels stay attached over long
		// distances without accumulating shear in the texture coordinates.
		chart = vec2(bridge.x-1.45*TIME,bridge.y-blend*arc);
		float bank = abs(chart.y);
		float axial = 1.;
		vec2 swirl = vec2(0.);
		if (bridge.x> -13. && bridge.x<27.) {
			float lane = bridge.y-(bridge.y<0. ? -1. : 1.)*(abs(bridge.y)<24.5 ? 13.5 : 35.5);
			float reach = 1.-smoothstep(1.42,5.8,abs(lane));
			float turn = 1.-smoothstep(.94,4.28,abs(x-7.62));
			float jet = smoothstep(.25,1.48,abs(lane))*(1.-smoothstep(6.5,12.,x));
			float dead = (1.-smoothstep(.08,1.23,abs(lane)))*smoothstep(-11.,-8.8,bridge.x)*(1.-smoothstep(9.1,14.,bridge.x));
			axial += reach*(.38*jet-1.14*dead);
			float split = sign(lane)*reach*smoothstep(.016,.43,abs(lane));
			rise -= .62*sign(bridge.x)*split*turn;
			chart.y -= 1.57*split*(1.-smoothstep(5.8,10.2,x));
			// Shorten the travel time through the narrowed gap.
			chart.x -= 1.44*reach*jet*sin(.157*bridge.x);
			float aft = bridge.x-8.84;
			if (aft> -2.34 && reach>.0) {
				vec4 spin = shed_eddy(aft,lane,1.)+shed_eddy(aft,lane,-1.);
				vortices = wake_span(aft)*spin.w;
				swirl = wake_span(aft)*spin.xy;
				chart -= .87*swirl;
				chart.y += vortices*.16*sin(2.15*chart.x+lane*1.49);
			}
		}
		float width = 47.+smoothstep(32.,448.,x)*41.;
		float cross_flow = 1.-smoothstep(.44*width,width+5.,bank);
		return (vec2(axial,rise)*1.45+swirl)*cross_flow*(1.-smoothstep(805.,995.,x));
	}
	vec2 theta = p.y*vec2(.0015,.0041);
	chart = vec2(p.y-1.18*TIME,mod(p.x+dot(sin(theta),vec2(490.,165.))+4150.,4980.)-2490.);
	float rise = -dot(cos(theta),vec2(.735,.6765));
	return vec2(rise,1.)*(1.18*(1.-smoothstep(18.,70.,abs(chart.y))));
}

// Advect material through a nonuniform current. Two phases, half a cycle
// apart, bound the strain in tight curves without a visible reset.
vec4 advect(vec2 p,vec2 velocity,float footprint) {
	float phase = fract(TIME*.81);
	float blend = smoothstep(.0,.5,abs(phase-.5));
	vec2 distance_run = velocity*(1./.81);
	vec4 a = ripple_band(p-distance_run*(phase-.5),footprint,TIME*.58);
	vec4 b = ripple_band(p-distance_run*(fract(phase+.5)-.5),footprint,TIME*.58);
	return mix(a,b,blend);
}

vec2 river_motion(vec2 p,vec2 bridge,float far,float pixel,float large,float ripple,
		out float foam,out float meniscus,out float flotsam,out float spread,
		vec2 sight,out vec2 rain_return) {
	rain_return=vec2(.0);
	vec2 tilt = long_slope;
	foam = 0.;
	meniscus = 0.;
	flotsam = 0.;
	spread = .043;
	if (far<1.) {
		vec2 chart;
		float vortices;
		vec2 flow = atlas_current(p,bridge,chart,vortices);
		chart += wash_shift;
		vec4 drift = advect(bridge*.31+large*.013,flow*.31,pixel*.184);
		float current = drift.w;
		vec2 small = drift.xy;
		float energy = (1.-far)*min(1.,length(flow)*.86);
		float resolved = 1.-smoothstep(.12,.57,pixel);
		// Gusts ruffle short waves without changing the displacement
		// sampled by boats, submerged cameras and the banks.
		float strength = .16+.43*planet_wind.w+(.49+.56*vortices)*energy;
		tilt -= small*(strength*resolved);
		float shelter = (1.-smoothstep(8.1,9.1,abs(bridge.x)))*(1.-smoothstep(48.,53.,abs(bridge.y)));
		vec4 strike=struck_surface(p,TIME,.63*pixel,1.,.026*flow,sight)*(1.-shelter);
		tilt+=strike.xy;
		rain_return=strike.zw;
		spread = drift.z*strength+(.023*planet_weather.x+.76*rain_blur(pixel))*(1.-shelter);

		// Elongated rafts fragment into lace and then pinpricks of air.
		// Their cross-stream position is warped by the very same passing
		// eddy, rather than three sets of unrelated scrolling textures.
		vec2 base_chart = chart;
		float bend = drift_grain(chart*vec2(.46,.91),pixel*.55)-.5;
		chart.y += bend*.52+.042*current;
		float streak = drift_grain(chart*vec2(.61,3.68),pixel*1.87);
		float lace = drift_grain(chart*vec2(4.62,10.7)+streak*2.31,pixel*6.1);
		float grain = drift_grain(chart*vec2(15.4,23.)+vec2(lace,bend)*1.6,pixel*14.);
		float holes = (drift_grain(base_chart*37.+small*2.1,pixel*22.)-.5)*(1.-smoothstep(.014,.065,pixel));
		float air = .43*streak+.29*lace+.28*grain+.35*holes;
		flotsam = energy*(current*.61+2.6*(air-.5));
		float white = smoothstep(.676,.85,air+.088*vortices);
		foam = (.19+.12*vortices)*white*resolved*energy;
		vec4 wake = wake_sample(p);
		tilt -= wake.yz/max(1.,length(wake.yz)*2.75);
		float breaking = smoothstep(.125,.31,length(wake.yz));
		float froth = max(aeration.y,.31*breaking*smoothstep(-.04,.05,wake.x));
		if (froth>.003) {
			// Stretch the loaded face into thin films. Bursts open clear
			// patches in them, leaving a brighter rim of smaller bubbles.
			vec2 cell = base_chart*2.93+vec2(lace,grain)*.106+small*.114;
			vec3 cells = film_cells(cell,pixel*2.18);
			// Mixed bubble diameters in the near wake. The smaller raft
			// shares the same advected coordinates to avoid phase drift.
			if(pixel<.009 && froth>.1){
				float weight=.47*(1.-smoothstep(.003,.009,pixel))*smoothstep(.1,.62,froth);
				cells=mix(cells,film_cells(cell.yx*2.48+small*.04,pixel*5.4),weight);
			}
			float pore = cells.x;
			float border = cells.y+.42*cells.z;
			float clump = .29*streak+.4*lace+.31*grain+.24*current+.49*holes;
			float raft = smoothstep(.49,.81,clump+.16*froth+.26*bend);
			// The reflected water can still show through even a loaded
			// crest. Pin smaller fragments to the outside of a broken film.
			float neck=smoothstep(.26,.7,clump+.18*border+.41*holes);
			// Stretched river coordinates deform the large raft. A local
			// current carries the finer foam without shearing its bubbles.
			vec2 parcel=bridge+wash_shift+small*.128+vec2(bend,lace)*.024;
			float clock=fract(2.17*TIME);
			vec2 stride=flow/2.17;
			float micro=mix(
				drift_grain((parcel-stride*(clock-.5))*vec2(28.,36.),pixel*26.),
				drift_grain((parcel-stride*(fract(clock+.5)-.5))*vec2(28.,36.),pixel*26.),
				smoothstep(.0,.5,abs(clock-.5)));
			float windows=smoothstep(.18,.74,micro+.16*neck+.22*holes);
			float cover=raft*(1.-.79*pore)*(.13+.87*neck)+(.018+.54*raft)*border;
			cover+=.26*smoothstep(.25,.49,holes)*smoothstep(.13,.68,froth);
			cover*=mix(1.,.22+1.12*windows,1.-smoothstep(.014,.048,pixel));
			// Convert air loading to a finite optical depth. Even at the
			// stern, the spaces between bubbles retain their reflections.
			float load_m=froth*cover*(1.36+.43*border);
			foam=max(foam,1.-exp(-load_m));
			tilt -= (small*1.26+vec2(lace-.5,grain-.5)*(.32+.41*border))*aeration.x*resolved;
			tilt += vec2(holes,micro-.5)*(.38*resolved*aeration.x);
			flotsam += aeration.x*(.79*clump+.64*border-.39);
		}
		if (abs(bridge.x)<24. && abs(bridge.y)<42.) {
			// Signed distance to the pointed cutwater and the rectangular
			// stem behind it. An intermittent train of vortices forms aft.
			float station = abs(bridge.y)<24.5 ? 13.5 : 35.5;
			float cross_stream = abs(bridge.y)-station;
			vec2 wall = vec2(abs(bridge.x)-8.84,abs(cross_stream));
			vec2 edge = normalize(vec2(1.5,2.34));
			float along = wall.y-1.5;
			float bow = dot(wall,edge);
			float sep = max(along,bow);
			vec2 side = (bow>along ? edge : vec2(0.,1.))*vec2(sign(bridge.x),sign(bridge.y*cross_stream));
			float turn = (1.-smoothstep(.06,1.47,sep))*smoothstep(-.07,.025,sep)*(1.-far);
			float curl = sin(sep*21.-TIME*2.8+large*2.2+2.34*(streak-.5)+.72*sin(p.y*8.+TIME));
			tilt += side*turn*(curl*.042+.042*ripple);
			meniscus = turn*(1.-smoothstep(.012,.16,sep));
			foam = max(foam,turn*smoothstep(.51,.87,air+.067*curl+.093*ripple)*.37);
		}
	}
	return tilt;
}
