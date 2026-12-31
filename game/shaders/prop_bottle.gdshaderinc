// The display batch and the held object use the same mould. In both
// cases UV.x is angle * 0.2. Opposing parting lines sit under the label.
void pressed_glass(vec2 uv,vec2 tag,vec2 tilt,float ndv,float pixel,
		inout vec3 dye,inout float rough,inout float height){
	if(tag.x<982. || tag.x>=984. || pixel>.01)return;
	float r=tag.y*.001;
	float a=uv.x*5.;
	float fine=1.-smoothstep(.0012,.009,pixel);
	float seam=abs(r*sin(a+.297+.008*sin(uv.y*51.)));
	float lip=(1.-smoothstep(.00022,.00072+.55*pixel,seam))*fine;
	float rub=1.-smoothstep(.001,.004+pixel,abs(uv.y-r*.147));
	float score=vnoise2(vec2(a*26.,uv.y*641.));
	float haze=smoothstep(.27,.78,score)*rub*fine;
	rough+=.061*lip+.32*haze;
	height+=.00031*lip-.000083*haze;
	dye=mix(dye,vec3(.41,.46,.42),.039*lip+.16*haze);

	// Look through the coloured shoulder. The liquid/air boundary moves
	// independently of the permanent raised moulding on the glass neck.
	float level=fract(tag.x);
	if(level>.01){
		vec2 radial=vec2(cos(a),sin(a));
		float fill=level+r*.51*dot(tilt,radial)+.00024*sin(a*3.+TIME*7.+r*57.);
		float d=uv.y-fill;
		float liquid=1.-smoothstep(-.00054-pixel,.00054+pixel,d);
		float wet=(1.-smoothstep(.00029,.00136+pixel,abs(d)))*fine;
		float chord=clamp(ndv,0.,1.);
		dye*=mix(vec3(1.44),exp(-vec3(.25,.37,.44)*chord),liquid);
		dye+=vec3(.048,.045,.037)*wet;
		rough-=wet*.029;
		if(tag.x>=983. && d<.001 && d>-.13 && fine>0.){
			// Wrap an integer number of streams around the neck seam.
			float u=a*(18./6.283185);
			float rate=.67+hash11(floor(u))*1.34;
			vec2 p=vec2(u,uv.y*91.-TIME*rate*3.);
			float id=hash12(floor(p));
			vec2 at_=fract(p)-.5+(hash22(floor(p))-.5)*.48;
			float bubble=length(at_)-.056-.123*id;
			float aa=.01+69.*pixel;
			float shell=1.-smoothstep(.023,.048+aa,abs(bubble));
			float glint=1.-smoothstep(.01,.058+aa,length(at_+vec2(.086,-.068)));
			dye+=(.065*shell+.121*glint)*smoothstep(.42,.59,id)*liquid*fine;
		}
	}
}
