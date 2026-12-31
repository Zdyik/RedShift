// Approach hoop. Keep the silhouette and mean output at navigation
// distance. The near view resolves inner filaments and projector joins.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform float power=5.;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
}
void fragment(){
	vec2 radial=normalize(pos.xz);
	float along=atan(pos.z,pos.x)*64./6.2831853;
	float fw=max(length(fwidth(pos)),.001);
	float join=1.-smoothstep(.004,.047,abs(fract(along+.5)-.5));
	float pixels=1.-smoothstep(.11,.61,fw);
	float incidence=clamp(dot(NORMAL,VIEW),0.,1.);
	float line=incidence*incidence;
	float lobe=.39+1.55*line*line;
	float comb=cos(dot(pos.xz,radial)*29.)*(1.-smoothstep(.033,.101,fw));
	float transmission=mix(1.,(lobe+.16*comb)*(1.-.67*join),pixels);
	ALBEDO=vec3(.002,.007,.017);
	EMISSION=vec3(.022,.342,1.)*power*transmission;
	ALPHA=.42;
}
