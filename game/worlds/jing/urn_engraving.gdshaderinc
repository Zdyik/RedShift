// One square spiral in the recessed ground between the mask reliefs.
// Work in a periodic chart. No normal discontinuity at the split mould.
float urn_key(vec2 p){
	vec2 q=fract(p)-.5;
	float outer=abs(max(abs(q.x),abs(q.y))-.405);
	if(q.x>.17 && q.y<-.31)outer=abs(q.x-.405);
	float inner=abs(max(abs(q.x),abs(q.y))-.173);
	if(q.x<.0 && q.y<-.09)inner=abs(q.x+.173);
	float hook=length(vec2(q.x-clamp(q.x,-.173,.173),q.y+.405));
	float foot=length(vec2(q.x-.173,q.y-clamp(q.y,-.405,-.168)));
	return min(min(inner,outer),min(hook,foot));
}

// Shared countercuts and ground pattern for both rendering paths.
vec2 urn_engraving(vec3 p,float zone,vec2 uv,float a,float pixel,float fleck,float pock){
	float fine=1.-smoothstep(.002,.012,pixel);
	float incision=0.;
	float shine=0.;
	if(zone==0. && p.y>.887 && p.y<1.41){
		// A deep key fret at the neck, finer low relief behind the masks.
		bool neck=p.y>1.305;
		vec2 chart=neck ? vec2(a*42.,(p.y-1.322)/.079) : vec2(a*54.,(p.y-.901)/.093);
		float band=neck ? abs(p.y-1.361)-.039 : abs(p.y-1.087)-.186;
		float fillet=abs(band);
		float pattern=urn_key(chart+vec2(.029*fleck,.025*pock));
		float line=1.-smoothstep(.009,.052+pixel*5.,pattern);
		float ground=1.-smoothstep(-.003,.002,band);
		incision=line*ground*(neck ? .89 : .56);
		incision=max(incision,1.-smoothstep(.0008,.0037,fillet));
		shine=(1.-smoothstep(.008,.063,abs(pattern-.082)))*ground*(neck ? .41 : .16);
	}else if(zone==1.){
		// A single fine countercut inside the raised ridges.
		incision=.78*smoothstep(.008,.029,abs(uv.x))*(1.-smoothstep(.11,.22,abs(uv.x)));
		shine=.47*smoothstep(.41,.74,abs(uv.x));
	}else if(zone==2.){
		incision=1.-smoothstep(.002,.007,abs(p.y-1.486));
		shine=.52*smoothstep(1.523,1.54,p.y);
	}else if(zone==4.){
		incision=1.-smoothstep(.029,.108,abs(abs(uv.x)-.37));
		shine=.47*smoothstep(.52,.7,abs(uv.x));
	}
	incision*=fine;
	return vec2(incision,shine);
}
