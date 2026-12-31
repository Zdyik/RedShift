// Linear scan residuals. RGB is deliberately not decoded as sRGB.
// 0 honed stone, 1 fractured stone, 2 worn wood, 3 worked metal, 4 cleaved slate.
uniform sampler2DArray finish_scans : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool finish_detail = false;

vec4 sample_finish(vec2 st, float layer) {
	vec2 du=dFdx(st), dv=dFdy(st);
	vec4 field=textureGrad(finish_scans,vec3(st,layer),du,dv);
	vec2 slope=field.xy*2.-1.;
	// Second moments survive mip filtering. Only transfer unresolved
	// variation to the specular lobe, never count the visible slope twice.
	return vec4(slope.x,-slope.y,field.z-.5,max(.0,field.w-dot(slope,slope)));
}

void finish_lobe(vec4 scan, float amount, float rubbed, float moisture, float gain,
		inout float roughness) {
	float polish=clamp(rubbed,0.,1.);
	float dry=1.-.78*clamp(moisture,0.,1.);
	float tooth=scan.z;
	// Worn ridges retain a narrow reflection. Pits in the same casting
	// are left rough. Existing water films retain their lower roughness.
	float delta=gain*tooth-polish*(.155-.18*tooth);
	float r=clamp(roughness+delta*amount*dry,.105,.985);
	float variance=scan.w*amount*amount*dry*dry;
	roughness=mix(roughness,min(1.,sqrt(sqrt(r*r*r*r+.073*variance))),min(1.,amount*6.));
}

// Derive the shading basis from this face's own parameterisation. No
// screen-space noise and no tangent requirement for generated meshes.
void tooling(vec3 eye, vec2 st, float layer, float amount, float rubbed, float moisture,
		inout vec3 n, inout float roughness) {
	vec2 dx=dFdx(st), dy=dFdy(st);
	vec3 a=cross(dFdy(eye),n), b=cross(n,dFdx(eye));
	vec3 t=a*dx.x+b*dy.x, h=a*dx.y+b*dy.y;
	float footprint=max(length(dx),length(dy));
	float mask=amount*(1.-smoothstep(.035,.16,footprint));
	vec4 scan=sample_finish(st,layer);
	// Offset a second, wider cut so long lengths of stock don't show a
	// repeated stripe. Both channels use the original scan's grain axis.
	vec4 broad=sample_finish(st*.327+vec2(.413,.719),layer);
	scan=mix(scan,broad,.36);
	float relief=layer==0. ? .38 : (layer==3. ? .25 : .42);
	float amp=mask*(1.-.57*rubbed)*(1.-.64*moisture)*relief;
	vec3 grad=t*scan.x+h*scan.y;
	n=normalize(n+grad*inversesqrt(max(1.e-18,max(dot(t,t),dot(h,h))))*amp);
	finish_lobe(scan,mask,rubbed,moisture,layer==3. ? .78 : .68,roughness);
}

// Rock has no preferred UV seam. Project three slope fields in the
// original stone frame and differentiate in metres even at a UV split.
void rock_grain(vec3 eye, vec3 p, vec3 guide_n, float amount, float damp,
		inout vec3 n, inout float roughness) {
	vec3 w=abs(guide_n);
	w*=w; w*=w;
	w/=max(.0001,w.x+w.y+w.z);
	vec3 q=p*1.67;
	vec4 a=sample_finish(q.zy,1.);
	vec4 b=sample_finish(q.xz,1.);
	vec4 c=sample_finish(q.xy,1.);
	vec3 slope=vec3(0.,a.y,a.x)*w.x+vec3(b.x,0.,b.y)*w.y+vec3(c.x,c.y,0.)*w.z;
	vec3 ax=cross(dFdy(eye),n), ay=cross(n,dFdx(eye));
	vec3 dx=dFdx(p), dy=dFdy(p);
	float px=max(length(dx),length(dy));
	float fade=amount*(1.-smoothstep(.025,.103,px));
	float scale=max(1.e-10,abs(dot(dFdx(eye),ax)));
	vec3 grad=(ax*dot(slope,dx)+ay*dot(slope,dy))/scale;
	n=normalize(n+grad*inversesqrt(1.+dot(grad,grad))*.74*fade*(1.-.53*damp));
	finish_lobe(a*w.x+b*w.y+c*w.z,fade,.08,damp,.82,roughness);
}
