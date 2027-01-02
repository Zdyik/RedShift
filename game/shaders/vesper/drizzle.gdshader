shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/vesper/impact_cover.gdshaderinc"
#include "res://shaders/vesper/sea_grid.gdshaderinc"
uniform int rain_detail;
#include "res://shaders/rain_optics.gdshaderinc"

void vertex(){
	// The fixed cells hand off to the detailed crown mesh at arm's length.
	int id = INSTANCE_ID-spray_count;
	int paired_count = rain_detail==0 ? 0 : (rain_detail>1 ? 1792 : 1024);
	bool paired = id<paired_count;
	vec3 seed = rain_seed(abs(id));
	vec3 wp;
	vec3 velocity;
	float size = .32+.68*seed.z;
	float mask = 1.;
	int layout_bits;
	float kind=STREAK;
	if(id<0){
		vec2 point;
		vec4 hit=contact_event(INSTANCE_ID,CAMERA_POSITION_WORLD.xz,point,mask);
		wp=vec3(point.x,.0,point.y);
		velocity=vec3(0.);
		layout_bits=street_at(point);
		if(mask>.0001){
			vec2 q=abs(mod(point+96.,192.)-96.);
			float edge=min(q.x,q.y);
			float base=.12*step(8.,edge);
			if(layout_bits<0){
				vec4 coast=ocean_coast(point,CAMERA_POSITION_WORLD.xz);
				float s=dot(vec2(-coast.y,coast.x),point);
				wp.y=-3.+swell(point,TIME).z+coast.w*quay_level(s,coast.z,TIME);
			}else{
				wp.y=rain_landing(point,layout_bits,base);
				if(wp.y<=base+.0001)mask*=float(!over_inlet(q))*exposed(wp,layout_bits,edge);
			}
			mask*=float(wp.y<CAMERA_POSITION_WORLD.y);
			if(mask>.0001){
				float film=1.;
				if(layout_bits>=0)
					wp.y=receiver_height(wp,CAMERA_POSITION_WORLD,mat3(VIEW_MATRIX),PROJECTION_MATRIX,film);
				vec2 wind=rain_flow(wp,CAMERA_POSITION_WORLD,TIME,7.6);
				rebound_path(INSTANCE_ID,hit,film,wind,wp,mask,velocity,kind,size,seed);
			}
		}
	}else if(paired){
		int width = id<1024 ? 32 : 16;
		int bead = id<1024 ? 0 : 1+(id-1024)/256;
		vec2 index = vec2(float(id%width),float((id/width)%width));
		vec2 cell = floor(CAMERA_POSITION_WORLD.xz*RAIN_GRID)+index-float(width/2);
		vec4 hit = rain_event(cell,TIME,true);
		vec2 ground = (cell+hit.xy)/RAIN_GRID;
		layout_bits = street_at(ground);
		vec2 q = abs(mod(ground+96.,192.)-96.);
		float edge = min(q.x,q.y);
		float base = .12*step(8.,edge);
		float level=rain_landing(ground,layout_bits,base);
		if(layout_bits>=0)level=solid_top(vec3(ground.x,level,ground.y));
		bool deck=level>base+.0001;
		wp = vec3(ground.x,level+.002,ground.y);
		mask = (deck?1.:exposed(wp,layout_bits,edge))*float(layout_bits>=0)*rain_event_weight(hit);
		size = hit.w;
		seed=hash33(vec3(hit.xy,float(bead)));
		float age = hit.z;
		float range_m = length(ground-CAMERA_POSITION_WORLD.xz);
		float near_mask=rain_detail>1 && !deck ? macro_drop(range_m) : .0;
		if(age<0.){
			velocity=rain_velocity(wp,CAMERA_POSITION_WORLD,TIME,5.3+3.9*size);
			mask*=1.-near_mask*smoothstep(-.032,-.021,age);
			wp += velocity*age;
			mask *= float(bead==0)*smoothstep(-.568,-.39,age);
		}else if(bead==3){
			kind=SPINDRIFT;
			vec2 wind=rain_flow(wp,CAMERA_POSITION_WORLD,TIME,5.3+3.9*size);
			velocity=vec3(.26*wind.x,.56,.26*wind.y);
			wp+=age*velocity;
			wp.y+=.055;
			mask*=float(deck || !over_inlet(q))*smoothstep(.32,.86,planet_weather.x);
			mask*=smoothstep(.0,.019,age)*(1.-smoothstep(.052,.196,age));
		}else{
			kind=BEAD;
			mask*=(1.-near_mask)*float(deck || !over_inlet(q));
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
		float ticket=float(id-paired_count)/budget;
		airborne(seed,CAMERA_POSITION_WORLD,ticket,wp,velocity,size,kind,mask);
		layout_bits=street_at(wp.xz);
		vec2 q=abs(mod(wp.xz+96.,192.)-96.);
		float edge=min(q.x,q.y);
		float level=layout_bits<0?-3.:.12*step(8.,edge);
		if(layout_bits<0 && wp.y<-.56){
			vec4 coast=ocean_coast(wp.xz,CAMERA_POSITION_WORLD.xz);
			float s=dot(vec2(-coast.y,coast.x),wp.xz);
			level+=swell(wp.xz,TIME).z+coast.w*quay_level(s,coast.z,TIME);
		}
		if(layout_bits>=0 && wp.y<level+3.)level=solid_top(vec3(wp.x,level,wp.z));
		mask*=exposed(wp,layout_bits,edge)*smoothstep(.016,kind==SHOWER?.75:.14,wp.y-level);
	}
	vec3 p=wp-CAMERA_POSITION_WORLD;
	float dist=length(p);
	vec2 street=abs(mod(wp.xz+96.,192.)-96.);
	float side=min(street.x,street.y);
	float z=max(street.x,street.y);
	float bulb=min(abs(z-20.),min(abs(z-44.),abs(z-72.)));
	vec2 offset=vec2(bulb,side-6.97);
	float lamp=exp(-.087*dot(offset,offset)-.055*pow(abs(wp.y-5.4),2.))*float(layout_bits==0);
	// Broad reflected street colour remains between the moving light pools.
	vec3 sky=mix(vec3(.125,.183,.26),vec3(.16,.26,.31),smoothstep(5.,12.,side));
	sky+=bulb_tint.rgb*lamp*.27;
	mask*=kind==STREAK||kind==SHOWER?smoothstep(.38,1.26,dist):smoothstep(.13,.44,dist);
	vec4 lit,mark;
	float depth;
	POSITION=rain_projection(wp,CAMERA_POSITION_WORLD,velocity,kind,size,mask,sky,seed,
			VERTEX.xy,mat3(VIEW_MATRIX),PROJECTION_MATRIX,VIEWPORT_SIZE.y,lit,mark,depth);
	radiance=lit;
	imprint=mark;
	rain_depth_m=depth;
	rain_incline=clamp(-p.y/max(.001,dist),.0,1.);
}
void fragment(){
	vec4 sample_rain=rain_sample(UV,SCREEN_UV,INV_PROJECTION_MATRIX);
	ALBEDO=sample_rain.rgb;
	ALPHA=sample_rain.a;
}
