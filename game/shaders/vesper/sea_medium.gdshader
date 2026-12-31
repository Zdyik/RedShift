shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/vesper/sea_grid.gdshaderinc"

float ocean_vertex_height(vec2 p,vec2 eye,float t){
	vec4 coast=ocean_coast(p,eye);
	float h=swell(p,t).z;
	if(coast.w>0.)h+=quay_level(dot(vec2(-coast.y,coast.x),p),coast.z,t)*coast.w;
	return h;
}

// Locate the triangle touched by the near plane. PlaneMesh splits
// each quad between (0,1) and (1,0) in increasing local x,z.
float dive_height(vec2 local_xz,vec3 eye,vec3 centre){
	vec2 origin=ocean_anchor(eye.xz);
	vec2 p=local_xz-origin;
	vec2 reach=abs(local_xz+origin_m);
	if(max(reach.x,reach.y)<boundary_m)return -100.;
	vec2 low=floor(p/.11)*.11;
	vec2 high=low+.11;
	if(max(abs(p.x),abs(p.y))>8.14){
		// Away from the dense strip the 45 outer intervals grow as x^5.
		vec2 first=vec2(0.),last=vec2(119.);
		for(int i=0;i<7;i++){
			vec2 m=floor((first+last)*.5);
			bvec2 left=lessThanEqual(ocean_spacing(m),abs(p));
			first=mix(first,m,left);
			last=mix(m,last,left);
		}
		vec2 a=sign(p)*ocean_spacing(first);
		vec2 b=sign(p)*ocean_spacing(last);
		low=min(a,b);
		high=max(a,b);
	}
	vec2 f=(p-low)/max(high-low,vec2(.00001));
	bool upper=f.x+f.y>1.;
	vec2 corner=upper?high:low;
	vec2 span=upper?low-high:high-low;
	vec2 w=upper?1.-f:f;
	float base=ocean_vertex_height(origin+corner,eye.xz,TIME);
	float x=ocean_vertex_height(origin+corner+vec2(span.x,0.),eye.xz,TIME);
	float z=ocean_vertex_height(origin+corner+vec2(0.,span.y),eye.xz,TIME);
	return centre.y+base+dot(w,vec2(x,z)-base);
}

#include "res://shaders/dive_medium.gdshaderinc"
