// Requires finish_detail.gdshaderinc. Each layer is linear data, including
// a variance mip pyramid for frequencies finer than the pixel footprint.
// The 8 m and 32 m periods divide all three planets' rebase grids exactly.
// On the moving station use metric deck coordinates, never scene translation.
void horizon_surface(vec3 eye,vec3 metric,float layer,inout vec3 n,inout float rough) {
	vec3 dx=dFdx(metric),dy=dFdy(metric);
	float footprint=max(length(dx),length(dy));
	float gate=smoothstep(19.,47.,length(eye))*(1.-smoothstep(.48,1.48,footprint));
	if(finish_detail && gate>.0) {
		vec3 area=abs(cross(dx,dy));
		vec3 w=area/max(1.e-9,max(max(area.x,area.y),area.z));
		w*=w; w*=w;
		w/=max(.0001,w.x+w.y+w.z);
		vec3 q=metric*.125;
		vec3 du=dx*.125, dv=dy*.125;
		// Independent gradients on all three planes, including thin returns.
		// Zero-area projections can hit the anisotropy limit while making
		// no contribution on an axis-aligned wall. Skip the degenerate axes.
		vec4 a=vec4(.5,.5,.5,0.),b=a,c=a;
		if(w.x>.001)a=textureGrad(finish_scans,vec3(q.zy,layer),du.zy,dv.zy);
		if(w.y>.001)b=textureGrad(finish_scans,vec3(q.xz,layer),du.xz,dv.xz);
		if(w.z>.001)c=textureGrad(finish_scans,vec3(q.xy,layer),du.xy,dv.xy);
		vec4 field=a*w.x+b*w.y+c*w.z;
		vec2 u=(a.xy-.5)*vec2(2.,-2.);
		vec2 v=(b.xy-.5)*vec2(2.,-2.);
		vec2 s=(c.xy-.5)*vec2(2.,-2.);
		vec3 slope=vec3(0.,u.y,u.x)*w.x+vec3(v.x,0.,v.y)*w.y+vec3(s,0.)*w.z;
		vec3 tx=cross(dFdy(eye),n),ty=cross(n,dFdx(eye));
		vec3 grad=(tx*dot(slope,dx)+ty*dot(slope,dy))/max(1.e-10,abs(dot(tx,dFdx(eye))));
		float wet=1.-smoothstep(.17,.48,rough);
		float metal=1.-step(.1,abs(layer-3.));
		float relief=gate*(1.-.62*wet)*mix(.41,.23,metal);
		n=normalize(n+grad*inversesqrt(1.+dot(grad,grad))*relief);
		// Sample a weathering field an octave pair above the cuts. Choose a
		// projection by area, sharing weights across rounded bevels.
		vec3 p=q*.25;
		vec3 x=du*.25,y=dv*.25;
		vec3 broad=vec3(.5);
		if(w.x>.001)broad.x=textureGrad(finish_scans,vec3(p.zy,layer),x.zy,y.zy).z;
		if(w.y>.001)broad.y=textureGrad(finish_scans,vec3(p.xz,layer),x.xz,y.xz).z;
		if(w.z>.001)broad.z=textureGrad(finish_scans,vec3(p.xy,layer),x.xy,y.xy).z;
		float wash=dot(w,broad);
		float variance=max(.0,field.w-dot(slope,slope));
		float grain=(field.z-.5)*.54+(wash-.5)*.28;
		float r=clamp(rough+grain*(1.-.82*wet),.115,.97);
		float resolved=pow(r*r*r*r+.21*variance*relief*relief,.25);
		rough=mix(rough,min(resolved,.985),gate);
	}
}
