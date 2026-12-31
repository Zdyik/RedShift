// As in Miskatonic Studio's Raindrops Glass (Godot Shaders, CC0), sample
// the opaque scene under the transparent sheet. Here two refractive
// interfaces turn the image over inside each convex cap. Looking out of
// an apartment and looking into a taxi traverse the pair in reverse.
uniform sampler2D rain_scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D rain_depth : hint_depth_texture, repeat_disable, filter_nearest;

vec3 cap_lens(vec3 normal,vec3 tilt,vec3 sight,vec2 uv,float pane_z,mat4 proj,mat4 inv_proj,bool inside){
	vec3 entry=inside ? normal : normalize(normal+tilt);
	vec3 exit_face=inside ? normalize(normal-tilt) : normal;
	vec3 ray=refract(-sight,entry,1./1.333);
	vec3 transmitted=refract(ray,exit_face,1.333);
	vec3 bounced=reflect(ray,exit_face);
	float escape=smoothstep(.0,.057,-transmitted.z);
	vec3 through=mix(bounced,transmitted,escape);
	vec2 delta=through.xy/max(.34,abs(through.z))+sight.xy/max(.34,sight.z);
	delta*=vec2(proj[0].x,proj[1].y)*.39;
	delta/=1.+3.2*length(delta);
	// At screen edges shorten the transmitted ray, and reject sharp
	// foreground intrusions (mullions and wing mirrors in particular).
	vec2 range=abs(uv-.5);
	vec2 scale=(.501-range)/max(abs(delta),vec2(.0001));
	delta*=clamp(.94*min(scale.x,scale.y),.0,1.);
	float raw=textureLod(rain_depth,uv+delta,.0).r;
	float depth=-inv_proj[3].z/max(.00001,inv_proj[2].w*raw+inv_proj[3].w);
	vec2 hit=uv+delta*smoothstep(-.03,.03,depth-pane_z);
	vec3 colour=textureLod(rain_scene,hit,.0).rgb;
	return min(colour,vec3(4.))*(.37+.61*escape);
}
