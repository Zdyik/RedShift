shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/vesper/impact_cover.gdshaderinc"
#include "res://shaders/vesper/street_water.gdshaderinc"
#include "res://shaders/drop_impact.gdshaderinc"
uniform vec2 origin_m;
uniform sampler2D road_level : repeat_enable, filter_linear;
uniform sampler2D paver_level : repeat_enable, filter_linear;
uniform sampler2D alloy : repeat_enable, filter_linear;
uniform sampler2D binder : repeat_enable, filter_linear;
uniform sampler2D cast_rough : repeat_enable, filter_linear;
uniform sampler2D background : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D harbour_panorama : repeat_enable, filter_linear_mipmap;
varying vec3 surface_n;
varying float coverage;
varying flat float bulb;
varying float highlight;
varying flat float drop_radius;
varying flat vec3 lamp_direction;
varying vec3 toward_eye;

// Same broad basin and height maps as pavement.gdshader, before minute
// cracks, metal markings and dynamic footprints. Sample only live drops.
float pooled(vec2 p, float edge){
	vec2 address=p+origin_m;
	bool paving=edge>=8.;
	float cloudy;
	vec2 tc=p/(paving?2.4:4.);
	float rough=paving?textureLod(cast_rough,tc,0.).r:textureLod(binder,tc,0.).r;
	float relief=paving?.64-textureLod(paver_level,tc,0.).r:.402-textureLod(road_level,tc,0.).r;
	float grit=textureLod(alloy,(p+mod(origin_m,10.))*.3,0.).r;
	float bed=street_bed(address,edge,paving,relief,grit,rough,cloudy);
	if(paving){
		// Match the staggered expansion cuts. The broad middle of each
		// slab stands higher than both the drainage joints and the kerb.
		vec2 corner=abs(mod(p+96.,192.)-96.);
		float run=corner.x<corner.y?p.y:p.x;
		vec2 joint=abs(mod(vec2(run+mod(floor(edge/.8),2.)*.8,edge)+vec2(.8,.4),vec2(1.6,.8))-vec2(.8,.4));
		float seam=min(joint.x,joint.y);
		bed+=.081*(1.-smoothstep(.004,.014,seam))-.095*smoothstep(.016,.146,seam);
	}
	return street_pool(bed,.004);
}

void vertex(){
	// Symmetric 9x9 grid. The nearest omitted cell is 4.075/1.5 m away.
	vec2 index=vec2(float(INSTANCE_ID%9),float(INSTANCE_ID/9));
	vec2 cell=floor(CAMERA_POSITION_WORLD.xz*RAIN_GRID)+index-4.;
	vec4 hit=rain_event(cell,TIME,true);
	vec2 ground=(cell+hit.xy)/RAIN_GRID;
	float d=length(ground-CAMERA_POSITION_WORLD.xz);
	float scale=rain_scale(hit.w);
	float t=hit.z/sqrt(scale);
	bool incoming=VERTEX.z==3.;
	POSITION=vec4(0.,0.,0.,1.);
	coverage=0.;
	bulb=0.;
	highlight=0.;
	drop_radius=.0;
	lamp_direction=vec3(.0,1.,.0);
	toward_eye=vec3(.0,.0,1.);
	surface_n=vec3(0.,1.,0.);
	if(d<2.63 && (incoming ? (hit.z>-.032 && hit.z<.001) : (t>=.0 && t<.19))){
		vec2 q=abs(mod(ground+96.,192.)-96.);
		float edge=min(q.x,q.y);
		int bits=street_at(ground);
		float base=.12*step(8.,edge);
		float level=rain_landing(ground,bits,base);
		bool deck=level>base+.0001;
		vec3 wp=vec3(ground.x,level+.00036,ground.y);
		float visible=(deck?1.:exposed(wp,bits,edge))*float(bits>=0)*macro_drop(d)*rain_event_weight(hit);
		if(visible>.001 && (incoming || deck || !over_inlet(q))){
			vec3 n;
			float mask;
			vec3 local;
			if(incoming){
				local=drop_ellipsoid(vec2(cos(VERTEX.x),sin(VERTEX.x)),VERTEX.y,.00296*scale,.87,n);
				local+=hit.z*rain_velocity(wp,CAMERA_POSITION_WORLD,TIME,5.3+3.9*hit.w);
				local.y+=.0022*scale;
				mask=smoothstep(-.032,-.021,hit.z);
			}else{
				float film=deck?.45*planet_weather.y:pooled(ground,edge);
				local=scale*drop_shape(VERTEX,t,hit.x,film,n,mask);
				mask*=.47+.53*film;
			}
			if(mask>.001){
				vec3 rel=wp+local-CAMERA_POSITION_WORLD;
				POSITION=PROJECTION_MATRIX*vec4(mat3(VIEW_MATRIX)*rel,1.);
				toward_eye=mat3(VIEW_MATRIX)*(-rel);
				surface_n=mat3(VIEW_MATRIX)*n;
				coverage=mask*visible*smoothstep(.06,.22,length(rel));
				if(VERTEX.z<1.5)coverage*=smoothstep(.0,VERTEX.z<.5?.31:.28,VERTEX.y);
				float z=max(q.x,q.y);
				float dz=min(abs(z-20.),min(abs(z-44.),abs(z-72.)));
				vec2 street=mod(ground+96.,192.)-96.;
				vec2 lamp_pos=vec2(6.97,z<32.?20.:(z<58.?44.:72.));
				vec2 delta=(q.x<q.y?lamp_pos:lamp_pos.yx)*sign(street)-street;
				lamp_direction=normalize(vec3(delta.x,5.4,delta.y));
				drop_radius=scale*(VERTEX.z<.5?.00048:(VERTEX.z<1.5?.0017:(VERTEX.z>3.5?.0011:.00263)));
				bulb=exp(-.087*(dz*dz+(edge-6.97)*(edge-6.97)))*float(bits==0);
				highlight=VERTEX.z==0.?smoothstep(.74,1.,VERTEX.y):(VERTEX.z>1.5?.82:.28);
			}
		}
	}
}

void fragment(){
	vec3 eye=normalize(toward_eye);
	vec3 n=normalize(surface_n);
	if(dot(n,eye)<0.)n=-n;
	float facing=clamp(dot(n,eye),0.,1.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-eye,n);
	vec2 sky_uv=vec2(atan(ray.x,-ray.z)/TAU+.137,acos(clamp(ray.y,-1.,1.))/PI);
	// Filter the night environment over the angular footprint of a
	// pixel. A bead smaller than a few pixels cannot resolve a window.
	float width=clamp(length(fwidth(ray)),.001,1.);
	float lod=clamp(log2(53.*width),.55,5.);
	vec3 city=textureLod(harbour_panorama,sky_uv,lod).rgb;
	vec3 skylight=(vec3(.06,.114,.157)+vec3(.33,.42,.61)*planet_weather.w)*smoothstep(-.14,.52,ray.y);
	vec3 reflected=skylight+city*vec3(.43,.5,.58)/(1.+.09*city);
	float lamp=pow(max(.0,dot(ray,lamp_direction)),164./(1.+width*9.));
	float strip=exp(-abs(ray.y-.15)/(.022+.13*width));
	reflected+=bulb_tint.rgb*(lamp*7.2*bulb+strip*(.21+.38*bulb))/(1.+width*2.);
	// Refract over a chord of the local meridian in camera space. The
	// footprint now shrinks in the distance instead of spanning fixed UVs.
	vec3 inside=refract(-eye,n,.7502);
	vec2 bend=vec2(inside.x+eye.x,-inside.y-eye.y)*facing*drop_radius;
	bend*=vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1])/max(.08,toward_eye.z);
	vec3 through=textureLod(background,SCREEN_UV+bend,0.).rgb;
	float fresnel=.0204+.9796*pow(1.-facing,5.);
	float window=pow(max(.0,dot(ray,vec3(-.677,.427,.599))),68./(1.+width*3.));
	float caustic=pow(max(.0,dot(ray,vec3(.683,-.27,-.679))),53.);
	vec3 glass=through*vec3(.87,.97,.99)+vec3(.17,.23,.26)*caustic*highlight;
	ALBEDO=mix(glass,reflected,fresnel)+reflected*(.085+.084*highlight)
			+vec3(.7,.89,1.)*(.55+highlight)*window;
	ALPHA=coverage*(.84+.14*fresnel);
}
