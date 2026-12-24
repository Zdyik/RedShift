shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform int kind = 1;
uniform vec3 light_dir;
uniform vec3 limb : source_color;
varying vec3 local;
varying vec3 axis;

void vertex(){
	local = NORMAL;
	axis = mat3(MODEL_MATRIX)*NORMAL;
}

float turbulence(vec3 q) {
	return fbm3(q+vec3(fbm3(q*.52,4),fbm3(q*.59+47.,4),fbm3(q*.71+94.,4))*1.8,6);
}

void fragment(){
	vec3 n = normalize(local);
	vec3 w = normalize(axis);
	vec3 sun = normalize(light_dir);
	vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
	float mu = dot(w,sun);
	float rim = 1.-max(0.,dot(eye,w));
	float l = smoothstep(-.16,.23,mu)*(.12+.95*max(0.,mu));
	float terrain = turbulence(n*5.6+23.);
	float ridge = abs(fbm3(n*52.+terrain*5.,5)-.53);
	vec3 color;
	if (kind==1) {
		float continents = smoothstep(.50,.54,terrain+.13*ridge);
		vec3 land = mix(vec3(.046,.103,.055),vec3(.49,.35,.16),smoothstep(.49,.76,terrain));
		land *= .69+ridge*2.7;
		vec3 sea = mix(vec3(.003,.032,.13),vec3(.0,.46,.46),smoothstep(.29,.57,terrain));
		color = mix(sea,land,continents);
		float glint = pow(max(0.,dot(reflect(-sun,w),eye)),65.);
		color += vec3(1.,.84,.59)*glint*(1.-continents);
		vec3 wind = n*vec3(11.,20.,11.);
		wind.xz += vec2(2.4,-3.9)*fbm3(wind*.38,4);
		float wisps = turbulence(wind+vec3(TIME*.016,5.,2.));
		float coverage = smoothstep(.465,.71,wisps);
		coverage = max(coverage,smoothstep(.79,.985,abs(n.y)+.22*(terrain-.47)));
		color = mix(color,vec3(.89,.95,1.)*(.67+wisps*.45),coverage);
	} else if(kind==2) {
		float mountains = 1.-abs(terrain-.56)*2.;
		color = mix(vec3(.15,.028,.012),vec3(.76,.25,.057),mountains);
		float silt = smoothstep(.5,.69,turbulence(n*vec3(4.,19.,4.)+7.));
		color = mix(color,vec3(1.,.62,.3),silt*.78);
		color *= (.52+ridge*2.4+.6*fbm3(n*140.,4));
		color += .38*smoothstep(.8,.97,abs(n.y)+ridge*.37);
	} else {
		float y = n.y+.035*(terrain-.5)+.006*ridge;
		float vortex = length(vec2(n.x+.35,(n.y+.36)*2.));
		y += .027*sin(66.*vortex)*exp(-vortex*6.);
		float bands = fbm3(vec3(n.x*3.,y*48.,n.z*3.),6);
		color = mix(vec3(.082,.126,.32),vec3(.63,.88,.93),smoothstep(.2,.72,bands));
		color = mix(color,vec3(.94,.67,.51),smoothstep(.52,.77,bands)*.7);
		color *= .91+.1*sin(y*364.)+.08*sin(y*141.);
		// Shadow cast by the rings on their far hemisphere.
		vec3 ray = transpose(mat3(MODEL_MATRIX))*sun;
		float d = -n.y/(ray.y+.0001);
		float r = length(n+d*ray);
		if(d>0.) color*=1.-.55*smoothstep(1.27,1.36,r)*(1.-smoothstep(1.91,2.05,r));
	}
	vec3 air = limb*(pow(rim,3.)*.45+pow(rim,10.)*.93)*(.1+smoothstep(-.42,.42,mu));
	ALBEDO=color*(.018+l*.97)+air+vec3(.003,.006,.011);
}
