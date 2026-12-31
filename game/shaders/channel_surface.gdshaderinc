// Metres along the station ring, axial metres, local gravity. The analytic
// carrier, advected tracers and refracted light all use these coordinates.
#include "res://shaders/water_field.gdshaderinc"
#include "res://shaders/ripple_spectrum.gdshaderinc"
uniform sampler2D riverbed : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
const float FACET_METRES=93.46;
const float TURN=.02617993878;
const float RING=3570.;

// A high-resolution strip follows the camera on a fixed lattice. Pin distant
// columns to the station slabs, otherwise the deck would cut through the water.
float sheet_coordinate(float column,vec3 eye,float axis_height,bool brook){
	float limit=brook?715.:23.5*FACET_METRES;
	float centre=clamp(round(atan(eye.x,axis_height-eye.y)*RING*16.)*.0625,-limit,limit);
	float i=abs(column);
	float x=centre+column*.0625;
	if(i>128.){
		float k=i-128.;
		if(brook){
			x+=sign(column)*(k<128.?k*k*.014:229.376+4.64*(k-128.));
		}else if(i<=192.) x+=sign(column)*k*k*.016;
		else{
			float last=centre+sign(column)*77.536;
			float next_edge=floor(last/FACET_METRES+.5)+.5*sign(column);
			x=(next_edge+sign(column)*(i-193.))*FACET_METRES;
		}
	}
	return clamp(x,-limit,limit);
}

vec3 deck_position(float along,float z,float axis_height,float level,out vec3 up){
	float j=round(along/FACET_METRES), a=TURN*j;
	up=vec3(-sin(a),cos(a),0.);
	return vec3(0.,axis_height,z)-up*(RING-level)+vec3(up.y,-up.x,0.)*(along-j*FACET_METRES);
}

// Channel volume between two sections, divided by mean cross section.
// d(volume)/dx = half_width/2.4. A tracer crosses a narrow reach faster.
float volume_x(float x){
	return x-(.9/.017*cos(.017*x+1.)+.5/.083*cos(.083*x))/2.4;
}

// xyz = displacement in metres and the two signed spatial derivatives.
vec3 swell(vec2 q,float time){
	vec4 phase=q.x*vec4(4.34,7.53,12.43,3.6)+q.y*vec4(1.76,-5.3,4.65,-15.13)
		-time*vec4(6.17,9.42,11.16,12.2);
	vec4 mag=vec4(.0068,.0036,.0023,.00135);
	vec4 slopes=cos(phase)*mag;
	return vec3(dot(sin(phase),mag),dot(slopes,vec4(4.34,7.53,12.43,3.6)),
		dot(slopes,vec4(1.76,-5.3,4.65,-15.13)));
}
vec2 short_waves(vec2 q,float t){
	vec4 phase=q.x*vec4(25.7,19.4,-12.2,35.2)+q.y*vec4(8.1,-30.26,32.1,-7.7)
		-t*vec4(15.3,18.68,17.73,19.17);
	vec4 grad=cos(phase)*vec4(.00122,.00076,.00051,.00063);
	return vec2(dot(grad,vec4(25.7,19.4,-12.2,35.2)),dot(grad,vec4(8.1,-30.26,32.1,-7.7)));
}

// Every fleck belongs to a streamline. A fixed speed per lane prevents
// texture stretch after minutes of play. The returning canal flows the other way.
float drift_fleck(float along,float lateral,float half_width,float seconds,float pixel,float scale){
	float row=floor(lateral*scale);
	float band=(row+.5)/scale;
	float travel=seconds*(1.-.62*band*band);
	float lane=(along-travel)*1.78;
	vec2 id=vec2(floor(lane),row);
	vec2 rnd=hash22(id+13.45);
	float dx=fract(lane)-.21-.58*rnd.x;
	float dy=(fract(lateral*scale)-.5-.17*sin(5.6*along+1.7*row+seconds))*half_width/scale;
	float width=.003+.011*rnd.y;
	float dist=length(vec2(dx*(.085+.15*rnd.x),dy));
	float alpha=1.-smoothstep(width*.51,width+pixel*.72,dist);
	return alpha*width/(width+pixel*.34)*smoothstep(.45,.86,rnd.y);
}

float area2(vec2 dx,vec2 dy){return abs(dx.x*dy.y-dx.y*dy.x);}
// Bicubic B-spline reconstruction from four bilinear taps. Derivatives of
// bilinear normals alone would produce square cells on the lit riverbed.
vec3 spline_pair(float f){
	float a=(1.-f)*(1.-f)*(1.-f)/6.;
	float b=(4.-6.*f*f+3.*f*f*f)/6.;
	float d=f*f*f/6.;
	float w=a+b;
	return vec3(-a/w,1.+d/(1.-w),w);
}
vec2 smooth_slope(vec2 q){
	vec2 uv=(q-wake_domain.xy)*wake_domain.z;
	if(wake_domain.z<=0.||max(abs(uv.x),abs(uv.y))>=.5) return vec2(0.);
	vec2 size=vec2(textureSize(wake_map,0));
	vec2 xy=(uv+.5)*size-.5;
	vec3 a=spline_pair(fract(xy.x)), b=spline_pair(fract(xy.y));
	vec2 p=floor(xy)+.5;
	vec4 coords=(p.xyxy+vec4(a.x,b.x,a.y,b.y))/size.xyxy;
	vec2 top=mix(textureLod(wake_map,coords.zy,0.).yz,textureLod(wake_map,coords.xy,0.).yz,a.z);
	vec2 low=mix(textureLod(wake_map,coords.zw,0.).yz,textureLod(wake_map,coords.xw,0.).yz,a.z);
	return mix(low,top,b.z)*wake_domain.w;
}
// Ratio of areas before and after bending a narrow beam through the
// water surface (WebGL Water). Use the determinant, including shear, and
// a finite light size at a fold. Sample at the receiver, not the eye ray.
float focused_light(vec2 bed,vec2 local_hit,vec2 drift,float time,float depth,float energy,float pixel){
	vec2 uv=bed+drift;
	uv+=.14*vec2(sin(2.7*uv.y+.43*time+sin(uv.x*4.1)),cos(uv.x*2.84-.5*time+uv.y*1.8));
	vec2 incident=energy*(swell(uv,time).yz+.83*short_waves(uv,time));
	incident+=2.04*smooth_slope(local_hit);
	// Use the longer optical path of the oblique canopy light.
	vec2 footprint=bed+incident*(depth*.57);
	float a=area2(dFdx(bed),dFdy(bed));
	float b=area2(dFdx(footprint),dFdy(footprint));
	float flux=a/max(.000000001,b+.14*a);
	return mix(1.,clamp(flux*1.04,.28,4.1),1.-smoothstep(.008,.044,pixel));
}

// Compute the reflected and transmitted components from the same slope
// that displaced the mesh. The opaque path retains Godot SSR and shadows.
void channel_light(vec3 point,vec3 up,vec2 section,vec2 current,float depth,
		float shore,float froth,float energy,float time,vec3 view,mat4 mv,bool brook,
		out vec3 normal,out vec3 base,out vec3 glow,out float rough){
	vec3 tangent=vec3(up.y,-up.x,0.);
	vec3 front=vec3(0.,0.,1.);
	vec3 eye=arch_ray(mv,view);
	vec3 eye_local=vec3(dot(eye,tangent),dot(eye,up),eye.z);
	float pixel=length(fwidth(section));
	float near_weight=1.-smoothstep(.016,.11,pixel);
	vec2 offset=-current*time;
	vec2 q=section+offset;
	float patches=vnoise2(q*vec2(.91,2.3)+.42*vnoise2(q*1.3));
	vec4 waves=wake_sample(point.xz);
	vec3 carrier=swell(q,time);
	vec2 slope=energy*(carrier.yz+near_weight*(.42+patches*.74)*short_waves(q,time));
	// The compressed side of a wake carries the most short waves. Retain
	// their variance at distance, instead of adding unresolved sparkle.
	float wake=near_weight*smoothstep(.003,.083,length(waves.yz)+abs(waves.w)*.32);
	vec4 cap=ripple_band(q*.83,pixel*.53,time*.86);
	float energy_band=(.12+.22*patches+.37*wake)*smoothstep(.0,.18,shore);
	slope+=energy_band*cap.xy;
	vec2 swell_slope=waves.yz;
	if(wake>.001) swell_slope=mix(waves.yz,smooth_slope(point.xz),wake*.66);
	slope+=(1.32+.47*wake)*swell_slope;
	vec3 local_n=normalize(vec3(-slope.x,1.,-slope.y));
	vec3 gravity_n=local_n.x*tangent+local_n.y*up+local_n.z*front;
	normal=normalize(mat3(mv)*gravity_n);
	vec3 r=reflect(-eye,gravity_n);
	float nv=clamp(dot(view,normal),0.,1.);
	float fresnel=.02037+.97963*pow(1.-nv,5.);
	vec3 sky=precinct(r,.55+2.1*(1.-near_weight)+.76*patches);
	// Match the canopy's linear luminance range and keep the dark
	// underside of bridges visible across bright sky reflections.
	sky*=1.44+sky*1.26;
	// Broad skylight strips have real angular width. The highlights
	// turn with the camera and a pair of opposing slopes cancels here.
	vec3 reflected=vec3(dot(r,tangent),dot(r,up),r.z);
	float arch=reflected.x+.24*reflected.z;
	float beam=exp(-95.*pow(abs(arch+.23),2.))+.6*exp(-190.*pow(abs(arch-.28),2.));
	sky+=vec3(.88,.99,1.)*beam*smoothstep(.16,.8,reflected.y)*(brook?.49:1.06);
	vec3 under=refract(-eye_local,local_n,.75019);
	depth=max(.035,depth+(energy*carrier.x+waves.x*1.32)*smoothstep(.0,.25,shore));
	float path=depth/max(.42,-under.y);
	vec2 through=under.xz*path;
	vec2 bed=section+through;
	vec2 sun_shift=vec2(.19,-.09)*depth;
	float convergence=focused_light(bed+sun_shift,point.xz+through+sun_shift,offset,time,
			brook?depth:depth*2.08,energy,pixel);
	vec3 rock=texture(riverbed,bed*.49).rgb;
	float grade=vnoise2(bed*1.75);
	rock=mix(rock,vec3(dot(rock,vec3(.24,.66,.1))),.4);
	rock=mix(rock,vec3(.25,.225,.18),brook?.15:.39);
	rock*=mix(.74,1.16,grade)*(brook?.91:.76);
	vec3 loss=brook?vec3(4.25,1.96,2.02):vec3(12.1,4.5,4.23);
	vec3 fog=brook?vec3(.012,.047,.035):vec3(.006,.052,.076);
	vec3 transmission=exp(-loss*(path+.37*depth));
	vec3 body=rock*transmission*convergence+fog*(1.-transmission);
	float contact=.62+.38*smoothstep(.0,.26,shore);
	float breaking=smoothstep(.019,.107,abs(waves.w)+length(waves.yz)*.48);
	float flecks=smoothstep(.25,.62,cap.w+.38*patches);
	float air=clamp(froth+breaking*(.033+.41*flecks),0.,1.);
	base=mix(body*(1.-fresnel)*contact,vec3(.48,.59,.56),air);
	rough=mix(.062+.044*patches+.13*(1.-near_weight)+cap.z*energy_band,.42,air);
	glow=sky*(fresnel+.029)*(1.-air)*contact;
	// Concentrated light scatters into the medium over the brighter folds.
	glow+=vec3(.042,.085,.076)*max(convergence-1.,0.)*contact*(1.-fresnel);
	// Bright and dark flanks move together on a travelling wave front.
	float crest=smoothstep(.0001,.007,waves.x)*wake;
	glow+=vec3(.157,.317,.32)*crest*(.41+.7*flecks)*contact;
	base*=1.-.19*clamp(-waves.x*88.,0.,1.)*wake;
	// The small positive bias models skylight transmitted through shallows.
	glow+=fog*(.12+.08*patches)*(1.-air);
}
