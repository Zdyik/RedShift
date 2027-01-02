shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
#include "res://shaders/hearth_ray.gdshaderinc"
uniform sampler3D fuel : filter_linear, repeat_disable;
vec3 tile(float frame){
	return .25*vec3(mod(frame,4.),mod(floor(frame*.25),4.),floor(frame/16.));
}
float field(vec3 p,vec3 base){
	// Restrict trilinear taps to the centres of boundary cells in this time slice.
	vec3 cell=(.5+clamp(p,vec3(0.),vec3(1.))*vec3(63.,79.,63.))/vec3(64.,80.,64.);
	return textureLod(fuel,base+.25*cell,0.).r;
}
// Average a triangular reaction profile along a ray segment instead of
// hitting or missing its thin peak as the camera and flame move.
float sheet_integral(float x){
	float a=clamp(1.-abs(x),0.,1.);
	return x<0.?.5*a*a:1.-.5*a*a;
}
float reaction(float a,float b,float width){
	float x=(a-.46)/width, y=(b-.46)/width;
	if(abs(x-y)<.002)return max(0.,1.-abs(.5*(x+y)));
	return (sheet_integral(y)-sheet_integral(x))/(y-x);
}
void fragment(){
	vec3 ray=normalize(local-viewer);
	float scale=length(mat3(MODEL_MATRIX)*ray);
	vec2 cut=limits(ray,opaque_distance(SCREEN_UV,INV_PROJECTION_MATRIX)/scale);
	if(cut.y<=cut.x)discard;
	float ratio=cut.x/max(span.x,span.z);
	float quality=1.-smoothstep(2.,21.,ratio);
	vec3 d=ray/span;
	float thickness=length(d)*(cut.y-cut.x);
	int steps=int(clamp(thickness*(14.+42.*quality),6.,70.));
	vec3 p=(viewer+ray*cut.x+vec3(0.,bounds.y*.5,0.))/span;
	vec3 dp=d*(cut.y-cut.x)/float(steps);
	float ds=length(dp);
	p+=dp*.5;
	float s=fract(burn.y);
	vec3 a=tile(floor(burn.y)),b=tile(mod(floor(burn.y)+1.,64.));
	float t=burn.x+phase;
	float c=cos(phase),sn=sin(phase);
	mat2 turn=mat2(vec2(c,sn),vec2(-sn,c));
	float flare=grill?smoothstep(.23,.93,sin(burn.x*3.6+phase)*.63+sin(burn.x*5.9)*.37):1.;
	float tall=(grill?.81+flare*1.45:1.64)*(.91+.09*burn.z+.055*sin(7.3*t));
	vec3 total=vec3(0.);
	float tr=1.;
	float previous=0.;
	for(int i=0;i<steps;i++){
		vec3 q=p;
		p+=dp;
		float h=q.y;
		q.xz=turn*(q.xz-bend(h,t));
		float r2=dot(q.xz,q.xz);
		if(r2>.236){previous=0.;continue;}
		q.y=h/tall;
		vec3 uv=q*vec3(1.15,.84,1.15)-vec3(.03,.91,.02)*t;
		float curl=eddy(uv), gust=eddy(uv.zxy+vec3(.37,.2,.5));
		float shred=eddy(uv*2.73+vec3(.07*t,.52*t,0.));
		float turbulence=.55+smoothstep(.03,.53,h);
		q.xz+=turbulence*(vec2(curl,gust)*.128+shred*vec2(.034,-.032));
		q.y+=turbulence*(gust*.065+shred*.038)*smoothstep(.0,.15,h);
		q.xz+=.5;
		// Backtrack the upward flow separately for the two time samples.
		float advect=.021*smoothstep(.0,.13,h);
		float f=mix(field(q-vec3(0.,advect*s,0.),a),field(q+vec3(0.,advect*(1.-s),0.),b),s);
		float value=f*(1.+1.42*curl+.78*shred+.52*gust);
		float edge=(1.-smoothstep(.163,.236,r2))*(1.-smoothstep(.79,.99,h));
		float hot=smoothstep(.228,.635,value);
		// Rich centre passes light through. Bright sheets form where the hot
		// gas meets air. Depleted fuel cools to a translucent orange-red.
		float rim=smoothstep(.186,.328,value)*(1.-smoothstep(.36,.57,value));
		float root=smoothstep(.018,.13,h);
		float density=(.69*hot+2.12*rim)*(.18+.82*root);
		// Narrow reaction front, including the folds inside a flame.
		float sheet=reaction(previous,value,.17+.22*ds);
		previous=value;
		density+=sheet*(1.73+1.09*gust)*root;
		float temp=clamp(.88*hot+.22*rim+.47*sheet+.43*shred-.13*h,0.,1.);
		vec3 rgb=mix(vec3(1.46,.036,.001),vec3(3.16,.59,.018),smoothstep(0.,.54,temp));
		rgb=mix(rgb,vec3(5.32,2.48,.32),smoothstep(.52,.86,temp));
		float flame=density*edge*(.12+.88*flare);
		// Small gas-rich seams close to the wood, kept out of the luminous tips.
		float seam=smoothstep(.46,.74,value)*(1.-smoothstep(.068,.17,h))*(1.-root*.38);
		total+=tr*seam*edge*ds*vec3(.17,.46,.98)*flare;
		float opacity=1.-exp(-ds*flame*(grill?2.41:3.37));
		total+=tr*opacity*rgb*(.81+.19*burn.z);
		tr*=1.-opacity;
		if(tr<.014)break;
	}
	float alpha=1.-tr;
	if(alpha<.001)discard;
	// A short grazing path through a thin sheet should stay red even
	// when a densely folded sheet reaches a white-yellow core.
	float radiance=total.r;
	float yellow=smoothstep(.38,2.54,radiance);
	float white=smoothstep(1.96,3.86,radiance);
	total.r*=1.09+.13*yellow;
	total.g*=.295+.615*yellow+.31*white;
	total.b*=.014+.32*white;
	ALBEDO=total/alpha;
	ALPHA=alpha;
}
