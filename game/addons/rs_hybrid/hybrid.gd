@tool
extends "res://addons/rs_core/screen.gd"
## Chapter 1 variant. Trace in view space, shade misses in station space.
## The fourth sampler pair carries the isolated deck reflection instead of a sky.
@export_range(0.0, 1.0) var strength := 0.32
@export_range(4, 96) var steps := 36
@export_range(1.0, 150.0) var distance_m := 26.0
@export_range(0.0, 0.98) var history_weight := 0.84
var planar: Texture2D


func _init() -> void:
	super()
	_is_reflection = true
	_kernel = TRACE
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_SKY


func _parameters() -> Vector4:
	return Vector4(strength, steps, distance_m, history_weight)


func _extra() -> RID:
	if planar:
		return RenderingServer.texture_get_rd_texture(planar.get_rid())
	return RID()


const TRACE = """
// For misses the bay has dark walls with long rails, not an open sky.
vec3 fallback(vec3 p,vec3 ray,float rough){
	vec3 r=mat3(world)*ray;
	float dist=(148.-sign(r.x)*p.x)/max(abs(r.x),.01);
	vec3 wall=p+dist*r;
	float y=wall.y;
	float band=1.2+rough*4.;
	float mask=smoothstep(210.,245.,wall.z)*(1.-smoothstep(630.,675.,wall.z));
	vec3 warm=vec3(1.,.46,.15)*exp(-abs(y+195.)/band);
	vec3 cool=vec3(.29,.72,1.)*(exp(-abs(y+159.)/band)+exp(-abs(y+113.)/band));
	return vec3(.012,.016,.024)+(.5-.35*rough)*mask*(warm+cool);
}
// Painted plate, not a pond: every tilt of the surface moves the picture and its roughness draws it out downwards.
vec4 mirrorAt(vec2 uv,vec2 tilt,float rough,float distanceToEye,float jitter){
	vec2 p=vec2(uv.x,1.-uv.y)+tilt;
	vec2 radius=vec2(.42,1.)*(1.4+rough*rough*min(105.,distanceToEye*7.5))/vec2(textureSize(environmentMap,0));
	vec4 sum=textureLod(environmentMap,p,0.)*2.;
	for(int i=0;i<10;i++){
		float a=float(i)*2.39996+jitter;
		sum+=textureLod(environmentMap,p+radius*sqrt((float(i)+.5)*.1)*vec2(cos(a),sin(a)),0.);
	}
	return sum/12.;
}
void main(){
	ivec2 id=ivec2(gl_GlobalInvocationID.xy), sz=imageSize(result);
	if(any(greaterThanEqual(id,sz))) return;
	vec2 uv=(vec2(id)+.5)/vec2(sz);
	float z=texelFetch(depthTex,id,0).r;
	vec4 ar=texelFetch(nr,id,0);
	float rough=clamp(min(ar.w,1.-ar.w)*(255./127.),0.,1.);
	if(z<=0.||rough>=.94){savePixel(id,vec3(0.),0.,vec2(0),vec2(0));return;}
	vec3 v=positionAt(uv,z), n=unitNormal(ar);
	vec2 on=oct(mat3(world)*n), mv=texelFetch(velocity,id,0).xy;
	vec3 viewDir=normalize(v), ray=reflect(viewDir,n);
	vec3 base=v+n*max(.025,-v.z*.0015);
	vec3 local=(world*vec4(v,1.)).xyz;
	// A street has its own tangent plane on every 1.5 degree facet.
	// The camera only mirrors its current facet. Beyond the joint the
	// screen trace and the district's material capture remain continuous.
	bool street=flags.w>1.5;
	bool rain=street && flags.w<2.5;
	vec3 up=vec3(0.,1.,0.);
	float above=local.y+204.9;
	float facet=1.;
	if(street){
		vec2 axis=vec2(0.,3760.+max(0.,flags.w-3.)*230.);
		vec2 eye=world[3].xy-axis;
		float pitch=radians(1.5);
		float a=round(atan(eye.x,-eye.y)/pitch)*pitch;
		up.xy=vec2(-sin(a),cos(a));
		vec2 radial=local.xy-axis;
		float radius=rain?3809.8:(flags.w>3.5?3569.96:3570.);
		above=dot(radial,up.xy)+radius;
		float limit=radius*tan(pitch*.5);
		float along=abs(dot(radial,vec2(up.y,-up.x)));
		facet=1.-smoothstep(limit-5.,limit,along);
		float observer=abs(dot(eye,up.xy)+radius);
		facet*=1.-smoothstep(7.,14.,observer);
	}
	bool deck=abs(above)<(street?.112:.155) && dot(mat3(world)*n,up)>.88;
	vec3 radiance=street?vec3(0.):fallback(local,ray,rough);
	if(rough>.7 || (!deck && rough>.53)){
		savePixel(id,vec3(0.),0.,vec2(0),vec2(0));return;
	}
	float jitter=fract(52.982*fract(dot(vec2(id),vec2(.06711,.00584))+flags.z*.071));
	float last=0.;
	for(int i=1;i<=int(cfg.y);i++){
		float f=(float(i)-.45*jitter)/cfg.y;
		float t=.035+cfg.z*f*f;
		vec3 p=base+ray*t;
		vec4 q=P*vec4(p,1.);
		if(q.w<.001)break;
		vec2 st=q.xy/q.w*.5+.5;
		if(!inside(st))break;
		float d=textureLod(depthTex,st,0.).x;
		float delta=positionAt(st,d).z-p.z;
		if(d>0.&&delta>0.){
			float lo=last,hi=t;
			for(int j=0;j<5;j++){
				float mid=.5*(lo+hi);
				vec3 m=base+ray*mid;
				vec4 clip=P*vec4(m,1.);
				vec2 test=clip.xy/clip.w*.5+.5;
				if(positionAt(test,textureLod(depthTex,test,0.).x).z>m.z) hi=mid; else lo=mid;
			}
			p=base+ray*hi;
			q=P*vec4(p,1.);
			st=q.xy/q.w*.5+.5;
			float gap=abs(positionAt(st,textureLod(depthTex,st,0.).x).z-p.z);
			vec2 edge=min(st,1.-st);
			float h=smoothstep(0.,.13,min(edge.x,edge.y))*(1.-smoothstep(.65,1.,hi/cfg.z));
			h*=1.-smoothstep(.04,.16+.01*hi,gap);
			h*=smoothstep(0.,.3,-dot(ray,unitNormal(textureLod(nr,st,0.))));
			vec2 radius=(rough*rough*min(15.,hi*5.))/vec2(sz);
			vec3 hit=textureLod(scene,st,0.).rgb*2.;
			for(int j=0;j<6;j++){
				float a=float(j)*1.0472+jitter;
				hit+=textureLod(scene,st+vec2(cos(a),sin(a))*radius,0.).rgb;
			}
			radiance=mix(radiance,hit*.125,h);
			break;
		}
		last=t;
	}
	// Only selected geometry enters the planar pass. Defer to the
	// screen ray at grazing normals and outside the supporting slab.
	if(deck && flags.y>.5){
		vec3 bent=n-transpose(mat3(world))*up;
		vec4 image=mirrorAt(uv,vec2(bent.x,bent.y)*(street?.24:.34),rough,-v.z,jitter);
		// The isolated viewport is premultiplied. Blurring its alpha and
		// multiplying by it again would erase thin struts and railings.
		float film=street?facet*(1.-smoothstep(.34,.63,rough)):1.;
		radiance=radiance*(1.-clamp(image.a,0.,1.)*film)+image.rgb*film*(street?1.48:2.35);
	}
	float fresnel=.15+.85*pow(1.-clamp(dot(-viewDir,n),0.,1.),5.);
	float gain=deck ? (.16+.84*fresnel)*.62 : fresnel*.68;
	if(street){
		// Water is a thin dielectric coat. Matt roads and painted
		// crossings receive only the broader, low contrast component.
		float water=rain?1.-smoothstep(.21,.44,rough):0.;
		gain=deck?mix(.63*fresnel,.27+1.06*fresnel,water):.75*fresnel;
	}
	vec3 curr=cfg.x*gain*(1.-smoothstep(.1,deck?.74:.53,rough))*min(radiance,vec3(4.));
	vec2 h=uv+mv;
	float w=cfg.w*validHistory(h,mv,v,on)*exp(-4.*length(mv));
	vec3 old=textureLod(history,h,0.).rgb;
	vec3 limit=vec3(.04)+.65*curr;
	savePixel(id,mix(curr,clamp(old,curr-limit,curr+limit),w),-v.z,on,mv);
}
"""
