shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/air_field.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D vapour : filter_linear, repeat_enable;
uniform sampler3D billows : filter_linear, repeat_enable;
uniform float night=0.;
uniform int period=0;
uniform bool fine=true;
uniform vec3 sun_dir;
uniform vec2 datum;
instance uniform vec4 bounds;
instance uniform vec3 shelf;
varying vec3 exit_pos;
varying flat vec3 eye;
varying flat vec2 drift;
varying flat float tide;
varying flat float local_time;
varying flat vec3 solar_axis;

void vertex(){
	exit_pos=VERTEX;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	float t=air_seconds(TIME);
	// Integrated prevailing flow. Veering wind only acts on the local
	// shear term so a changing heading cannot teleport the lower deck.
	drift=prevailing_wind(0.)*t*1.40+air_current(0.)*(7.2*sin(.077*t));
	tide=.53*sin(t*.052)+.32*sin(t*.109+.28)+.15*sin(t*.019-.5);
	local_time=t;
	solar_axis=vec3(sun_dir.x/max(.125,sun_dir.y),1.,sun_dir.z/max(.125,sun_dir.y));
}
float field(vec3 p){
	vec3 i=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 uv=i.xy+f.xy+vec2(37.,17.)*i.z;
	vec2 zw=textureLod(vapour,(uv+.5)/256.,0.).rg;
	return mix(zw.x,zw.y,f.z);
}

// The projected island mass occludes sunlight in the clouds beneath it.
// At a grazing angle its shadow stretches along the same axis as the towers.
float overhang(vec3 p){
	vec2 s=p.xz-p.y*solar_axis.xz;
	float width=.28*max(-p.y,0.);
	float center=length(s);
	float wings=length(vec2(abs(s.x)-68.,s.y));
	float below=1.-smoothstep(12.,29.+width,min(center,wings*1.28));
	below*=1.-smoothstep(-6.,4.,p.y);
	float rear=1.-smoothstep(14.,37.+width,length(s+114.*solar_axis.xz-vec2(10.,-148.)));
	float west=1.-smoothstep(10.,23.+width,length(s+66.*solar_axis.xz-vec2(-144.,-104.)));
	float east=1.-smoothstep(10.,25.+width,length(s+38.*solar_axis.xz-vec2(148.,-86.)));
	rear*=1.-smoothstep(108.,116.,p.y);
	west*=1.-smoothstep(58.,69.,p.y);
	east*=1.-smoothstep(31.,41.,p.y);
	return max(max(below,rear),max(east,west));
}

// Mist curls up the protected side of the six cliffs. The scale is
// comparable to the hanging rock, with a soft channel under both bridges.
float cliff_mist(vec3 q){
	vec3 c=(q-vec3(-7.,-46.,4.))/vec3(48.,26.,41.);
	vec3 a=(vec3(abs(q.x),q.yz)-vec3(67.,-32.,-3.))/vec3(36.,19.,38.);
	vec3 b=(q-vec3(12.,52.,-151.))/vec3(55.,33.,52.);
	vec3 l=(q-vec3(-145.,32.,-112.))/vec3(45.,28.,47.);
	vec3 r=(q-vec3(148.,4.,-88.))/vec3(48.,28.,46.);
	float radius=min(min(dot(c,c),dot(a,a)),min(dot(b,b),min(dot(l,l),dot(r,r))));
	return 1.-smoothstep(.11,1.32,radius);
}
void fragment(){
	bool valley=bounds.w<0.;
	vec3 ray=normalize(exit_pos-eye);
	vec3 inv_ray=1./(ray+vec3(.000001));
	vec3 starts=min((-bounds.xyz-eye)*inv_ray,(bounds.xyz-eye)*inv_ray);
	float near_t=max(valley?253.:.12,max(starts.x,max(starts.y,starts.z)));
	float depth=textureLod(depth_map,SCREEN_UV,0.).r;
	vec4 end=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float extent=length(exit_pos-eye);
	if(valley)extent=min(2100.,extent);
	float far_t=min(length(end.xyz)/max(.00001,end.w),extent);
	if(far_t<=near_t)discard;
	vec3 camera=eye+shelf;
	float elevation=smoothstep(-193.,20.,camera.y);
	float cover=planet_weather.z;
	float swell=.051*tide+.087*cover+(period==3?.054:period==1?.018:.0);
	float cosine=max(dot(ray,sun_dir),0.);
	float forward=pow(cosine,4.);
	float glint=pow(cosine,19.);
	vec3 shade=vec3(.089,.15,.254);
	vec3 sunlight=vec3(1.56,1.38,1.18);
	vec3 silver=vec3(1.92,1.65,1.38);
	if(period==1){
		shade=vec3(.104,.093,.149);
		sunlight=vec3(1.14,.61,.335);
		silver=vec3(2.42,1.36,.622);
	}else if(period==2){
		shade=vec3(.006,.014,.039);
		sunlight=vec3(.065,.119,.176);
		silver=vec3(.105,.201,.327);
	}else if(period==3){
		shade=vec3(.169,.226,.323);
		sunlight=vec3(1.05,.735,.596);
		silver=vec3(1.94,1.19,.91);
	}
	sunlight*=1.-.71*cover;
	silver*=1.-.89*cover;
	float transmission=1.;
	float opacity=0.;
	vec3 sum=vec3(0.);
	// Opaque geometry clips the final interval without relocating any of
	// the preceding samples. The same ray keeps the same density phase.
	int count=valley?15:(fine?38:23);
	float step_len=max(valley?42.:(fine?5.5:8.),(extent-near_t)/float(count));
	float dim=valley?.297:mix(.282,1.,elevation)*(1.-smoothstep(1050.,1440.,length(eye)));
	// Fly through a bank with some visibility under the player. Angular
	// thickness is preserved when looking down onto remote cloud tops.
	float close_veil=valley?1.:mix(.085,.74,smoothstep(.18,.80,-ray.y));
	// A single coordinate system for the rolling, advected density.
	vec3 start=camera;
	if(valley)start.xz+=datum;
	start.xz-=drift;
	vec3 stretch=valley?vec3(.000988,.00234,.00088):vec3(.00604,.00738,.00565);
	vec3 curl=vec3(.00,-.0043,.00164)*local_time;
	vec3 solar_uv=sun_dir*stretch*(valley?97.:13.8);
	float far_filter=smoothstep(9.,33.,step_len)*(valley?.0:1.);
	for(int i=0;i<38;i++){
		if(i>=count || transmission<.011)break;
		float enter=near_t+step_len*float(i);
		if(enter>=far_t)break;
		float stride=min(step_len,far_t-enter);
		float distance_m=enter+stride*.5;
		vec3 at=eye+ray*distance_m;
		vec3 local=at+shelf;
		vec2 radial=at.xz/bounds.xz;
		float edge=valley?smoothstep(254.,515.,distance_m)*(1.-smoothstep(1430.,2090.,distance_m)):
			1.-smoothstep(.31,.985,dot(radial,radial));
		edge*=1.-smoothstep(.79,.995,abs(at.y/bounds.y));
		if(edge<.005)continue;

		vec3 p=start+ray*distance_m;
		vec3 uv=p*stretch;
		float profile=0.;
		float contact=0.;
		float top=0.;
		float seed=field(vec3(uv.xz*.846,local_time*.0091+9.08));
		// The upper bank turns upwards behind the crown. At the front a
		// sheltered channel keeps both bridge decks and the falls legible.
		float y_scale=1.;
		if(valley){
			y_scale=.0158;
			top=at.y*y_scale+(seed-.51)*1.39-.127*tide;
			profile=.396*abs(top)+.037-.031*tide;
		}else{
			float back=smoothstep(34.,198.,-local.z);
			float crest=smoothstep(68.,196.,abs(local.x)-.22*local.z);
			float gully=1.-smoothstep(54.,163.,length(local.xz*vec2(.73,.87)));
			// Upslope flow breaks across the two wings of the island.
			// Leave an opening between the foreground banks for the falls.
			vec2 flank=vec2(abs(local.x)-89.,local.z-68.)/vec2(89.,88.);
			float eddy=1.-smoothstep(.06,1.35,dot(flank,flank));
			float lift=-71.+34.*back+42.*crest-4.*gully+6.*tide+eddy*(23.+14.*(seed-.5));
			y_scale=1./(71.+26.*back+9.*crest);
			top=(local.y-lift)*y_scale+(seed-.5)*.67;
			contact=cliff_mist(local+vec3(6.,19.,-8.)*(seed-.5));
			profile=.442*abs(top)-.049;
			profile+=gully*.20*smoothstep(-37.,-2.,local.y);
		}
		if(abs(top)>1.36 && contact<.04)continue;
		vec3 swell_uv=uv*.396+vec3(.73,.02*tide,.34);
		vec2 broad=textureLod(billows,swell_uv,0.).rg;
		// Rotate the fine scale so separate octave periods do not line up.
		uv+=.077*vec3(seed-.5,broad.r-.5,broad.g-.5)+.27*curl;
		vec2 cells=textureLod(billows,uv,0.).rg;
		float mass=.51*broad.r+.105*broad.g+.385*cells.r;
		float d=mass-.473-profile+swell;
		if(contact>.0){
			float collar=.39*contact-.225+.49*(cells.r-.48)+.24*(broad.g-.5);
			d=mix(d,max(d,collar),smoothstep(.0,.26,contact));
			top=mix(top,.27,contact);
		}
		if(d<-.118)continue;
		float erosion=(cells.g-.5)*.15;
		if(fine && !valley && d<.195 && far_filter<.94){
			vec2 fray=textureLod(billows,uv.zxy*2.79+curl,0.).rg;
			erosion+=dot(fray-vec2(.5),vec2(.097,.056))*(1.-far_filter);
		}
		d+=erosion;
		float density=smoothstep(-.055,.168,d)*edge;
		if(density<.001)continue;
		// Short sunlight probes in the creases and a longer one for
		// light passing through an adjoining billow in the upper bank.
		vec2 lit=textureLod(billows,uv+solar_uv,0.).rg;
		vec2 high=textureLod(billows,swell_uv+solar_uv*.905,0.).rg;
		float gradient=(cells.r-lit.r)*.375+(broad.r-high.r)*.49+(broad.g-high.g)*.106;
		float far_height=top+sun_dir.y*(valley?1.21:.35);
		float intercept=d-gradient+.41*(abs(top)-abs(far_height));
		float optical=1.05*density+1.69*smoothstep(-.055,.17,intercept);
		if(!valley && fine){
			vec2 far_side=textureLod(billows,swell_uv+solar_uv*1.95,0.).rg;
			float h=max(.0,abs(top+sun_dir.y*.81)-.12);
			float column=dot(far_side,vec2(.72,.28))-.411-.395*h;
			optical+=1.65*smoothstep(-.083,.166,column);
		}
		float through=exp(-optical*.726);
		float shadowed=0.;
		if(!valley)shadowed=overhang(local);
		float diffuse=clamp(.39+gradient*1.61+.26*top-.43*d,.035,1.);
		float powder=1.-exp(-density*3.16);
		float ray_light=through*(.28+.92*powder+.35*diffuse)+.25*diffuse*diffuse;
		ray_light*=1.-.76*shadowed;
		float lining=(.119+.38*forward+1.22*glint)*through*(1.-density)*(.22+.67*diffuse);
		vec3 source=shade*(.73+.19*top+.53*through)+sunlight*ray_light*(.86+.26*forward)+silver*lining*(1.-.81*shadowed);
		float veil=mix(close_veil,1.,smoothstep(15.,142.,distance_m));
		float a=1.-exp(-density*stride*(valley?.0048:.086));
		float visible=transmission*a*veil;
		sum+=source*visible;
		opacity+=visible;
		transmission*=1.-a;
	}
	ALBEDO=sum/max(.0001,opacity)+vec3(.24,.31,.44)*planet_weather.w;
	ALPHA=opacity*dim;
}
