shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D registration : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 trim : source_color;
uniform vec3 accent : source_color;
uniform float serial = 0.;

varying flat vec4 finish;
varying vec3 station;

void vertex() {
	finish=vec4(CUSTOM0.xyz,round(CUSTOM0.w*32.));
	if(finish.w==10.) {
		float rpm=abs(UV2.x)<.3 ? 545. : 655.;
		float theta=mod(TIME,60.)*TAU*rpm/60.*sign(UV2.x+.1)+serial+VERTEX.z*.4;
		mat2 spin=mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)));
		VERTEX.xy=UV2+spin*(VERTEX.xy-UV2);
		NORMAL.xy=spin*NORMAL.xy;
	}
	station=VERTEX;
}

float line_at(float x,float radius,float aa) {
	return 1.-smoothstep(radius-aa,radius+aa,abs(x));
}

// One sheet of the city's transport lettering. The same registration stays
// on the fabric, even when the moving screen or camera angle changes.
float flight_mark(vec2 uv) {
	vec2 p=uv*vec2(6.,1.);
	vec2 dx=dFdx(p),dy=dFdy(p);
	float pixel=max(length(dx),length(dy));
	float i=floor(p.x);
	// VA-7xx
	float g=i<1.?31.:(i<2.?10.:(i<3.?36.:(i<4.?7.:(i<5.?1.+serial:8.-serial*3.))));
	vec2 page=vec2(8.,5.);
	vec2 glyph=vec2(mod(g,8.),floor(g/8.));
	vec2 q=vec2(fract(p.x),p.y);
	float keep=min(1.,.08/max(.0001,pixel));
	float a=textureGrad(registration,(glyph+clamp(q,.086,.914))/page,dx*keep/page,dy*keep/page).a;
	return a*(1.-smoothstep(.17,.45,pixel))*step(0.,min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y)));
}

void fragment() {
	float kind=finish.w;
	float aa=max(.003,.45*length(fwidth(station)));
	float facing=clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	vec3 radiance=vec3(0.);
	float rough=finish.x;
	float metal=finish.y;
	float age=texture(grime,(station.zy+station.x*vec2(.37,.83))*vec2(.089,.149)).r-.46;
	if(kind==7.) {
		float z=UV.x;
		float q=UV.y;
		float a=sin(q);
		float side=cos(q);
		float skin=texture(grime,vec2(z*.145,q*1.73)).r-.5;
		float fold=mod(z+2.2,4.4)-2.2;
		float gore=(fract(q*24./TAU+.5)-.5)*2.26;
		float lap=max(line_at(fold,.036,aa),line_at(gore,.026,aa));
		float binding=line_at(fold-.114,.04,aa);
		float contact=exp2(-3.7*abs(fold))+.53*exp2(-7.*abs(gore));
		float ribs=cos(q*24.);
		float panel=.021*sin(floor((z+2.2)/4.4)*43.+floor(q*24./TAU+.5)*17.);
		float resolve=1.-smoothstep(.08,.57,aa);
		// The swept paint bands continue around the underside to the
		// docking nose. Keep the registration clear of the rear motor.
		float d=z+3.65*a;
		float cuff=1.-smoothstep(-35.-aa,-35.+aa,d);
		float band=max(line_at(d+30.8,1.23,aa),line_at(d-23.3,1.86,aa));
		float keel=1.-smoothstep(-.905,-.879,a);
		float stern=smoothstep(28.-aa,28.+aa,d);
		base=mix(base,vec3(.029,.054,.082),max(max(keel,cuff),stern));
		base=mix(base,trim,max(band,line_at(d-26.3,.24,aa)));
		float edge=max(line_at(d+32.72,.144,aa),line_at(d-20.51,.168,aa));
		float stitch=max(line_at(a-.53,.009,aa*.11),line_at(a+.85,.009,aa*.11));
		float tick=line_at(fold,.49,aa);
		float limits=smoothstep(-33.,-30.,z)*(1.-smoothstep(24.,26.,z));
		float running=stitch*limits*(.28+.72*tick);
		float number=flight_mark(vec2(.5-(z-15.)*sign(side)/10.,.5-station.y/3.85));
		base=mix(base,vec3(.015,.028,.043),number);
		base*=1.+panel+.22*skin+.053*ribs-.143*contact;
		base*=1.-(.39*lap-.23*binding)*resolve;
		rough+=.066*ribs+skin*.36+binding*.14;
		float lift=exp2(-pow(max(0.,abs(z+7.25)-16.2),2.)*.41)*line_at(a+.174,.617,.132);
		float seams=running+edge*.41;
		// Grazing light from the forward and aft nacelles and LED mat.
		float wash=exp2(-abs(z+27.6)*.28)+exp2(-abs(z-13.)*.28);
		float shade=exp2(-abs(z+27.6)*.6)+exp2(-abs(z-13.)*.6);
		base*=1.-.6*shade*line_at(a+.64,.094,.22);
		radiance=base*(.085+.069*max(-a,0.)+.092*wash)
			+accent*seams*1.41+vec3(.032,.052,.094)*lift;
		radiance+=vec3(.068,.082,.114)*exp2(-2.6*abs(d+34.7));
	} else if(kind==8.) {
		base=trim;
		radiance=accent*.046;
	} else if(kind==9.) {
		float r=UV.y;
		float trim_tip=smoothstep(11.21-aa,11.21+aa,r);
		float hinge=line_at(UV.x-.754,.014,.6*fwidth(UV.x)+.0001);
		float paint=max(line_at(r-10.4,.19,aa),line_at(UV.x-.17,.07,.6*fwidth(UV.x)+.0001));
		base=mix(base,trim,trim_tip);
		base=mix(base,vec3(.024,.046,.074),max(hinge,paint));
		float lap=line_at(mod(r+.95,1.9)-.95,.045,aa);
		float spar=line_at(UV.x-.31,.007,.6*fwidth(UV.x)+.0001);
		base*=1.-.18*max(lap,spar)*(1.-smoothstep(.13,.44,aa));
		base*=.64+.36*smoothstep(3.7,7.64,r);
		float light=line_at(r-10.91,.115,aa);
		radiance=base*.12+accent*light*1.84;
	} else if(kind==11.) {
		float depth=UV.y;
		float glass=1.-line_at(depth-.5,.41,.6*fwidth(depth)+.001);
		float bay=mod(UV.x+.18,1.625);
		float mullion=line_at(bay-.81,.079,aa);
		float frame=max(mullion,glass);
		float seat=floor((UV.x+.18)/1.625);
		float blind=.5+.5*sin(seat*13.52+serial+sign(station.x));
		float diffuser=exp2(-13.*abs(depth-.23));
		float beam=(.14+.74*blind)*(.38+.23*depth+.53*diffuser)*smoothstep(.0,.22,facing);
		radiance=mix(vec3(.138,.402,.61),vec3(1.,.57,.27),smoothstep(-23.,-19.,UV.x))*beam*(1.-frame);
		base*=.31+.73*frame;
		rough+=frame*.25;
	} else if(kind==12. || kind==13.) {
		float t=fract(TIME*.72+station.z*.003+serial*.344);
		float gate=kind==12. ? 1. : .028+exp2(-1420.*(t-.4)*(t-.4))+exp2(-1820.*(t-.53)*(t-.53));
		radiance=base*finish.z*12.*gate*(.49+facing*.79);
	} else if(kind==14.) {
		base*=.69-.32*cos(UV.y*48.)*(1.-smoothstep(.033,.14,aa));
	}
	ALBEDO=base*(1.+.32*age);
	ROUGHNESS=clamp(rough+.26*age,.13,.91);
	METALLIC=metal;
	EMISSION=radiance;
}
