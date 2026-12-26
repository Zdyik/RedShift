shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "res://shaders/relay_reflect.gdshaderinc"
uniform float door=0.;
varying flat float finish_id;
void vertex(){
	finish_id=COLOR.r;
	// Only the sliding leaves carry a displacement in the secondary UV.
	if(finish_id<.04) VERTEX.x+=UV2.x*door;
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
