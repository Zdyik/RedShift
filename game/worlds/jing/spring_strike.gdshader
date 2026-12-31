shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "spring_domain.gdshaderinc"
uniform sampler2D foam_film : repeat_enable,filter_linear_mipmap;
uniform float sky_energy=1.;
uniform sampler2D bank_light : hint_screen_texture,filter_linear,repeat_disable;
varying vec3 local_p;
varying vec3 state;
varying vec2 axis;
varying vec2 labels;
varying vec3 wall_normal;
varying float diameter;

float surface_y(vec2 p,float time){
	return spur_height(p,section(p),entrainment(p),time);
}

void vertex(){
	bool fan=UV.x>=2.;
	float id=fan?UV.x-2.:VERTEX.z;
	vec2 centre=INSTANCE_CUSTOM.xy;
	vec2 radius=INSTANCE_CUSTOM.zw;
	float side=mod(id,2.)<1.?-1.:1.;
	float lane=floor(id*.5);
	float salt=centre.y*13.+stream.w;
	vec3 stable=hash33(vec3(id,salt,22.7));
	float cycle=TIME/.78+stable.x;
	vec3 rnd=hash33(vec3(id,salt,floor(cycle)));
	bool toe=fan && lane<6.;
	float u=fan?(mod(lane,6.)+.5)/6.:rnd.y;
	// Keep the whole section on one characteristic. Sampling unrelated
	// birth times along a jet would bridge a moving surge with a spike.
	float flight_clock=fract(TIME/.37+stable.x)*.37;
	float age=fan?(toe?.027:flight_clock):fract(cycle)*.78;
	float stamp=TIME-age;
	float angle=side*(.073+u*1.11);
	vec2 dir=vec2(sin(angle),-cos(angle));
	vec2 source=centre+dir*(radius+.056);
	vec4 upstream=section(centre-vec2(.0,radius.y+.18));
	float speed=max(.0,upstream.z);
	float gain=clamp(.075*speed*speed,.0,1.);
	float pulse=strike_pulse(centre.y,angle,stamp);
	float packet=sin(9.8*u+17.2*stamp+salt)+.46*cos(24.6*stamp+u*21.);
	float split=smoothstep(.014,.18,age);
	float twist=sin(stamp*16.41+27.4*u+salt);
	float lift=(.67+.93*pulse+.19*packet)*sqrt(gain);
	float spread=.79+.19*packet+.17*pulse;
	// Project incident momentum onto the local curved face. A shoulder
	// peeling downstream carries much more spray than a sheltered flank.
	vec2 tangent=vec2(side*cos(angle),abs(sin(angle)));
	float slide=max(.0,dot(upstream.yz,tangent));
	vec2 velocity=vec2(side*(.84+.27*u)*spread,-.14+.83*u)*sqrt(gain)+.28*slide*tangent;
	velocity+=(fan?split:1.)*vec2(.23*twist,.17*sin(u*45.7+13.*stamp));
	if(!fan){
		// Short-range rebound concentrates a swarm at the tearing edge.
		// Only a minority of detached drops climb above the obstruction.
		lift+=.04+.76*rnd.z*rnd.z;
		velocity*=.77+.34*stable.x;
		velocity+=(stable.yz-.5)*1.08;
	}
	float launch=surface_y(source,stamp);
	float view_fade=1.-smoothstep(14.,27.,length(MODELVIEW_MATRIX[3].xyz));
	float dose=view_fade*gain*smoothstep(.015,.062,section(source).w);
	vec2 chart=source+velocity*age;
	float y=launch+age*(lift-4.905*age);
	float kind=.0;
	labels=vec2(u*8.2+salt,stamp*13.1);
	axis=vec2(.0,1.);
	float progress=age;
	diameter=.0;
	wall_normal=vec3(.0);
	if(fan){
		// Follow the pulse through the impinging bore, swell to a rounded
		// rim, then pinch between attached and free water. The arc is
		// ballistic beyond the toe; don't clamp it to a film on the bed.
		float v=VERTEX.y;
		float t=-cos(PI*v);
		vec2 q=VERTEX.xz*sin(PI*v);
		float local_level=surface_y(chart,TIME);
		float above=y-local_level;
		float packing=.84+.16*packet+.21*twist;
		float thickness=(.021+.016*stable.y)*sqrt(gain)*(.56+.44*pulse);
		float spread_scale=toe?1.29:.72-smoothstep(.021,.302,age)*.49;
		thickness*=packing*spread_scale;
		float pinch=exp(-42.*(t+.18)*(t+.18))*(.26+.15*twist);
		q*=1.+.13*sin(dot(q,vec2(5.,4.))+salt+stamp*15.)-pinch;
		vec3 dir3=normalize(vec3(velocity.x,lift-9.81*age,velocity.y));
		vec3 crossflow=normalize(vec3(dir3.z+.0001,.0,-dir3.x));
		vec3 upward=cross(dir3,crossflow);
		float stretch=toe?2.18:1.54+1.28*(1.-smoothstep(.023,.174,age));
		vec3 radius3=thickness*(crossflow*(q.x*1.14)+upward*q.y+dir3*t*stretch);
		// Curve the tongue into the fast stream and corrugate its lip.
		radius3+=upward*thickness*(.36*sin(8.*v+twist*4.)-.52*t*t);
		chart+=radius3.xz;
		y+=radius3.y-(toe?.019:.004);
		wall_normal=mat3(MODELVIEW_MATRIX)*(crossflow*(q.x/1.14)+upward*q.y+dir3*t/stretch);
		diameter=2.*thickness;
		dose*=smoothstep(-.046,.016,above);
		dose*=smoothstep(-.028,.026,y-surface_y(chart,TIME));
		dose*=toe?.53+.47*pulse:smoothstep(.0,.025,age)*smoothstep(.08,.52,pulse)*(1.-smoothstep(.128,.32,age));
		labels+=q*vec2(.64,.73)+vec2(.23,.86)*t;
	}else{
		// Solve for the positive root against the displaced free surface.
		// Re-evaluate at the candidate landing point and time, keeping the
		// trajectory frozen after release, including its impact time.
		float flight=2.*lift/9.81;
		for(int j=0;j<2;j++){
			vec2 land=source+velocity*flight;
			float height=surface_y(land,stamp+flight);
			flight=(lift+sqrt(max(.0,lift*lift+19.62*(launch-height))))/9.81;
		}
		dose*=smoothstep(.004,.034,age)*smoothstep(.05,.43,pulse+.27*rnd.x);
		if(age<flight){
			kind=1.;
			dose*=smoothstep(-.016,.022,y-surface_y(chart,TIME));
		}else{
			kind=2.;
			float elapsed=age-flight;
			progress=elapsed;
			vec2 landed=source+velocity*flight;
			vec4 flow=section(landed);
			vec2 mid=landed+flow.yz*(.28*elapsed);
			vec2 drift=mix(flow.yz,section(mid).yz,.61);
			vec2 along=normalize(drift+vec2(.0,.001));
			vec2 across=vec2(along.y,-along.x);
			float size=.005+(.012+.014*stable.z)*(1.-exp(-elapsed*17.));
			chart=landed+drift*(elapsed*.68);
			chart+=size*((UV.x-.5)*across+(UV.y-.5)*along*(1.21+3.8*elapsed));
			y=surface_y(chart,TIME)+.007;
			dose*=smoothstep(.012,.086,flow.w)*(1.-smoothstep(.025,.16,elapsed));
			dose*=1.-smoothstep(-.26,-.11,chart.y);
		}
	}
	vec2 site=chart_to_site(chart);
	local_p=vec3(site.x,y,site.y);
	vec3 pos=(MODELVIEW_MATRIX*vec4(local_p,1.)).xyz;
	if(kind==1.){
		vec3 v=mat3(MODELVIEW_MATRIX)*vec3(velocity.x,lift-9.81*age,velocity.y);
		axis=normalize(v.xy+vec2(.00001));
		float r=.0011+.0026*stable.z*stable.z;
		pos.xy+=vec2(axis.y,-axis.x)*(UV.x-.5)*2.*r+axis*(UV.y-.5)*(2.*r+.0037*length(v.xy));
		dose*=smoothstep(.17,.52,-pos.z);
	}
	state=vec3(dose,kind,progress);
	VERTEX=pos;
	MODELVIEW_MATRIX=mat4(1.);
}

void fragment(){
	if(state.x<.012)discard;
	vec2 d=UV*2.-1.;
	float rr=dot(d,d);
	float age=state.z;
	float opacity=state.x;
	float air=.0;
	float thick=.0;
	if(state.y<.5){
		vec3 n=normalize(wall_normal);
		float facing=dot(n,VIEW);
		if(facing<=.0)discard;
		thick=1.-exp(-diameter*(.19+.81*facing)*31.);
		float noise=vnoise2(labels);
		float detail=.57*vnoise2(labels*vec2(3.3,2.2)+noise)+.43*vnoise2(labels*vec2(7.3,6.8)+noise);
		float sheet=smoothstep(.058,.217,age);
		vec2 scroll=(local_p.xy+.63*local_p.zz)*1.87+labels*vec2(.12,.19);
		vec4 lace=texture(foam_film,scroll);
		float islands=.32*noise+.32*detail+.15*lace.r+.21*lace.a+.17*lace.b-.11*lace.g;
		float coverage=smoothstep(.28+.14*sheet,.61+.15*sheet,islands+.057*thick);
		opacity*=coverage*(.39+.58*thick)*smoothstep(.01,.38,facing);
		air=smoothstep(.17,.64,islands+.15*sheet-.072*thick);
		NORMAL=normalize(n+vec3(.42*(noise-.5)+.33*(lace.g-.5),.52*(detail-.5)+.33*(lace.r-.5),.0));
	}else if(state.y<1.5){
		opacity*=(1.-smoothstep(.19,.87,rr))*.72;
		vec2 xy=vec2(axis.y,-axis.x)*d.x+axis*d.y;
		NORMAL=vec3(xy,sqrt(max(.001,1.-rr)));
		air=.13+.43*rr;
	}else{
		float grain=vnoise2(d*3.62+labels);
		float ring=1.-smoothstep(.018,.27,abs(sqrt(rr)-.63-.26*grain));
		opacity*=max(.23*ring*grain,(1.-smoothstep(.16,.93,rr))*grain*.45);
		air=.71;
		NORMAL=normalize(VIEW_MATRIX[1].xyz+vec3(d.x,d.y,.0)*ring*.27);
	}
	if(opacity<.013)discard;
	vec3 r=reflect(-VIEW,NORMAL);
	float sky=smoothstep(-.19,.78,dot(r,VIEW_MATRIX[1].xyz));
	if(state.y>.5 && state.y<1.5) opacity*=.52+.48*sky;
	vec3 under=textureLod(bank_light,SCREEN_UV-NORMAL.xy*.006,0.).rgb;
	float upper=dot(VIEW_MATRIX[1].xyz,NORMAL);
	ALBEDO=mix(vec3(.037,.123,.132),vec3(.51,.64,.63),air)*(.88+.12*upper);
	EMISSION=min(under,vec3(1.6))*.33*(1.-air)*(1.-.87*thick)+sky_energy*vec3(.54,.78,.8)*(.053+.31*sky+.11*air);
	BACKLIGHT=vec3(.14,.28,.28)*(1.-.48*thick);
	SPECULAR=.39;
	ROUGHNESS=.086+.22*air;
	ALPHA=opacity;
}
