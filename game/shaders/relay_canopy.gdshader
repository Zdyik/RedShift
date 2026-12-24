shader_type spatial;
render_mode unshaded,cull_disabled;
uniform int region=0;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
	vec2 p=point.xz*.025;
	float v=sin(p.x*.57+p.y*1.5+sin(p.y*3.+p.x));
	float glow=.5+.5*sin(p.y*2.6+p.x*.84+.72*v);
	vec3 c=mix(vec3(.08,.28,.4),vec3(.44,.66,.67),glow);
	if(region==1)c=mix(vec3(.22,.09,.059),vec3(.64,.35,.163),glow);
	if(region==2){
		float aur=sin(p.y*3.27+sin(p.x*1.39+TIME*.06)+v*.7);
		float ray=pow(.5+.5*aur,4.)*(.72+.28*sin(p.x*33.+v));
		c=vec3(.018,.034,.095)+mix(vec3(.038,.51,.44),vec3(.26,.145,.53),glow)*ray;
		vec2 cell=floor(p*14.);
		float seed=fract(sin(dot(cell,vec2(41.4,56.8)))*13251.);
		c+=step(.91,seed)*smoothstep(.11,0.,length(fract(p*14.)-.5))*.82;
	}
	ALBEDO=c;
}
