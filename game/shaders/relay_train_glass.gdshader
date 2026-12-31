shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "res://shaders/relay_reflect.gdshaderinc"
uniform float door=0.;
uniform sampler2D rain_film : repeat_enable, filter_linear_mipmap;
varying vec3 stock;
varying vec3 placed;
varying flat float finish_id;
void vertex(){
	finish_id=COLOR.r;
	stock=VERTEX;
	// Only the sliding leaves carry a displacement in the secondary UV.
	if(finish_id<.04) VERTEX.x+=UV2.x*door;
	placed=VERTEX;
}
void fragment(){
	vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
	float facing=clamp(dot(VIEW,n),0.,1.);
	float fres=arch_fresnel(facing);
	float range=length(VERTEX);
	float fade=1.-smoothstep(66.,113.,range);
	float windshield=step(.9,finish_id);
	bool enamel=finish_id>.04 && finish_id<.9;
	vec3 reflection=skylight(ray,clamp(.45+log2(1.+range*.14)+windshield*.58+(enamel?1.14:0.),.4,3.85));
	// The smoked cab has a physical opaque backing. Side windows stay
	// transparent at eye level for the rider looking out across the deck.
	vec3 smoke=mix(vec3(.014,.045,.072),vec3(.006,.021,.042),windshield);
	vec3 film=reflection*vec3(.66,.84,.97)*(.64+.79*fres);
	// Anti-glare coating above the driver's sightline. Leave a darker
	// ceramic border where the curved glass meets the seal.
	float brow=smoothstep(1.92,2.64,UV.y);
	float ceramic=smoothstep(2.21,2.45,abs(UV.x));
	film*=mix(1.,(.43+.22*fres)*(1.-.45*brow-.28*ceramic),windshield);
	ALBEDO=smoke+film;
	ALPHA=fade*mix(.153+.35*fres,.87+.1*fres,windshield);
	if(!enamel){
		// Rain stays on the pane when the motor translates it. Project
		// the saloon coves onto the inside face in car-local coordinates.
		vec2 chart=mix(stock.xy,UV,windshield);
		float water=texture(rain_film,chart*vec2(3.92,.49)).r;
		float mist=texture(rain_film,chart*vec2(.86,1.44)).r;
		float veil=clamp(.21+2.2*(water-.656)+.73*(mist-.66),0.,1.);
		veil*=.13+.87*(1.-smoothstep(.69,1.35,stock.y));
		ALBEDO+=vec3(.054,.077,.086)*veil;
		ALPHA+=fade*veil*.056;
		vec3 local_ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,n));
		float along=(2.526-placed.y)/max(.001,local_ray.y);
		vec3 hit=placed+local_ray*along;
		float off=abs(abs(hit.z)-.988);
		float blur=.034+min(.23,.036*along)+.037*veil;
		float cove=1.-smoothstep(.014,blur,off);
		float edge=1.-smoothstep(6.35,8.53,abs(hit.x));
		float visibility=smoothstep(.018,.17,local_ray.y)*edge*(1.-windshield);
		ALBEDO+=vec3(.193,.49,.733)*cove*visibility;
	}
	if(enamel){
		// Clearcoat and flush access panels on the curved fairing use
		// the same reflection lookup as the light covers and glazing.
		vec2 p=vec2(abs(UV.x),UV.y);
		float px=max(.0003,length(fwidth(UV)));
		vec2 delta=abs(p-vec2(.78,.009))-vec2(.228,.09);
		float sdf=length(max(delta,vec2(0.)))+min(max(delta.x,delta.y),0.)-.033;
		float joint=min(abs(sdf),min(abs(p.x-1.19),abs(p.x-2.17)));
		float cut=(1.-smoothstep(.002,.007+.4*px,joint))*min(1.,.013/px);
		float bolt=(1.-smoothstep(.008,.013+.38*px,length(abs(p-vec2(.78,.009))-vec2(.217,.079))))*min(1.,.022/px);
		float line=max(cut*.79,bolt);
		ALBEDO=mix(reflection*1.05,vec3(.026,.036,.044),line);
		ALPHA=fade*mix(.115+.26*fres,.82,line);
	}
}
