// The galaxy is distant. Only the nearer stars move with the atlas camera.
shader_type sky;
#include "res://shaders/common.gdshaderinc"

float field(vec3 ray, float scale, float density, float radius) {
	vec3 p = ray * scale;
	vec3 id = floor(p);
	vec3 st = hash33(id);
	vec3 center = id + .18 + st * .64;
	vec3 delta = center - dot(center,ray)*ray;
	float w = dot(delta,delta)/(radius*radius);
	return step(1.-density,st.x) * (.18+.82*st.y) * exp(-w);
}
void sky(){
	vec3 v = EYEDIR;
	// Interleaved dust and emission layers with a ragged, edge-lit molecular front.
	vec3 q = v * 3.25 + vec3(27.3,11.5,81.2);
	float f = fbm3(q,5);
	float folds = fbm3(q*2.15+f*4.,6);
	float gas = fbm3(q*5.2+vec3(folds,f,folds)*3.,6);
	float filaments = fbm3(q*16.+gas*3.,5);
	float dust = .60*folds+.26*gas+.14*filaments;
	float belt = dot(v, normalize(vec3(-.46,.91,-.55))) + .34*(f-.46) + .15*(dust-.52);
	float mist = exp(-abs(belt)*6.);
	float cloud = exp(-abs(belt + .25*(dust-.49))*12.);
	float bright = max(0.,dust-.27)*3.2;
	float mask = smoothstep(.35,.64,gas+.21*folds-.085);
	float dark = smoothstep(.5,.79,folds+(.5-f)*.58+.34*(filaments-.5));
	vec3 teal = mix(vec3(.016,.058,.102),vec3(.028,.48,.53),smoothstep(.32,.68,f));
	vec3 fire = mix(vec3(.18,.025,.11),vec3(.93,.32,.12),smoothstep(.34,.69,f));
	vec3 tint = mix(teal,fire,smoothstep(.00,.14,belt+.2*(f-.5)));
	vec3 sky = vec3(.0018,.0046,.012) + vec3(.008,.018,.043)*f*f;
	sky += (.16*mist+.48*cloud)*tint*bright*bright*mix(.16,1.,mask);
	sky += vec3(.2,.36,.53)*mist*pow(max(.0,gas+.3*filaments-.4),3.);
	sky *= 1.-.93*dark;
	float stars = field(v,142.,.17,.071)*1.27+field(v,257.,.21,.109)*.45;
	stars += field(v,425.,.26,.16)*(.075+.33*cloud);
	sky += mix(vec3(.53,.78,1.),vec3(1.,.85,.63),f)*stars*(1.-.91*dark);
	COLOR = sky;
}
