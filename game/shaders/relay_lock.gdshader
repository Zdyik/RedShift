// The throat of a freight lock: a lit tunnel traced behind a flat opening, with frames that run inward the
// way they do in Bay 3. The mesh is a unit box scaled to the opening.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec2 size = vec2(80.,44.);
uniform float depth = 190.;
uniform float pitch = 14.;
uniform vec3 tint : source_color = vec3(.22,.62,1.);
varying vec3 at;
varying vec3 ray;
varying float seed;
void vertex(){
	at=VERTEX*vec3(size,1.);
	vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz*vec3(size,1.);
	ray=at-eye;
	seed=fract(MODEL_MATRIX[3].x*.0137+MODEL_MATRIX[3].y*.0071);
}
void fragment(){
	vec3 d=normalize(ray);
	d.z=min(d.z,-.02);
	vec2 h=size*.5;
	vec2 tw=(sign(d.xy)*h-at.xy)/(d.xy+vec2(1e-5)*sign(d.xy+1e-6));
	float tb=depth/-d.z;
	float t=min(min(tw.x,tw.y),tb);
	vec3 q=at+d*t;
	float z=-(q.z-at.z);
	float back=step(tb,min(tw.x,tw.y));
	float w=max(fwidth(z),.02);
	float cell=abs(fract(z/pitch)-.5)*pitch;
	float frame=(1.-smoothstep(pitch*.025,pitch*.025+w,abs(cell-pitch*.47)))*min(1.,pitch*.057/w+.1);
	float wave=pow(fract(z/(pitch*5.)+TIME*.5+seed),6.);
	vec2 e=h-abs(q.xy);
	float corner=exp(-min(max(e.x,e.y),20.)*3./pitch);
	vec3 c=tint*.05*(1.+corner);
	c+=mix(tint,vec3(.8,.94,1.),.35)*frame*(.5+3.4*wave)*(1.-back);
	// The bay at the end is lit, and something stands in it.
	vec2 b=q.xy/h;
	float crate=step(abs(b.x-.35+.7*seed),.24)*step(b.y,-.15+.3*seed);
	c=mix(c,vec3(.55,.75,1.)*(.5+.35*b.y)*(1.-.8*crate),back);
	c*=exp(-z/(pitch*18.));
	c+=tint*.10*exp(-min(h.x-abs(at.x),h.y-abs(at.y))*5./pitch);
	ALBEDO=c;
}
