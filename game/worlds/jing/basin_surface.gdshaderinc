// Raised pools read the city frame, never the open river's moving grid.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/ripple_spectrum.gdshaderinc"
#include "res://shaders/water_field.gdshaderinc"
#include "res://worlds/jing/surface_rain.gdshaderinc"
#include "res://worlds/jing/river_trace.gdshaderinc"
#include "res://worlds/jing/water_transmission.gdshaderinc"
uniform sampler2D behind : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 river_grid;
varying vec2 basin_uv;
varying vec2 local_m;
varying vec2 slope;
varying vec2 place;
varying flat float phase;
varying flat float shelter;
void vertex(){
	basin_uv=VERTEX.xz;
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	local_m=(mat3(MODEL_MATRIX)*VERTEX).xz;
	phase=TAU*hash12(mod(MODEL_MATRIX[3].xz,512.));
	shelter=UV.x<1.? .073 : (UV.x>32. ? 1. : .74);
	vec2 k=vec2(4.9,2.8);
	vec2 h=vec2(-2.1,6.74);
	vec2 angle=vec2(dot(k,local_m),dot(h,local_m))-TIME*vec2(3.7,4.93)+phase;
	float amp=(.48+.62*planet_wind.w)*shelter;
	slope=-amp*(.0026*k*cos(angle.x)+.00148*h*cos(angle.y));
	// Foot and hoof displacement uses the shared 12.5 cm solver in atlas metres.
	float wake=wake_height(place+river_grid.xy);
	VERTEX.y+=amp*dot(sin(angle),vec2(.0026,.00148))+clamp(wake*.46,-.028,.027);
}
void fragment(){
	vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
	vec3 look=mat3(INV_VIEW_MATRIX)*VIEW;
	float span=length(fwidth(local_m));
	float near=1.-smoothstep(31.,87.,-VERTEX.z);
	vec2 edge=UV-abs(basin_uv);
	float bank=UV.x<1.?UV.x-length(basin_uv):min(edge.x,edge.y);
	float wall=1.-smoothstep(.0,.21,bank);
	vec2 world=place+river_grid.xy;
	vec2 wind=normalize(vec2(.77,.37)+planet_wind.xy*.07);
	mat2 turn=mat2(wind,vec2(-wind.y,wind.x));
	vec2 st=transpose(turn)*local_m;
	float gust=vnoise2(st*.37+vec2(-TIME*.31,phase));
	float swell=sin(dot(st,vec2(10.6,-3.2))-TIME*5.76+1.7*gust+phase);
	vec4 wave=ripple_band(st*.76+vec2(-TIME*.106,phase+swell*.032),span*.76,TIME*.71);
	float strength=shelter*(.22+.62*gust+.31*planet_wind.w);
	vec2 gradient=slope+turn*(wave.xy*.53+vec2(.016,-.005)*swell)*strength;
	vec4 strike=vec4(0.);
	if(near>.0){
		gradient-=wake_slope(world)*.87*near*smoothstep(.0,.21,bank);
		if(planet_weather.x>.005){
			strike=struck_surface(place+mod(river_grid.xy,192.),TIME,span*.71,1.,vec2(0.),look.xz);
			gradient+=strike.xy;
		}
	}
	float path=max(.0,eye_z(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z)/max(.05,VIEW.z);
	float depth=path*max(.01,look.y);
	float gap=min(path,depth*3.3);
	float contact=1.-smoothstep(.004,.069,gap);
	vec2 rise=vec2(dFdx(gap),dFdy(gap));
	vec2 outward=dFdx(local_m)*rise.x+dFdy(local_m)*rise.y;
	outward*=inversesqrt(max(1.e-15,dot(outward,outward)));
	gradient+=outward*(.082*contact+.011*(1.-smoothstep(.01,.19,gap))*swell)*near;
	vec3 n=normalize(vec3(gradient.x,1.,gradient.y));
	NORMAL=mat3(VIEW_MATRIX)*n;
	float cosi=clamp(dot(NORMAL,VIEW),.0,1.);
	float f=.021+.979*pow(1.-cosi,5.);
	vec3 under=transmit(VERTEX,refract(-VIEW,NORMAL,.7503),up,SCREEN_UV,path,depth,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
	vec3 bed=textureLod(behind,under.xy,0.).rgb;
	vec3 ray=reflect(-VIEW,NORMAL);
	vec3 hit=vec3(0.);
	if(near>.0 && dot(ray,up)>.001){
		hit=mirror_ray(VERTEX,ray,SCREEN_UV,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,gap,59.,17);
		hit.z*=near;
	}
	vec3 mirror=min(textureLod(behind,hit.xy,0.).rgb,vec3(6.));
	float blocked=max(wall*.64,contact)*(1.-hit.z);
	mirror=mix(mirror,bed*.59,blocked);
	vec4 reflected=vec4(mirror,min(1.,hit.z+blocked));
	float grazing=(1.-smoothstep(.13,.64,cosi))*min(1.,path);
	vec3 trans=exp(-vec3(4.12,2.46,2.91)*(min(under.z,3.)+.52*grazing));
	float light=smoothstep(.027,.139,depth)*near;
	float caustic=1.+.28*light*(1.-smoothstep(.013,.16,abs(swell+.52*wave.w)));
	vec3 scatter=mix(vec3(.009,.04,.032),vec3(.034,.071,.047),gust);
	ALBEDO=scatter*(1.-trans)*(1.-.78*f)*(1.-.41*wall);
	ALBEDO+=vec3(.085,.114,.1)*strike.w;
	EMISSION=bed*trans*(1.-f)*caustic*(1.-.45*strike.z);
	ROUGHNESS=.062+.31*wave.z+.029*wall+rain_blur(span);
	SPECULAR=.36;
#ifdef WATER_OWN_ENV
	vec2 cover=vec2(.38*wall,max(.69*wall,contact));
	if(UV.x<1.)cover=max(cover,vec2(.55,.91));
	EMISSION+=water_environment(mat3(INV_VIEW_MATRIX)*ray,n,cosi,ROUGHNESS,SPECULAR,ALBEDO,reflected,cover);
#else
	RADIANCE=reflected;
#endif
}
