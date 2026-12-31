// Fixed luminaires and bonded displays. Light on the surrounding structure
// comes from the station fixtures, independently of the lens response.
shader_type spatial;
#include "res://shaders/relay_diode.gdshaderinc"
#include "res://shaders/relay_readout.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.);
uniform float power = 1.;
uniform vec3 extent = vec3(1.);
uniform int optic = 0; // 0 channel, 1 ceiling bank, 2 monitor, 3 sign backing, 4 pendant
uniform int page = 0;
uniform sampler2D film : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D abrasion : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local;
varying vec3 axis;
varying vec3 line_of_sight;
varying flat float batch;

void vertex(){
	// Only the overhead array uses a scaled unit box.
	local=optic==1?VERTEX*extent:VERTEX;
	axis=NORMAL;
	mat3 basis=mat3(MODELVIEW_MATRIX);
	vec3 direction=-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	line_of_sight=direction*mat3(normalize(basis[0]),normalize(basis[1]),normalize(basis[2]));
	batch=float(INSTANCE_ID);
}

void fragment(){
	vec3 a=abs(axis);
	vec2 p=vec2(local.x*sign(axis.z),-local.y);
	vec3 eye=normalize(line_of_sight);
	vec2 ray=vec2(eye.x*sign(axis.z),-eye.y);
	vec2 span=extent.xy;
	float depth=extent.z;
	if(a.y>max(a.x,a.z)){
		p=local.xz;
		ray=eye.xz;
		span=extent.xz;
		depth=extent.y;
	}else if(a.x>a.z){
		p=local.zy;
		ray=eye.zy;
		span=extent.zy;
		depth=extent.x;
	}
	vec2 width=max(fwidth(p),vec2(.000001));
	float ndv=clamp(dot(NORMAL,VIEW),0.,1.);
	vec2 chart=p+vec2(batch*.376,extent.x*.418);
	float soil=texture(film,chart*1.43).r;
	float hairs=texture(abrasion,chart*2.34).r;
	float detail=1.-smoothstep(.007,.092,max(width.x,width.y));
	float scuff=clamp(.53*soil+.96*hairs,0.,1.)*detail;
	float mask=0.;
	ALBEDO=tint*.046;
	ROUGHNESS=.327;
	SPECULAR=.37;
	EMISSION=tint*power;
	if(optic==1){
		// Four suspended opal strips per bay; the steel ribs between
		// strips are built by the existing structural mesh.
		vec2 pitch=vec2(3.5,2.);
		vec2 cell=(local.xz+.5*extent.xz)/pitch;
		vec2 uv=fract(cell)-.5;
		vec2 gap=(.5-abs(uv))*pitch;
		float px=max(width.x,width.y);
		float seam=(1.-smoothstep(.012,.038+.44*width.y,gap.y))*min(1.,.055/width.y);
		float gasket=1.-smoothstep(.035,.22,gap.x);
		float stock=fract(dot(floor(cell),vec2(.628,.359))+batch*.384);
		// Three louvers on an edge-lit cassette. The front rails and the
		// inner opal wings are 11 cm apart, clearly visible off axis.
		float inner=uv.x*3.5-.11*ray.x;
		float slat=abs(fract(inner/.535+.5)-.5)*.535;
		float stripe=abs(fract((uv.x*3.5)/.535)-.5)*.535;
		float fin=(1.-smoothstep(.016,.036+width.x*.6,stripe))*min(1.,.061/width.x);
		float channels=exp2(-slat*slat*46.)-.48;
		float rows=cos((uv.y*2.-ray.y*.107)*43.982)*(1.-smoothstep(.027,.067,width.y));
		float scatter=(1.11+.58*channels*(1.-smoothstep(.08,.24,width.x))+.086*rows+.22*(stock-.5));
		scatter*=.57+.43*smoothstep(.017,.55,gap.y);
		scatter*=.41+.59*smoothstep(.02,.93,gap.x);
		mask=max(max(max(seam,gasket),fin),1.-smoothstep(.76,.997,a.y));
		float near=1.-smoothstep(.25,1.1,px);
		mask*=near;
		EMISSION*=mix(vec3(.94),vec3(scatter)+vec3(.067,.017,-.051)*(stock-.5),near);
		EMISSION*=1.-.977*mask;
	}else if(optic==2 || optic==3){
		vec2 uv=p/span+.5;
		vec2 edge=min(uv,1.-uv)*span;
		float rim=min(edge.x,edge.y);
		mask=max(step(min(span.x,span.y),depth),1.-smoothstep(.003,.012,rim));
		if(optic==2){
			// The long bridge consoles house five independent instruments.
			vec2 q=uv*vec2(max(1.,round(span.x/(span.y*1.66))),1.);
			float id=mod(float(page)+floor(q.x)*3.,16.);
			vec2 cell=vec2(mod(id,4.),floor(id*.25));
			vec3 image=relay_readout(cell,fract(q),dFdx(q),dFdy(q),ndv,id*.37);
			scuff*=.44+.72*(1.-smoothstep(.0,.115,rim));
			float bezel=smoothstep(.0,.024,rim);
			float glare=pow(1.-ndv,3.);
			EMISSION=power*(tint*.006+image*mix(vec3(1.),tint,.24)*1.36)*bezel;
			ALBEDO=vec3(.003,.006,.009)+image*.021+vec3(.043,.067,.086)*glare;
			ROUGHNESS=.273;
			SPECULAR=.23;
		}else{
			// Low-contrast edge light behind the separate jobs board text.
			float bleed=exp2(-max(0.,rim)*6.);
			float grain=cos(p.y*156.)*(1.-smoothstep(.005,.019,width.y));
			EMISSION*=.88+.39*bleed+.19*uv.y+.071*grain;
		}
		EMISSION*=1.-mask;
	}else if(optic==4){
		float lip=max(abs(local.y)/(.5*extent.y),a.y);
		mask=smoothstep(.8,.96,lip);
		EMISSION*=1.42-.57*lip-.77*mask;
	}else{
		vec2 glass=relay_lens_plane(p,span*.5,width,ndv,ray);
		float cap=step(max(span.x,span.y)+.0001,depth);
		mask=max(cap,glass.y);
		// The folded return hides part of the channel at a shallow angle.
		// Tie the loss to the extrusion, without dimming circular key caps.
		float channel=smoothstep(2.1,5.,max(span.x,span.y)/max(.001,min(span.x,span.y)));
		float lip=smoothstep(.83,2.45,depth/max(.001,min(span.x,span.y)));
		float front=.48+.52*ndv;
		float grain=cos(dot(p,vec2(76.36,83.24))+batch)*.068*(1.-smoothstep(.006,.028,length(width)));
		float trans=mix(.966,front*(1.-.7*lip)+grain,channel);
		float spread=power*glass.x*trans;
		EMISSION*=glass.x*trans*(1.-.994*cap)/(1.+.32*max(.0,spread-1.73));
		ALBEDO*=1.-.73*channel;
		SPECULAR*=1.-.64*channel;
	}
	float grazing=pow(1.-ndv,3.);
	EMISSION*=1.-(.58+.29*grazing)*scuff;
	ALBEDO=mix(ALBEDO,vec3(.043,.052,.064),mask)+vec3(.125,.121,.112)*scuff;
	METALLIC=mask*.61;
	ROUGHNESS=clamp(ROUGHNESS+mask*.141+.38*scuff,.11,.89);
}
