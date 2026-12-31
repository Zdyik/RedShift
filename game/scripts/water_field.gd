extends RefCounted
## Local, signed surface displacement in metres. Adapted from WebGL Water
## (Evan Wallace) and Godot's compute/texture demo. See WATER_LICENSES.txt.
## One sliding grid for the active body of water, never one per instance.
const GPU = preload("res://addons/rs_core/gpu.gd")
const SIDE := 256
const STEP := 1./60.
const MAX_STEPS := 8
const MAX_HITS := 6
const REST := 4.8
signal foot_strike(sole: Vector2, direction: Vector2, pace: float)

var _targets: Array[ShaderMaterial] = []
var _output := Texture2DRD.new()
var _hits := PackedVector4Array()
var _cell := .065
var _centre := Vector2.ZERO
var _previous := Vector2.INF
var _remaining := 0.
var _elapsed := 0.
var _enabled := RenderingServer.get_rendering_device()!=null
var _domain := Vector4.ZERO
var _started := false
var _foot := 1.
var _step_phase := 0.
var _last_pos := Vector2.INF
var _dry := true
# Local current in world x,z metres / second. Does not move the camera.
var flow := Vector2.ZERO
## Deeper propagation and vertical momentum for open water only. Wet
## pavement and indoor channels retain the thin-film response by default.
var open_water := false
# Small, dispersive wave packets below the resolution of the height mesh.
# Each record stores world x,z, age and signed strength in [-1.3,1.3].
# Only falling clumps use the disjoint range 2 + positive strength.
const PACKETS := 6
var _receiver: ShaderMaterial
var _packets := PackedVector4Array()
var _pending := PackedVector4Array()

func bind_packets(receiver: ShaderMaterial) -> void:
	_receiver=receiver
	_receiver.set_shader_parameter("packet_count",0)

func _advance_packets(steps: int, travel: Vector2) -> void:
	if not _receiver or (_packets.is_empty() and _pending.is_empty()): return
	for i in range(_packets.size()-1,-1,-1):
		var p := _packets[i]+Vector4(travel.x,travel.y,STEP*steps,0.)
		if p.z>=2.65: _packets.remove_at(i)
		else: _packets[i]=p
	# A hit is injected at the end of the first tick. Only subsequent
	# solver ticks advect that source, even after a missed render frame.
	for p in _pending:
		var age := STEP*(steps-1)
		if _packets.size()>=PACKETS: _packets.remove_at(0)
		_packets.append(p+Vector4(flow.x*age,flow.y*age,age,0.))
	_pending.clear()
	_receiver.set_shader_parameter("packet_count",_packets.size())
	if not _packets.is_empty():
		var padded:=_packets.duplicate()
		padded.resize(PACKETS)
		_receiver.set_shader_parameter("packets",padded)
var _drift := Vector2.ZERO  # Fractional texels in the frame of the current.

## Follow actual gait and landings. Keep old waves where they were emitted
## if the walker steps onto a bridge. The caller tests floor contact for a
## wet pavement, but only the free-surface crossing for a deep river.
func walk(dt: float, at: Vector2, player: PlayerTP, contact: bool, strength: float) -> void:
	if _targets.is_empty(): return
	var travel := at-_last_pos
	var wet := contact and not player.passenger
	if wet:
		# Moving the patch after a long dry walk resets old simulation data.
		# Evaluate the foot crossing before that reset, in world space.
		var landed := _last_pos.is_finite() and travel.length_squared()<1. and (_dry or player.step_t<_step_phase)
		move_to(at)
		if landed:
			_foot = -_foot
			# The actor samples displacement on the physics clock. Rendering
			# at 120 Hz must not double the kick from a 60 Hz physics step.
			var speed := smoothstep(.3,6.,player.actor.speed)
			if _dry:
				speed = maxf(speed,smoothstep(1.,8.,-player.velocity.dot(player.up_direction)))
			var axis := travel.normalized()
			var sole := at+axis.orthogonal()*.105*_foot
			impact(sole,.18+.08*speed,-strength*(.54+.46*speed))
			if axis!=Vector2.ZERO: impact(sole-axis*.14,.16,strength*.42)
			foot_strike.emit(sole,axis,speed)
	_last_pos = at
	_step_phase = player.step_t
	_dry = not wet
	tick(dt)

func bind(material: ShaderMaterial, cell_metres := .065) -> void:
	if not _enabled or material in _targets: return
	assert(cell_metres>0. and (_targets.is_empty() or is_equal_approx(_cell,cell_metres)))
	_cell = cell_metres
	_targets.append(material)
	material.set_shader_parameter("wake_map",_output)
	material.set_shader_parameter("wake_domain",_domain)

func move_to(at: Vector2) -> void:
	var snapped := (at/_cell).round()
	var travel := (_centre-snapped).abs()
	if maxf(travel.x,travel.y)>=SIDE:
		clear()
	_centre = snapped

func impact(at: Vector2, radius: float, height: float, returning:=false) -> void:
	if _targets.is_empty() or _hits.size()>=MAX_HITS or radius<=0. or is_zero_approx(height): return
	var d := (at/_cell-_centre).abs()
	if maxf(d.x,d.y)>=SIDE*.5: return
	_hits.append(Vector4(at.x,at.y,maxf(1.65,radius/_cell),height))
	# Only actual returning clumps can generate a small secondary ring.
	# A similar-sized pressure impulse must not trigger a detached tip.
	if _receiver and open_water and (absf(height)>.016 or (returning and height<-.010)) and _pending.size()<PACKETS:
		var strength:=clampf(-height/.062,-1.3,1.3)
		if returning and strength>0.: strength+=2.
		_pending.append(Vector4(at.x,at.y,.0,strength))
	_remaining = REST

func _publish(domain: Vector4) -> void:
	if _domain==domain: return
	_domain = domain
	for mat in _targets: mat.set_shader_parameter("wake_domain",domain)

func clear() -> void:
	_packets.clear()
	_pending.clear()
	if _receiver: _receiver.set_shader_parameter("packet_count",0)
	_hits.clear()
	_drift = Vector2.ZERO
	_last_pos = Vector2.INF
	_dry = true
	_previous = Vector2.INF
	_remaining = 0.
	_elapsed = 0.
	_publish(Vector4.ZERO)

func tick(dt: float) -> void:
	if _remaining<=0.: return
	_remaining -= dt
	if _remaining<=0.:
		clear()
		return
	# Retain the outstanding steps through brief stalls. Limit catch-up
	# work per frame and discard excessive debt after a long pause.
	_elapsed = minf(.25,_elapsed+maxf(0.,dt))
	var steps := mini(MAX_STEPS,floori((_elapsed+1e-9)/STEP))
	if steps==0: return
	_elapsed = maxf(0.,_elapsed-steps*STEP)
	# Advect in the moving frame, retaining the sub-cell offset in the
	# sampler transform. Resampling the state each tick would blur the
	# short waves exactly where two wakes cross.
	# Sources are injected on the first fixed step. Advance that resulting
	# state on every remaining step, even on the frame the patch starts.
	var shifts := PackedVector2Array()
	shifts.resize(steps)
	var source_drift := Vector2.ZERO
	var advance := flow*(STEP/_cell)
	for i in steps:
		if i==0 and not _previous.is_finite():
			shifts[i] = Vector2.ONE*SIDE
		else:
			_drift += advance
			var carry := _drift.round()
			_drift -= carry
			shifts[i] = (_centre-_previous if i==0 else Vector2.ZERO)-carry
		if i==0: source_drift = _drift
	_previous = _centre
	_advance_packets(steps,flow*(STEP*steps))
	var args := PackedFloat32Array([0.,0.,_cell,float(_hits.size())])
	for hit in _hits:
		var uv := Vector2(hit.x,hit.y)/_cell-_centre-source_drift+Vector2.ONE*(SIDE*.5)
		args.append_array(PackedFloat32Array([uv.x,uv.y,hit.z,hit.w]))
	args.resize(4+MAX_HITS*4)
	args.append_array(PackedFloat32Array([1. if open_water else 0.,0.,0.,0.]))
	_hits.clear()
	_started = true
	RenderingServer.call_on_render_thread(_advance.bind(shifts,args))
	var origin := (_centre+_drift)*_cell
	_publish(Vector4(origin.x,origin.y,1./(SIDE*_cell),smoothstep(0.,.65,_remaining)))

func release() -> void:
	clear()
	_receiver=null
	for mat in _targets: mat.set_shader_parameter("wake_map",null)
	_targets.clear()
	if _started:
		RenderingServer.call_on_render_thread(_dispose)
		_started = false

func _disable() -> void:
	_enabled = false
	release()

# Render thread only. The sampler stays bound to the third image while the
# first two exchange height / vertical velocity. No GPU readback in play.
var _rd: RenderingDevice
var _solver: Array[RID] = []
var _maps: Array[RID] = []
var _sets: Array[RID] = []
var _read := 0
var _failed := false

func _fail() -> void:
	_failed = true
	_disable.call_deferred()

func _advance(shifts: PackedVector2Array,args: PackedFloat32Array) -> void:
	if _failed: return
	if not _rd:
		_rd = RenderingServer.get_rendering_device()
		_solver = GPU.kernel(_rd,KERNEL,"REDSHIFT surface waves")
		if _solver.is_empty():
			_fail()
			return
		# Preserve the small signed velocity increments between steps. Only
		# the final, filtered material texture needs half precision.
		for i in 3:
			var fmt := RenderingDevice.DATA_FORMAT_R32G32_SFLOAT if i<2 else RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
			_maps.append(GPU.surface(_rd,Vector2i(SIDE,SIDE),fmt))
		if _maps.has(RID()):
			_fail()
			return
		# Two immutable descriptors cover every update and the final normal
		# resolve. UniformSetCacheRD owns them until the maps are freed.
		for page in 2:
			var bindings: Array[RDUniform] = [
				GPU.image(0,_maps[page]),GPU.image(1,_maps[1-page]),GPU.image(2,_maps[2])]
			var descriptor := UniformSetCacheRD.get_cache(_solver[0],0,bindings)
			if not descriptor.is_valid():
				_fail()
				return
			_sets.append(descriptor)
		_output.texture_rd_rid = _maps[2]
	# Resolve the final height and its derivative together, after every
	# write to the last grid is visible (including workgroup boundaries).
	var steps := shifts.size()
	var cl := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(cl,_solver[1])
	for i in steps+1:
		if i==steps:
			args[3] = -1.
		else:
			args[0] = shifts[i].x
			args[1] = shifts[i].y
		_rd.compute_list_bind_uniform_set(cl,_sets[_read],0)
		_rd.compute_list_set_push_constant(cl,args.to_byte_array(),args.size()*4)
		_rd.compute_list_dispatch(cl,SIDE/16,SIDE/16,1)
		if i==steps: break
		_rd.compute_list_add_barrier(cl)
		_read = 1-_read
		args[3] = 0.
	_rd.compute_list_end()

func _dispose() -> void:
	if not _rd: return
	_output.texture_rd_rid = RID()
	_sets.clear()
	GPU.release(_rd,_maps)
	GPU.release(_rd,_solver)
	_read = 0
	_rd = null

const KERNEL := """#version 450
layout(local_size_x=16,local_size_y=16) in;
layout(set=0,binding=0,rg32f) uniform restrict readonly image2D old_state;
layout(set=0,binding=1,rg32f) uniform restrict writeonly image2D next_state;
layout(set=0,binding=2,rgba16f) uniform restrict writeonly image2D display_map;
layout(push_constant,std430) uniform Params { vec4 grid; vec4 hit[6]; vec4 medium; } u;

// A 16 x 16 block plus six neighbours on each side. The sparse radial
// stencil approximates the finite-depth gravity wave operator. See
// Tessendorf, Interactive Water Surfaces, and the fit in WATER.md.
shared float tile[784];
float four(int j,int a,int b) {
	return tile[j+a]+tile[j-a]+tile[j+b]+tile[j-b]-4.*tile[j];
}
float axis(int j,int r){ return four(j,r,28*r); }
float diag(int j,int r){ return four(j,27*r,29*r); }
float oct(int j,int x,int y){
	return four(j,x*28+y,x*28-y)+four(j,y*28+x,y*28-x);
}
float elevation(ivec2 p){
	return imageLoad(old_state,clamp(p,ivec2(0),imageSize(old_state)-1)).r;
}
float slope(ivec2 p,ivec2 a){
	return (8.*(elevation(p+a)-elevation(p-a))-(elevation(p+2*a)-elevation(p-2*a)))/(12.*u.grid.z);
}
// The compact depression and lip are div( d/2 * max(1-|d/R|^2,0)^3 ).
// At small radii a centre sample can miss either lobe. Integrate the
// outward flux on all four cell faces instead. Shared faces use identical
// coordinates, so interior contributions cancel for any sub-texel hit.
float area_impulse(ivec2 cell,vec3 hit,vec2 d){
	float r2=hit.z*hit.z;
	vec4 f=vec4(vec2(cell+1)-hit.xy,vec2(cell)-hit.xy);
	vec4 mid=d.yxyx;
	vec4 extent=sqrt(max(vec4(0.),r2-f*f));
	vec4 lo=max(-extent,mid-.5), hi=min(extent,mid+.5);
	vec4 half_len=.5*max(vec4(0.),hi-lo);
	vec4 centre=.5*(hi+lo);
	// Integrate the even powers about the clipped segment midpoint.
	vec4 z=centre*centre/r2, q=half_len*half_len/r2;
	vec4 k=1.-f*f/r2-z;
	vec4 avg=k*k*k+q*(k*(4.*z-k)+q*(.6*k-2.4*z-q/7.));
	return dot(f*half_len*avg,vec4(1.,1.,-1.,-1.));
}
void main(){
	ivec2 cell=ivec2(gl_GlobalInvocationID.xy), n=imageSize(old_state);
	if(u.grid.w<0.){
		vec2 s=imageLoad(old_state,cell).rg;
		imageStore(display_map,cell,vec4(s.x,slope(cell,ivec2(1,0)),slope(cell,ivec2(0,1)),s.y));
		return;
	}
	ivec2 p=cell+ivec2(u.grid.xy), local=ivec2(gl_LocalInvocationID.xy);
	for(int i=int(gl_LocalInvocationIndex);i<784;i+=256){
		ivec2 q=p-local+ivec2(i%28,i/28)-6;
		tile[i]=(any(lessThan(q,ivec2(0)))||any(greaterThanEqual(q,n)))?0.:imageLoad(old_state,q).r;
	}
	barrier();
	int j=(local.y+6)*28+local.x+6;
	float lap=axis(j,1);
	bool deep=u.medium.x>.5;
	// Coefficients for q*tanh(1.8*q), weighted over 17 directions. Signed
	// off-axis taps suppress the fourfold error of a square grid.
	float acc;
	if(deep){
		// Same 6-cell footprint, fitted to q*tanh(2.4*q) instead.
		// Long packets separate from short waves without accelerating
		// the shortest wavelengths or scaling time for the whole scene.
		acc=.43560419*lap+.07929972*diag(j,1)-.04545035*axis(j,2)
			+.01570618*oct(j,1,2)+.00626861*diag(j,2)+.03297876*axis(j,3)
			+.00793581*oct(j,1,3)+.00377551*oct(j,2,3)+.00945491*diag(j,3)
			-.00848876*axis(j,4)+.00334526*oct(j,1,4)+.00132642*oct(j,2,4)
			-.00694397*oct(j,3,4)+.00584481*diag(j,4)+.00090076*axis(j,5)
			+.00185318*oct(j,1,5)+.00073187*oct(j,2,5)+.00844953*oct(j,3,5)+.00783587*axis(j,6);
	}else{
		acc=.2960090*lap+.1911707*diag(j,1)
		+.0317367*axis(j,2)-.0304372*oct(j,1,2)+.0131117*diag(j,2)
		+.0019716*axis(j,3)+.0209624*oct(j,1,3)+.0136078*oct(j,2,3)-.0091065*diag(j,3)
		+.0066942*axis(j,4)-.0033183*oct(j,1,4)-.0049145*oct(j,2,4)
		+.0051501*oct(j,3,4)+.0004158*diag(j,4)-.0029112*axis(j,5)
		+.0042753*oct(j,1,5)+.0024797*oct(j,2,5)+.0009902*oct(j,3,5)+.0020890*axis(j,6);
	}
	vec2 state=vec2(tile[j],0.);
	if(all(greaterThanEqual(p,ivec2(0))) && all(lessThan(p,n))) state.y=imageLoad(old_state,p).g;
	state.y=(state.y+acc*(9.81/(3600.*max(.018,u.grid.z))))*(deep?.994:.989);
	state.x+=state.y+(deep?.002:.003)*lap;
	for(int i=0;i<int(u.grid.w);++i){
		vec4 hit=u.hit[i];
		vec2 delta=vec2(cell)+.5-hit.xy;
		// The displaced column keeps moving after contact. Integrate the
		// broader return lip over cell faces so this second impulse adds
		// no net water, even for a small, off-centre droplet. Velocity
		// here is metres per fixed tick, not metres per second.
		if(deep){
			float radius=1.62*hit.z;
			if(max(abs(delta.x),abs(delta.y))<radius+.5){
				float rate=sqrt(9.81/(hit.z*u.grid.z));
				state.y+=hit.w*(2.15/60.)*rate*area_impulse(cell,vec3(hit.xy,radius),delta);
			}
		}
		if(hit.z<4.){
			if(max(abs(delta.x),abs(delta.y))<hit.z+.5)
				state.x+=hit.w*area_impulse(cell,hit.xyz,delta);
			continue;
		}
		vec2 d=delta/hit.z;
		float r2=dot(d,d);
		// Keep the original point profile for resolved footprints.
		float a=max(0.,1.-r2);
		state.x+=hit.w*a*a*(1.-4.*r2);
	}
	ivec2 margin=min(cell,n-cell-1);
	float edge=smoothstep(0.,18.,float(min(margin.x,margin.y)));
	state*=mix(.74,1.,edge);
	imageStore(next_state,cell,vec4(state,0.,0.));
}
"""
