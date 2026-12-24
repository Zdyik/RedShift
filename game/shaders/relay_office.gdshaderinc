#include "res://shaders/relay_reflect.gdshaderinc"
// Parallax approximation for unloaded storeys. All dimensions use the
// same 3.8 m module as the accessible suites.
vec3 atelier(vec2 p,vec2 slope,vec3 film,vec3 environment,float fres,float id,float quality){
	vec2 q=fract(p);
	vec2 cell=floor(p);
	float seed=hash12(cell+vec2(id*5.18,id*13.3));
	float warm=hash12(cell+vec2(7.1,id*46.));
	float asleep=mix(.13,1.,smoothstep(.54,.78,seed));
	vec3 light=mix(vec3(.55,.72,.79),vec3(1.,.659,.346),warm)*asleep;
	vec2 back=q+slope*.87;
	vec2 wall=min(back,1.-back);
	float inside=smoothstep(.0,.047,min(wall.x,wall.y));
	float ceiling=1.-smoothstep(.016,.041,abs(q.y-.851+clamp(slope.y,-.32,.32)*.21));
	float beam=ceiling*smoothstep(.0,.12,q.x)*smoothstep(.0,.14,1.-q.x);
	float join=step(.94,fract(back.x*3.+seed))*inside;
	float reveal=smoothstep(0.,.23,q.y)*smoothstep(.0,.145,1.-q.y);
	float curtains=smoothstep(.592,.91,warm)*(1.-smoothstep(.052,.48,abs(q.y-.55)))*(.64+.36*cos(back.x*58.));
	float desk=smoothstep(.0,.015,.217-back.y)*step(.17,back.x)*step(back.x,.8);
	float depth=(mix(.029,.144,inside)-.084*join+.09*curtains)*(1.-.65*desk);
	float rail=(1.-smoothstep(.0,.017,abs(back.y-.57)))*inside*step(.68,seed);
	float shadow=1.-smoothstep(.113,.156,q.y);
	vec3 room=light*((depth+.47*beam*quality+.27*rail)*reveal+.016);
	vec3 sheen=environment*mix(vec3(.194,.309,.41),film,.101);
	vec3 reflected=sheen*(.47+fres*.59)+vec3(.003,.009,.016);
	return mix(room+reflected,reflected*.45,shadow*.77);
}
