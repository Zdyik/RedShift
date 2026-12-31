shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/impact_cover.gdshaderinc"
#include "res://shaders/rain_events.gdshaderinc"
#include "res://shaders/vesper/sea_grid.gdshaderinc"
uniform int rain_detail;
varying flat float spray;

void vertex(){
	// Reserve part of the existing 8600 quads for nearby collisions. One
	// falling drop changes into a rebound bead. Three smaller beads share
	// its pivot in the inner 16x16 cells on the highest setting.
	int id = INSTANCE_ID;
	bool paired = rain_detail>0 && id<(rain_detail>1 ? 1792 : 1024);
	vec3 seed = hash33(vec3(float(id),51.,311.));
	vec3 wp;
	vec3 velocity;
	float size = .32+.68*seed.z;
	float mask = 1.;
	int layout_bits;
	spray = 0.;
	if(paired){
		int width = id<1024 ? 32 : 16;
		int bead = id<1024 ? 0 : 1+(id-1024)/256;
		vec2 index = vec2(float(id%width),float((id/width)%width));
		vec2 cell = floor(CAMERA_POSITION_WORLD.xz*RAIN_GRID)+index-float(width/2);
		vec4 hit = rain_event(cell,TIME,true);
		vec2 ground = (cell+hit.xy)/RAIN_GRID;
		layout_bits = street_at(ground);
		vec2 q = abs(mod(ground+96.,192.)-96.);
		float edge = min(q.x,q.y);
		float level = .12*step(8.,edge);
		wp = vec3(ground.x,level+.002,ground.y);
		mask = exposed(wp,layout_bits,edge)*float(layout_bits>=0);
		size = hit.w;
		float age = hit.z;
		float range_m = length(ground-CAMERA_POSITION_WORLD.xz);
		float near_mask=rain_detail>1 ? macro_drop(range_m) : .0;
		if(age<0.){
			velocity=rain_drift(TIME)*(5.3+3.9*size);
			mask*=1.-near_mask*smoothstep(-.032,-.021,age);
			wp += velocity*age;
			mask *= float(bead==0)*smoothstep(-.568,-.39,age);
		}else{
			spray = 1.;
			mask*=(1.-near_mask)*float(!over_inlet(q));
			seed = hash33(vec3(hit.xy,float(bead)));
			float angle = hit.x*17.+float(bead)*2.4;
			vec2 horizontal = vec2(cos(angle),sin(angle))*(.32+.55*seed.x);
			float lift = (.58+.45*seed.y)*size;
			velocity = vec3(horizontal.x,lift-9.81*age,horizontal.y);
			wp += age*(velocity+vec3(0.,4.905*age,0.));
			mask *= smoothstep(.0,.007,wp.y-level)*(.36+.64*size);
			mask *= 1.-smoothstep(3.4,4.8,range_m)*float(bead>0);
		}
		mask *= 1.-smoothstep(6.4,9.4,range_m);
	}else{
		// The outer volume wraps on world-space periods that divide a
		// street block. Integrate the gust so the drift remains continuous.
		vec3 span = vec3(32.,20.,32.);
		float speed = 6.4+4.3*size;
		vec3 travel = vec3(.088,-1.,.036)*TIME;
		travel.xz += vec2(-.056,-.028)*cos(1.47*TIME)/1.47+vec2(.013,-.035)*sin(.57*TIME)/.57;
		wp = mod(seed*span+speed*travel-CAMERA_POSITION_WORLD,span)-span*.5+CAMERA_POSITION_WORLD;
		velocity = rain_drift(TIME)*speed;
		layout_bits = street_at(wp.xz);
		vec2 q = abs(mod(wp.xz+96.,192.)-96.);
		float level = layout_bits<0 ? -3. : 0.;
		if(layout_bits<0 && wp.y<-.56){
			vec4 coast=ocean_coast(wp.xz,CAMERA_POSITION_WORLD.xz);
			float s=dot(vec2(-coast.y,coast.x),wp.xz);
			level+=swell(wp.xz,TIME).z+coast.w*quay_level(s,coast.z,TIME);
		}
		mask = exposed(wp,layout_bits,min(q.x,q.y))*smoothstep(.11,.74,wp.y-level);
	}
	vec3 p = wp-CAMERA_POSITION_WORLD;
	float dist = length(p);
	// Project shutter travel into the view. Its length tends towards a
	// point when looking along the fall, with a finite-width bright head.
	vec3 centre = mat3(VIEW_MATRIX)*p;
	vec2 speed_xy = (mat3(VIEW_MATRIX)*velocity).xy;
	float speed_view = length(speed_xy);
	vec2 along = speed_view>.001 ? speed_xy/speed_view : vec2(0.,-1.);
	float diameter = mix(.0027+.0033*size+.0011*dist,.006+.007*size,spray);
	float exposure = mix(.006+.008*size,.005,spray);
	centre.xy += VERTEX.x*vec2(along.y,-along.x)*diameter
			+ VERTEX.y*along*(diameter+speed_view*exposure);
	POSITION = PROJECTION_MATRIX*vec4(centre,1.);
	vec2 street = abs(mod(wp.xz+96.,192.)-96.);
	float side = min(street.x,street.y);
	float z = max(street.x,street.y);
	float bulb = min(abs(z-20.),min(abs(z-44.),abs(z-72.)));
	vec2 offset = vec2(bulb,side-6.97);
	float lamp = exp(-.084*dot(offset,offset)-.035*pow(abs(wp.y-5.4),2.))*float(layout_bits==0);
	vec3 sky = mix(vec3(.21,.33,.46),vec3(.25,.58,.63),smoothstep(5.,12.,side));
	float back=clamp(-p.y/max(.01,dist),.0,1.);
	COLOR.rgb = sky*(.77-.23*back)+bulb_tint.rgb*lamp*(.75+.47*seed.x);
	COLOR.a = (.58+.83*size)*mask*smoothstep(.47,1.73,dist)*(1.-smoothstep(8.,16.,dist));
	// All four vertices share this exposure. Covered or expired drops
	// need neither a transparent raster nor an additive blend.
	if(COLOR.a<=.0)POSITION=vec4(0.,0.,0.,1.);
}
void fragment(){
	vec2 spot = UV*2.-1.;
	float core = 1.-smoothstep(.05,1.,abs(spot.x));
	float streak = core*smoothstep(.0,.78,1.-UV.y)*smoothstep(0.,.075,UV.y);
	float glint = 1.-smoothstep(.05,.38,length(UV-vec2(.44,.21)));
	float radius=length(spot);
	float bead = (.44+.56*smoothstep(.28,.75,radius))*(1.-smoothstep(.62,1.,radius));
	ALBEDO = COLOR.rgb*(1.01+glint*1.38+spray*.26);
	ALPHA = mix(streak,bead,spray)*COLOR.a*.83;
}
