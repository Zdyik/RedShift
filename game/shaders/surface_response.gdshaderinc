// View-space cotangent frame for metre UVs, curved decks and projected masonry.
// No extra tangent vertex stream. Keep mirrored UVs and reject collapsed charts.
vec3 relief_normal(vec3 position, vec3 n, vec2 chart, vec2 xy, float relief_strength) {
	vec3 a = cross(dFdy(position), n);
	vec3 b = cross(n, dFdx(position));
	vec2 du = dFdx(chart);
	vec2 dv = dFdy(chart);
	vec3 t = a * du.x + b * dv.x;
	vec3 v = a * du.y + b * dv.y;
	float scale2 = max(dot(t,t), dot(v,v));
	float scale = inversesqrt(max(1.e-20,scale2));
	// The OpenGL maps have +Y toward the top of a texture.
	vec2 slope = xy * 2.0 - 1.0;
	return normalize(n + (slope.x*t - slope.y*v)*scale*relief_strength);
}

// Widen the specular lobe by the normal variance across one pixel, capped
// at silhouettes. The finish stays glossy where the reflection is resolved.
float filtered_roughness(float perceptual, vec3 n) {
	vec3 dx = dFdx(n);
	vec3 dy = dFdy(n);
	float variance = min(.032, .155*(dot(dx,dx)+dot(dy,dy)));
	float a = perceptual*perceptual;
	return clamp(sqrt(sqrt(a*a+variance)),.065,1.);
}
vec2 local_chart(vec3 p, vec3 n) {
	vec3 w=abs(n);
	return w.y>max(w.x,w.z) ? p.xz : (w.x>w.z ? p.zy : p.xy);
}
