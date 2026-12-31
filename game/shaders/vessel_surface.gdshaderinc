// See RelayForge.drink. Keep liquid inside the opaque prop batch, with the
// same shadowing, light probes and local lamps as the surrounding porcelain.
bool is_drink(vec2 tag) {
	return tag.x>=970. && tag.x<974. && tag.y>.01 && tag.y<.5;
}

float vessel_hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1571,.1037,.1131));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}

// Distance from a bubble and a stable life/size variation. Keep the entire
// bubble inside its own cell to avoid cuts across the rim of a neighbour.
vec2 vessel_cell(vec2 p) {
	vec2 k=floor(p);
	vec2 offset=vec2(vessel_hash(k),vessel_hash(k+13.))-.5;
	return vec2(length(fract(p)-.5-.46*offset),vessel_hash(k-8.));
}

void vessel_surface(vec2 st, vec2 tag, float phase, vec3 vpos, vec3 eye,
		inout vec3 n, inout vec3 pigment, inout float rough) {
	int brew_kind=int(tag.x)-970;
	bool tea=brew_kind==0;
	bool broth=brew_kind==3;
	float radius=tag.y;
	vec2 q=st/radius;
	float r2=dot(q,q);
	float r=sqrt(r2);
	float wall=max(0.,radius-length(st));
	float px=length(fwidth(st));
	float fine=1.-smoothstep(.00036,.0024,px);
	float near=1.-smoothstep(.0018,.007,px);
	float seed_=6.283185*(phase+fract(tag.x));
	float t=TIME;
	float cosine=clamp(dot(eye,n),0.,1.);

	// Light returning through amber liquor travels furthest at the centre.
	// A short, warm path through the shallows is cut off by the lip shadow.
	float rim=1.-smoothstep(.0007,.0056+px,wall);
	float depth=(1.-.72*r2*r2)/sqrt(.44+.56*cosine*cosine);
	vec3 absorption=tea ? vec3(.78,1.19,2.04) : vec3(.37,.57,.86);
	if(brew_kind!=2) pigment*=exp(-absorption*depth);
	pigment*=1.-.38*rim;
	rough=tea ? .081 : (broth ? .122 : .103);
	if(near>0.) {
		// Lowest cylindrical mode has no radial slope at the wall. A weak
		// intermittent vibration excites it, with short returning wavelets.
		float omega=sqrt(18.06/radius);
		float beat=.21+.79*pow(.5+.5*sin(t*1.39+seed_),5.);
		vec2 rock=vec2(sin(omega*t+seed_),.68*cos(omega*.83*t-seed_));
		float h=.00027*beat*dot(rock,q)*(1.5-.5*r2);
		float crest=length(st-vec2(.36,-.21)*radius);
		h+=.000061*sin(411.*crest-t*22.+seed_)*beat*(1.-.7*r2);
		float curl=sin(q.x*8.+.43*t+seed_)+sin(q.y*12.-.34*t);
		vec2 stir=vec2(-st.y,st.x)*(.068+.022*curl)*sin(.51*t+seed_+r*1.3);

		if(broth) {
			// A bubble breaks, then a small ring spreads into the oil film.
			// Pots over a burner boil faster than bowls at the table.
			vec2 bubble=vessel_cell((st+stir)*18.+seed_);
			float age=fract(t*(radius>.17 ? 1.36 : .42)+bubble.y);
			float pulse=smoothstep(.0,.09,age)*(1.-smoothstep(.18,.64,age));
			float d=bubble.x;
			float dome=(1.-smoothstep(.015,.073,d))*pulse;
			float wave=d-.32*age;
			h+=.00087*dome+.00028*pulse*exp(-420.*wave*wave);
			float oil=.5+.5*sin(152.*(st.x+stir.x)+cos(st.y*117.+.54*t)+curl);
			pigment*=1.+near*(.31*oil+.61*dome);
			rough-=.046*oil;
		}
		if(fine>0.) {
			vec2 cell=vessel_cell((st+stir)*219.+seed_);
			float d=cell.x-(.056+.157*cell.y);
			float aa=.014+155.*px;
			float boundary=1.-smoothstep(.018,.054+aa,abs(d));
			float pocket=1.-smoothstep(-aa,aa,d);
			float band=1.-smoothstep(.0012,.008+curl*.002,wall);
			float density=tea ? .29*band : .14+.73*band;
			if(broth) density=.28;
			float foam=smoothstep(1.-density,1.04-density,cell.y)*fine;
			h+=foam*(.000089*pocket-.000029*boundary);
			pigment=mix(pigment,vec3(.51,.263,.093),foam*(.35*boundary+.16*pocket));
			rough+=foam*.125;
		}
		// Differentiate in view space. Cup axes can point anywhere on
		// the ring station, and several cups can share one transformed mesh.
		vec3 dx=dFdx(vpos), dy=dFdy(vpos);
		vec3 x=cross(dy,n), y=cross(n,dx);
		float det=dot(dx,x);
		float inv_det=sign(det)/max(abs(det),1.e-11);
		vec3 slope=(dFdx(h)*x+dFdy(h)*y)*inv_det;
		n=normalize(n-near*slope);

		// A probe can't resolve the inside of a 12 cm cup. Intersect the
		// reflected ray with the aperture. Beyond the opening the reflected
		// image is the inner glaze, with a narrow highlight on the rolled lip.
		// Project into the actual UV basis so a tilted cup keeps its reflection.
		vec3 ray=reflect(-eye,n);
		vec2 along=(dFdx(st)*dot(ray,x)+dFdy(st)*dot(ray,y))*inv_det;
		float headroom=broth ? .025 : (tea ? .013 : .016);
		float up=max(.12,dot(ray,n));
		float opening=length(st+along*(headroom/up))-radius;
		float width=.0014+px;
		float ceramic=smoothstep(-width,width,opening);
		float glint=1.-smoothstep(.00045,.0017+px,abs(opening-.0009));
		float fresnel=.021+.35*pow(1.-clamp(dot(eye,n),0.,1.),5.);
		float facing=1.-smoothstep(.0,.61,rim);
		vec3 glaze=tea ? vec3(.96,.83,.67) : vec3(.62,.46,.32);
		pigment+=glaze*near*facing*fresnel*(ceramic*.71+glint*1.85);
	}
	rough+=.12*(1.-near)+.045*rim;
}
