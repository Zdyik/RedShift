// The same 13 m shaft, 3 m width and 2.34 m pointed ends as bridge.gd.
// Integrate the visible front faces of the convex cutwater only. From
// water level the projected angle is the bottom arc minus the top arc.
vec2 pier_face(vec2 p, vec2 a, vec2 b, float height, vec3 ray, float aa) {
	vec2 axis = normalize(b-a);
	vec2 outward = vec2(axis.y,-axis.x);
	float d = dot(p-a,outward);
	if (d<=0. || d>2.6) return vec2(0.);
	vec2 u = a-p, v = b-p;
	float area = d*length(b-a);
	float bottom = atan(area,dot(u,v));
	float arc = sqrt(area*area+height*height*dot(b-a,b-a));
	float top = atan(arc,dot(u,v)+height*height)*area/arc;
	float view = (bottom-top)/TAU;
	float toward = -dot(ray.xz,outward);
	float t = d/max(.0001,toward);
	float x = dot(p-a+ray.xz*t,axis);
	float inside = min(min(x,length(b-a)-x),height-t*ray.y);
	float intersect = smoothstep(.0,.08,toward)*smoothstep(-aa,aa,inside);
	float distance_m = length(p-a-axis*clamp(dot(p-a,axis),0.,length(b-a)));
	return vec2(view,intersect)*(1.-smoothstep(1.15,2.6,distance_m));
}

vec2 river_supports(vec2 bridge, vec2 quay, float height, vec3 ray, float pixel) {
	vec2 cover = vec2(.0);
	if (abs(bridge.x)<11.5 && abs(bridge.y)<40.) {
		vec2 p = bridge;
		p.y -= (p.y<0. ? -1. : 1.)*(abs(p.y)<24.5 ? 13.5 : 35.5);
		if (abs(p.y)<4.1) {
			float aa = clamp(pixel,.012,.12);
			vec2 a=vec2(6.5,1.5), b=vec2(8.84,0.), c=vec2(6.5,-1.5);
			float h = max(.06,1.04-height);
			cover += pier_face(p,c,b,h,ray,aa);
			cover += pier_face(p,b,a,h,ray,aa);
			cover += pier_face(p,a,-c,h,ray,aa);
			cover += pier_face(p,-c,-b,h,ray,aa);
			cover += pier_face(p,-b,-a,h,ray,aa);
			cover += pier_face(p,-a,c,h,ray,aa);
		}
	}
	// Only the second city has this wharf. Its four low landings and
	// the tall bays have different rod counts and different head heights.
	if (quay.x>53. && quay.x<199. && quay.y>620. && quay.y<651.) {
		if (quay.y<623.) {
			float x = clamp(round((quay.x-60.)/12.),.0,11.)*12.+60.;
			float rod = clamp(round((quay.x-x)/2.266+2.5),.0,5.)-2.5;
			cover = cylinder_cover(quay-vec2(x+2.266*rod,621.74),.149,3.77-height,ray,pixel);
		} else {
			float x = quay.x<126. ? (quay.x<84. ? 66. : 102.) : (quay.x<168. ? 150. : 186.);
			vec2 p = quay-vec2(x,639.7);
			vec2 foot = vec2(p.x<0. ? -2.265 : 2.265,p.y<0. ? -5.74 : 5.74);
			cover = cylinder_cover(p-foot,.149,.47-height,ray,pixel);
			float rod = clamp(round(p.x/2.866+2.5),.0,5.)-2.5;
			foot = vec2(rod*2.866,p.y<8. ? 6.26 : 9.74);
			cover = max(cover,cylinder_cover(p-foot,.149,.47-height,ray,pixel));
		}
	}
	return min(cover,vec2(.5,1.));
}
