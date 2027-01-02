shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/rain_glass.gdshaderinc"
varying vec2 metres;
varying flat vec3 eye;
varying flat float lights;
void vertex(){
	metres = VERTEX.xy*vec2(37.66,3.8);
	vec3 sight = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	eye = vec3(dot(sight,normalize(MODEL_MATRIX[0].xyz)),sight.y,dot(sight,normalize(MODEL_MATRIX[2].xyz)));
	lights = COLOR.a;
}
// Intersect the reflected sightline with the two real diffuser strips.
// Account for the 38 mm offset between the pane centre and the inside face.
float ceiling(vec2 p) {
	vec3 ray = vec3(p,-.038)-eye;
	vec2 hit = vec2(p.x,-.038)+ray.xz*((1.83-p.y)/max(.001,ray.y));
	float dx = hit.x;
	float dz = hit.y;
	float offset = min(abs(dz+2.9),abs(dz+5.86));
	return smoothstep(.013,.15,ray.y)*(1.-smoothstep(15.38,15.54,abs(dx)))*
			(.78*(1.-smoothstep(.021,.103,offset))+.22*exp(-4.2*offset));
}
void fragment(){
	vec3 pane=NORMAL;
	vec3 axis=normalize((VIEW_MATRIX*MODEL_MATRIX)[0].xyz);
	vec3 up=normalize((VIEW_MATRIX*MODEL_MATRIX)[1].xyz);
	float pixel=max(.00005,length(fwidth(metres))*.58);
	vec4 rain=beaded_rain(metres*.71,pixel*.71,TIME,1.,1.);
	if(pixel<.012){
		vec4 stream=runnel(metres*.51+.39,pixel*.51,TIME,.087,35.6);
		rain.z*=1.-.91*stream.w;
		rain=capillary_join(rain,stream);
	}
	rain.zw*=driving_rain(mat3(INV_VIEW_MATRIX)*(-pane));
	float joint=min(1.63-abs(metres.y),abs(fract(metres.x/3.76+.5)-.5)*3.76-.071);
	float mist=(1.-smoothstep(.0,.24,joint))*(.63+.37*sin(83.*metres.x+sin(31.*metres.x)));
	mist*=(1.-.91*rain.w)*(.15+.85*planet_weather.y);
	float fresnel=pow(1.-clamp(abs(dot(VIEW,pane)),0.,1.),3.);
	float strip=ceiling(metres)*lights;
	float alpha=clamp(.088+.33*fresnel+.25*mist+.27*strip,.04,.71);
	vec3 glow=vec3(.46,.66,.81)*(.21*fresnel+.1*mist)+vec3(.94,.79,.62)*strip;
	vec3 tint=vec3(.063,.126,.155);
	float response=.14;
	// Condensation between the beads scatters some of the transmitted
	// light. Water cleared by the last run reveals sharp windows again.
	float damp=(1.-smoothstep(1.4,4.6,length(VERTEX)))*(.76+.24*sin(7.8*metres.x+metres.y))*(1.-rain.w);
	damp*=.17+.83*planet_weather.y;
	if(damp>.001){
		vec2 step_uv=3.2/VIEWPORT_SIZE;
		vec3 haze=textureLod(rain_scene,SCREEN_UV+step_uv,.0).rgb+textureLod(rain_scene,SCREEN_UV-step_uv,.0).rgb;
		step_uv.y*=-1.;
		haze+=textureLod(rain_scene,SCREEN_UV+step_uv,.0).rgb+textureLod(rain_scene,SCREEN_UV-step_uv,.0).rgb;
		float scattered=.32*damp;
		float combined=alpha+(1.-alpha)*scattered;
		glow=mix(glow,haze*.24,scattered/combined);
		tint*=alpha/combined;
		alpha=combined;
	}
	if(rain.z>.001){
		vec3 tilt=wet_tilt(pane,axis,up,rain.xy);
		tilt*=inversesqrt(max(.14,1.-dot(tilt,tilt)));
		vec3 lens=cap_lens(pane,tilt,VIEW,SCREEN_UV,-VERTEX.z,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,true);
		vec3 face=normalize(pane-tilt);
		float rim=pow(1.-clamp(abs(dot(VIEW,face)),.0,1.),3.);
		float reflected=ceiling(metres+rain.xy*.46)*lights;
		// The lower edge catches the sky, the upper one reflects the
		// street. Both are broken up by the actual buildings behind it.
		float sky=clamp(-rain.y+.14*dot(VIEW,up),.0,1.);
		float edge=smoothstep(.34,.79,length(rain.xy));
		float band=exp(-47.*pow(abs(sky-.49+.17*rain.xy.x),2.));
		lens*=.91-.43*rim-.33*edge;
		lens+=vec3(.15,.31,.54)*sky*(.6+rim)+vec3(.83,.64,.42)*reflected;
		vec3 reflected_city=textureLod(rain_scene,SCREEN_UV+vec2(.033,-.12),.0).rgb;
		vec3 glint=vec3(.33,.53,.71)+.55*min(vec3(.94),sqrt(max(vec3(.0),reflected_city)));
		lens+=glint*band*(.041+edge);
		vec2 hotspot=rain.xy-vec2(-.26,.61);
		lens+=vec3(.88,.59,.31)*exp(-dot(hotspot,hotspot)*47.);
		float combined=alpha+(1.-alpha)*rain.z;
		glow=mix(glow,lens,rain.z/combined);
		tint*=1.-rain.z;
		alpha=combined;
		NORMAL=normalize(pane-rain.z*tilt);
		response=mix(response,.32,rain.z);
	}
	ALBEDO=tint;
	EMISSION=glow;
	ROUGHNESS=.18+.21*mist-.098*rain.z-.042*rain.w;
	SPECULAR=response;
	ALPHA=alpha;
}
