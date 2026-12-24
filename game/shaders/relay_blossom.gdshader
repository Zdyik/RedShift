shader_type spatial;
render_mode cull_disabled;
uniform bool drift=false;
varying vec3 petal;
void vertex(){
	vec3 p=VERTEX;
	if(drift){
		float id=COLOR.b*137.;
		float t=TIME*(.68+.41*COLOR.b)+id;
		float h=mod(6.3-t,5.1);
		float u=sin(t*1.9),v=cos(t*1.9);
		p.xz+=vec2(.62*sin(t+id)+.34*sin(t*2.3),.62*cos(t*.85)+.27*sin(t*1.8));
		p.y+=h;
		p.xz+=vec2(UV.x*(u-1.),UV.x*v);
		p.y+=UV.y*v;
	}
	VERTEX=p;
	petal=mix(vec3(.79,.32,.42),vec3(.99,.77,.71),COLOR.g);
}
void fragment(){
	vec2 p=UV/max(UV2,vec2(.0001));
	if(dot(p,p)>.98 || p.y>.79+abs(p.x)) discard;
	ALBEDO=petal;
	EMISSION=petal*.32;
	ROUGHNESS=.75;
}
