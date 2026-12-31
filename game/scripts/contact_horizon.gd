extends CompositorEffect
## Opaque receivers only. The ray length is expressed in screen pixels,
## then bounded in metres. All neighbours come from read-only depth.
const GPU = preload("res://addons/rs_core/gpu.gd")
const SOURCE := """#version 450
layout(local_size_x=8,local_size_y=8) in;
layout(rgba16f,set=0,binding=0) uniform image2D lighting;
layout(set=0,binding=1) uniform sampler2D depth_tex;
layout(push_constant,std430) uniform Params {
	vec4 lens; // focal lengths in pixels, near, far
	vec4 sun;  // view direction toward emitter, strength
	vec4 reach; // fade-in range and fade-out range in metres
} p;
float depth_at(ivec2 xy){
	float d=texelFetch(depth_tex,xy,0).x;
	return p.lens.z/(d+(1.-d)*p.lens.z/p.lens.w);
}
float closest(float a,float b){
	return abs(a)<abs(b)?a:b;
}
void main(){
	ivec2 q=ivec2(gl_GlobalInvocationID.xy);
	ivec2 size=textureSize(depth_tex,0);
	if(any(lessThan(q,ivec2(1)))||any(greaterThanEqual(q,size-1)))return;
	float z=depth_at(q);
	if(z<=p.reach.x||z>=p.reach.w||z>=p.lens.w*.999)return;
	vec2 focal=p.lens.xy;
	float pitch=z/focal.y;
	vec2 origin=vec2(q)+.5;
	vec2 centre=vec2(size)*.5;
	vec2 ray=(origin-centre)/focal;
	vec3 L=p.sun.xyz;
	L.y*=-1.;
	float range=smoothstep(p.reach.x,p.reach.y,z)*(1.-smoothstep(p.reach.z,p.reach.w,z));
	float len=clamp(12.*pitch,.14,2.65);
	vec2 walk=(L.xy+ray*L.z)*focal*len/(z-L.z*len);
	float span=length(walk);
	if(span<1.4)return;
	// Extrapolate the receiver in inverse depth. This rejects a continuous
	// sloped wall without leaking its neighbour across a silhouette.
	vec2 dz=vec2(closest(depth_at(q+ivec2(1,0))-z,z-depth_at(q-ivec2(1,0))),
		closest(depth_at(q+ivec2(0,1))-z,z-depth_at(q-ivec2(0,1))));
	float bias=.006+.24*pitch+.14*length(dz);
	float thick=min(1.5,.085+pitch*5.2);
	float occ=0.;
	float steps=clamp(ceil(span),3.,12.);
	for(int i=1;i<=12;i++){
		if(float(i)>steps)break;
		float t=float(i)/steps;
		vec2 uv=origin+walk*t;
		if(any(lessThan(uv,vec2(0.)))||any(greaterThanEqual(uv,vec2(size))))break;
		ivec2 pixel=ivec2(uv);
		vec2 sample_pos=vec2(pixel)+.5;
		float actual=depth_at(pixel);
		float plane=z/max(.8,1.-dot(dz,sample_pos-origin)/z);
		float along=(t*z)/(z-L.z*len*(1.-t));
		float test=z-L.z*len*along+dot(dz,sample_pos-uv);
		float delta=test-actual;
		float hit=smoothstep(bias,2.2*bias,min(delta,plane-actual))*(1.-smoothstep(.53*thick,thick,delta));
		occ=max(occ,hit*(1.-t*t));
	}
	if(occ<=0.)return;
	vec4 c=imageLoad(lighting,q);
	float edge=smoothstep(0.,14.,min(min(origin.x,origin.y),min(float(size.x)-origin.x,float(size.y)-origin.y)));
	float keep=1.-smoothstep(.66,2.1,dot(c.rgb,vec3(.2126,.7152,.0722)));
	c.rgb*=1.-occ*range*p.sun.w*keep*edge*smoothstep(1.4,4.,span);
	imageStore(lighting,q,c);
}
"""
var rd: RenderingDevice
var kernel: Array[RID]=[]
var nearest: RID
var sun:=Vector4.ZERO
var span:=Vector4(3.,14.,430.,800.)
var failed:=false

func _init()->void:
	effect_callback_type=EFFECT_CALLBACK_TYPE_POST_OPAQUE
	access_resolved_depth=true
	access_resolved_color=true

# Only inspect the scene tree on the main thread.
func sync(light:DirectionalLight3D,weight:float)->void:
	if not is_instance_valid(light) or not light.is_inside_tree() or not light.is_visible_in_tree() or not light.shadow_enabled:
		sun=Vector4.ZERO
		return
	var v:=light.global_basis.z.normalized()
	sun=Vector4(v.x,v.y,v.z,weight*smoothstep(.01,.68,light.light_energy))

func _render_callback(stage:int,data:RenderData)->void:
	var key:=sun
	if stage!=effect_callback_type or failed or key.w==0.:return
	var buffers:=data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene:=data.get_render_scene_data()
	if not buffers or buffers.get_view_count()!=1:return
	var size:=buffers.get_internal_size()
	var proj:=scene.get_cam_projection()
	if proj.is_orthogonal() or size.x<3 or size.y<3:return
	var direction:=scene.get_cam_transform().basis.inverse()*Vector3(key.x,key.y,key.z)
	if not rd:
		rd=RenderingServer.get_rendering_device()
		kernel=GPU.kernel(rd,SOURCE,"Horizon contacts")
		if kernel.is_empty():
			failed=true
			return
		nearest=rd.sampler_create(RDSamplerState.new())
	# This is the renderer's reversed-Z Vulkan projection, not Camera3D's
	# OpenGL projection. Solve d = w.z / metres - z.z at d=1 and d=0.
	var pc:=PackedFloat32Array([absf(proj.x.x)*size.x*.5,absf(proj.y.y)*size.y*.5,
		proj.w.z/(1.+proj.z.z),proj.w.z/maxf(.0000001,proj.z.z),direction.x,direction.y,direction.z,key.w,
		span.x,span.y,span.z,span.w])
	var args:Array[RDUniform]=[GPU.image(0,buffers.get_color_layer(0)),GPU.sample_at(1,buffers.get_depth_layer(0),nearest)]
	failed=not GPU.launch(rd,kernel,args,Vector3i((size.x+7)/8,(size.y+7)/8,1),pc)

func _notification(what:int)->void:
	if what==NOTIFICATION_PREDELETE and rd:
		RenderingServer.call_on_render_thread(GPU.release.bind(rd,kernel+[nearest]))
