shader_type spatial;
// Both surfaces emit into the street. Leave depth to the actual scenery.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/air_weather.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
uniform sampler2D brushed : filter_linear_mipmap, repeat_enable;
uniform sampler2D courier : filter_linear_mipmap, repeat_disable;
#include "res://shaders/vesper/exhibit_motion.gdshaderinc"
varying vec3 rest;
varying vec3 stage;
varying float depth_weight;
varying flat float axial_gain;
varying flat int part;
varying float tick;

void vertex(){
	part=int(round(CUSTOM0.w*32.));
	tick=air_seconds(TIME)+delay;
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	vec3 motor_space;
	pose_at(p,n,motor_space,tick,part,UV.x);
	rest=motor_space;
	stage=p;
	vec3 eye=-normalize(MODELVIEW_MATRIX[3].xyz);
	depth_weight=dot(eye,mat3(MODELVIEW_MATRIX)*p)/length(MODEL_MATRIX[0].xyz);
	axial_gain=1.;
	if(channel==0){
		// Looking straight into the long hull piles the nacelles, cells
		// and the three nozzles onto a very small patch of sky.
		vec3 axis=vec3(0.,0.,1.);
		vec3 up=vec3(0.,1.,0.);
		pose_at(axis,up,motor_space,tick,0,0.);
		float foreshortening=abs(dot(eye,normalize(mat3(MODELVIEW_MATRIX)*axis)));
		axial_gain=.89-.68*smoothstep(.53,1.,foreshortening);
	}
	p.y+=.018*sin(tick*1.04719755);
	VERTEX=p;
	NORMAL=normalize(n);
}

void fragment(){
	float d=length(VERTEX);
	float fade=smoothstep(4.,20.,d)*(1.-smoothstep(395.,780.,d));
	if(fade<.002)discard;
	// Resolve the pulse in projector space. Density varies slowly
	// across the image. A lens-sized lattice disappears below two pixels.
	vec3 n=normalize(NORMAL);
	float grazing=1.-clamp(dot(n,VIEW),0.,1.);
	vec3 world=mat3(INV_VIEW_MATRIX)*n;
	float t=tick;
	vec3 q=stage*vec3(8.,9.,7.)+vec3(-.36*t,.15*t,.047*t);
	float bank=vnoise3(q);
	float plume=vnoise3(q*2.47+bank+vec3(.19*t,.07*t,0.));
	float medium=.21+1.13*smoothstep(.18,.84,.56*bank+.44*plume);
	float height=stage.y*.76+.017*(plume-.5);
	float age=fract(t/6.-height+.5)-.5;
	float wake=exp2(-abs(age)*(age<0.?53.:19.));
	float cells=(height+.037*stage.z)*385.;
	float resolve=1.-smoothstep(.16,.46,fwidth(cells));
	float fringe=resolve*cos(TAU*cells-t*2.094);
	vec2 grain_uv=vec2(rest.x+.5*rest.z,rest.y+.24*rest.z);
	float scatter=texture(brushed,grain_uv*3.3).r;
	float grain=texture(brushed,grain_uv.yx*1.13+plume*.012).r;
	// Re-illuminate the recorded pigments. The bright return comes from the
	// light facing the viewer, with a weaker view of the far surfaces.
	vec3 dye=pow(max(COLOR.rgb,vec3(0.)),vec3(2.18));
	float value=dot(dye,vec3(.29,.57,.14));
	vec3 tint=mix(dye,ink*value,.76);
	float light=max(0.,dot(world,normalize(vec3(-.69,-.65,.31))));
	float shoulder=max(0.,dot(world,normalize(vec3(.56,.36,-.73))));
	float rim=grazing*grazing*(.53+light+.7*shoulder);
	vec3 flux=tint*(.13+.26*light+.12*shoulder);
	flux+=ink*(.005+.044*light+.089*rim)*(.51+.81*value);
	flux+=mix(ink,dye,.24)*(.03+.11*value)*wake;
	if(channel==0){
		vec3 mask=texture(courier,UV).rgb;
		flux*=.36+1.23*mask.r;
		flux+=ink*(.018+.27*mask.g);
		flux*=1.-.69*mask.b;
		float aft=smoothstep(.424,.492,rest.z);
		float nozzles=length(vec2(rest.x,mod(rest.y+.051,.07)-.035));
		float firing=aft*(1.-smoothstep(.027,.052,nozzles));
		flux+=firing*vec3(.08,.55,.81)*(1.+.18*cos(7.33*tick));
	}
	if(part==1)flux+=mix(ink,dye,.5)*.42;
	if(part==7)flux+=vec3(.006,.052,.059)*(.6+rim);
	// Photometric calibration for dense layered products. Resolve the
	// turbine's leading edge against the exposed spool, particularly when
	// viewed axially. The rear view reveals the service pipes instead.
	float gain=FRONT_FACING?1.:.135;
	if(channel==1){
		float rotor=part==2?1.:0.;
		flux*=mix(.63,1.53,rotor);
		flux+=ink*rotor*(.014+.147*pow(min(1.,abs(2.*UV.y-1.)),8.))*step(.13,length(rest.xy));
	}else if(channel==3){
		flux=flux*1.64+ink*(.02+.048*rim);
	}else if(channel==4){
		flux*=mix(1.19,.52,smoothstep(.22,.36,rest.y));
	}else if(channel==5){
		flux*=.86;
	}
	float lamp=medium*clamp(.19+.95*scatter+.68*grain+.12*fringe,.34,1.53)*(.88+.56*wake);
	float weight=mix(.084,1.,smoothstep(-.21,.27,depth_weight));
	// Small spectral separation through the thickness of the image. Limit
	// the brightest layers without changing the hue of moving metal.
	vec3 spectrum=mix(vec3(.55,.78,1.46),vec3(1.12,1.04,.92),weight);
	float peak=max(flux.r,max(flux.g,flux.b));
	ALBEDO=flux*spectrum/(1.+.47*peak);
	ALPHA=lamp*fade*atmospheric_transmission(d)*weight*gain*axial_gain;
}
