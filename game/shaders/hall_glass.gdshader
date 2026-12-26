// Window glass in Hangar Bay 3: dark, clean, and it shows the hall. The hall is a box with rows of battens in the
// roof, so what a pane reflects is worked out from that box instead of from a picture; every pane is set a
// fraction of a degree out of true, which is what breaks the lines up on a real facade.
shader_type spatial;
render_mode blend_premul_alpha, unshaded, shadows_disabled, depth_draw_never, cull_back;
uniform vec3 lo = vec3(-150.,-205.,215.);        // the hall, in the station's frame
uniform vec3 hi = vec3(150.,-75.,655.);
uniform mat4 to_hall = mat4(1.);
uniform vec3 smoke : source_color = vec3(.10,.125,.13);
uniform float dark = .42;                        // share of the room the glass swallows
uniform vec3 battens = vec3(.86,.93,1.);
varying vec3 at;
varying vec3 out_;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	at=(to_hall*vec4(w,1.)).xyz;
	out_=normalize(mat3(to_hall)*(MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}
vec3 hall(vec3 p,vec3 d,float blur){
	vec3 inv=1./(abs(d)+1e-4)*sign(d+1e-5);
	vec3 far=max((lo-p)*inv,(hi-p)*inv);
	float t=min(far.x,min(far.y,far.z));
	vec3 q=p+d*t;
	float high=(q.y-lo.y)/(hi.y-lo.y);
	vec3 c=mix(vec3(.060,.062,.066),vec3(.030,.036,.045),high);
	if(t==far.y && d.y>0.){
		// Three battens a bay, 46 m long, four across.
		float z=mod(q.z-lo.z,40.)-20.;
		float line=0.;
		for(int k=-1;k<2;k++) line+=smoothstep(.8+blur*t,.6,abs(z-float(k)*7.));
		float x=abs(mod(q.x-lo.x-45.+35.,70.)-35.);
		line*=smoothstep(23.6+blur*t,22.6,x);
		c=vec3(.014,.017,.022)+battens*2.6*line/(1.+blur*t*1.2);
	} else if(t==far.y) c=vec3(.085,.082,.078);
	else {
		float lamp=smoothstep(.55+blur*t,.15,abs(q.y-(lo.y+10.)))+smoothstep(.55+blur*t,.15,abs(q.y-(lo.y+46.)));
		c+=vec3(.55,.50,.42)*lamp/(1.+blur*t);
	}
	return c;
}
void fragment(){
	vec3 eye=(to_hall*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	vec3 v=normalize(at-eye);
	vec3 n=normalize(out_);
	float c=clamp(-dot(v,n),0.,1.);
	float f=.045+.955*pow(1.-c,5.);
	f=min(f*1.9,1.);                             // two faces of a double pane
	vec3 r=reflect(v,n);
	r.xz+=.0016*vec2(sin(at.y*2.1+at.x),sin(at.x*1.7+at.z*1.9));
	vec3 seen=hall(at,normalize(r),.004);
	ALBEDO=smoke*.055+seen*f;                      // premultiplied: this much is added
	ALPHA=clamp(dark+f*(1.-dark),0.,1.);           // and this much of the room is taken away
}
