shader_type spatial;
render_mode depth_draw_never;
#include "burner.gdshaderinc"

uniform sampler2D deposits : repeat_enable, filter_linear_mipmap;
uniform sampler2D touch : repeat_enable, filter_linear_mipmap;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap;
uniform bool imported_bell = true;

varying vec3 bell;
varying flat vec3 right;
varying flat vec3 up;
varying flat vec3 back;
varying flat vec4 draught;

void vertex(){
	// Keep the same ray space for a scanned hurricane lamp, a globe over
	// the ledger and cylindrical lamps moving with a locomotive.
	bell = imported_bell ? (VERTEX-vec3(0.,.094,0.))/.0352 :
		VERTEX*vec3(2.,2.*length(MODELVIEW_MATRIX[1].xyz)/length(MODELVIEW_MATRIX[0].xyz),2.);
	right = normalize(MODELVIEW_MATRIX[0].xyz);
	up = normalize(MODELVIEW_MATRIX[1].xyz);
	back = normalize(MODELVIEW_MATRIX[2].xyz);
	float phase = INSTANCE_CUSTOM.z*TAU;
	float t = air_seconds(TIME);
	float lean = .082*sin(4.3*t+phase)+.042*sin(8.59*t-phase)+.019*sin(19.8*t);
	float curl = .093*sin(5.31*t+2.*phase)+.031*sin(13.39*t+phase);
	draught = vec4(lean,curl,burner_pulse(t,phase),sin(13.7*t+phase));
}

// Front-to-back integration through a thin luminous mantle. The centre
// contains dark fuel vapour round the fixed wick. A blue rim feeds orange
// incandescence above it. Only the upper part can bend in the draught.
vec4 wick_flame(vec3 at,vec3 sight,float aa){
	float ds = .68/(16.*max(.52,length(sight.xz)));
	float height = .943+.097*draught.z-.053*abs(draught.w);
	float cap = .009+aa*.6;
	vec4 ray = vec4(0.);
	for(int i=0;i<16;i++){
		vec3 p = at+sight*((7.5-float(i))*ds);
		// On the scan a perforated metal collar hides the lower wick.
		float h = (p.y+(imported_bell?.392:.529))/height;
		if(h<0. || h>1.)continue;
		vec2 bend = h*h*(draught.xy+vec2(.051,-.038)*draught.w*(3.3*h-2.4));
		vec2 axis = (p.xz-bend)*vec2(.91,1.11);
		float r = length(axis);
		float breadth = (.091+.099*smoothstep(.0,.31,h))*(1.-h*h*.56-h*.44);
		float shell = 1.-smoothstep(breadth-cap,breadth+cap,r);
		float pocket = .143*(1.-smoothstep(.047,.52,h));
		float gas = smoothstep(pocket-.023,pocket+.033,r);
		float tip = 1.-smoothstep(.76,1.,h);
		float foot = smoothstep(.0,.11,h);
		float density = shell*gas*(.17+.83*tip)*foot;
		float blue = shell*smoothstep(.049,.094,r)*(1.-smoothstep(.10,.24,h));
		float yellow = smoothstep(.14,.35,h)*(1.-smoothstep(.54,.91,h));
		float heat = yellow*smoothstep(.0,.064,breadth-r)*gas;
		vec3 colour = mix(vec3(1.43,.106,.003),vec3(6.9,2.25,.201),heat);
		float a = 1.-exp(-ds*(density*7.2+blue*9.));
		ray.rgb += (1.-ray.a)*a*mix(colour,vec3(.046,.384,1.25),blue);
		ray.a += (1.-ray.a)*a;
	}
	return ray;
}

void fragment(){
	vec3 eye = vec3(dot(VIEW,right),dot(VIEW,up),dot(VIEW,back));
	float h = dot(eye.xz,eye.xz);
	float side = smoothstep(.065,.42,h);
	float distance_to_axis = dot(bell.xz,eye.xz)/max(.04,h);
	vec3 at = bell-eye*distance_to_axis;
	float aa = max(.003,max(length(dFdx(bell)),length(dFdy(bell))));
	float resolve = (1.-smoothstep(.086,.37,aa))*side;
	float facing = clamp(dot(NORMAL,VIEW),0.,1.);
	float a = atan(bell.z,bell.x+.00001)/TAU;
	vec2 st = vec2(a,.27*bell.y+.47);
	float mip = clamp(log2(aa*291.),.0,9.);
	float film = textureLod(deposits,st,mip).r;
	float rub = textureLod(touch,st*2.,mip+1.).r;
	float hair = textureLod(scratches,st,mip).r;
	float rim = pow(1.-facing,4.);
	float soot = smoothstep(.40,1.19,bell.y+.41*film+.34*rub);
	float haze = clamp(.11+.22*film+.45*hair+.18*rub+.49*rim+.51*soot,.11,.82);
	float u = length(at.xz);
	float v = at.y+.113;
	float diffuse = exp(-3.13*(bell.y+.19)*(bell.y+.19));
	float glow = exp(-6.9*u*u-2.34*v*v);
	vec4 fire = vec4(0.);
	if(resolve>.001 && u<.36+aa && abs(v)<1.2){
		// Keep the soot, glass highlights, cup and collar on their
		// original rays. Only the plume above the wick shimmers.
		vec3 inside = at;
		float path = smoothstep(.22,.66,at.y+(imported_bell?.392:.529))*(1.-smoothstep(.015,.064,aa))*side;
		if(path*heat_refraction>.001){
			vec2 lateral = vec2(eye.z,-eye.x)*inversesqrt(max(.04,h));
			vec2 q = vec2(dot(at.xz-draught.xy*.44,lateral),at.y);
			vec2 bend = burner_bend(q*9.,air_seconds(TIME)*3.1)*path*min(.009,aa*1.2);
			inside.xz += lateral*bend.x;
			inside.y += bend.y;
		}
		fire = wick_flame(inside,eye,aa);
	}
	// The cup, blackened cotton and a thread of glowing char occlude the
	// transmitted scene. Specular light on the real cage is still PBR.
	float wick = (1.-smoothstep(.064,.093+aa,u))*(1.-smoothstep(-.452,-.423,at.y));
	float cup = (1.-smoothstep(.197,.246+aa,u))*(1.-smoothstep(-.61,-.558,at.y));
	float brass = max(wick,cup);
	float char_edge = wick*exp(-abs(at.y+.46)*97.)*(.61+.39*draught.w);
	vec3 burner = vec3(.026,.007,.003)+vec3(.45,.13,.016)*exp(-abs(at.y+.585)*71.);
	burner += vec3(1.12,.133,.007)*char_edge;
	float pulse = 1.+.085*draught.z;
	vec3 glass = vec3(.13,.035,.006)*(.16+diffuse)+vec3(.071,.12,.16)*rim;
	float glint = exp(-56.*abs(facing-.48))*diffuse*(.51+.49*rub);
	glass += vec3(.84,.26,.058)*glint*resolve;
	vec3 reflected = vec3(.41,.074,.009)*glow*(.30+film+hair);
	vec3 source = fire.rgb+(1.-fire.a)*mix(reflected,burner,brass);
	float opacity = fire.a+(1.-fire.a)*max(brass,max(haze,.56*glow));
	ALPHA = mix(.76,opacity,resolve);
	// Premultiplied integrated emission must survive blending with the glass.
	vec3 radiance = mix(vec3(.71,.194,.031)*diffuse,source,resolve);
	ALBEDO = vec3(.004,.002,.001);
	EMISSION = (glass+radiance/max(.11,ALPHA))*(.57+.43*facing)*(1.-.86*soot)*pulse;
	ROUGHNESS = .175+.17*soot+.23*film;
	SPECULAR = .098;
}
