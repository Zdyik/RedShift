extends SceneTree
## Run with --headless -s res://worlds/brumere/bake_gorge.gd after changing
## the riverbed or a rock scan. No numerical solve on the game thread.
const Reach = preload("gorge.gd")
const OUT := "res://worlds/brumere/nature/outcrop/rapid_field.res"
const W := 160
const H := 384
const DX := Reach.STEP
var atlas := preload("atlas.gd").new()
var scans := preload("outcrops.gd").new()
var floor_y := PackedFloat32Array()
var depth := PackedFloat32Array()
var potential := PackedFloat32Array()
var velocity := PackedVector2Array()
var elevation := PackedFloat32Array()
var air := PackedFloat32Array()

func _initialize() -> void:
	for a in [floor_y,depth,potential,velocity,elevation,air]: a.resize(W*H)
	for z in H:
		for x in W:
			var q := _point(x,z)
			var k := z*W+x
			floor_y[k] = Reach.floor_sample(atlas,Reach.site(q))
			potential[k] = q.y
	for rock: Vector4 in Reach.ROCKS: _obstacle(rock)
	_solve()
	_wakes()
	_transport()
	var image := Image.create_empty(W,H,false,Image.FORMAT_RGBAH)
	var fastest := .0
	var reverse := 0
	var area := 0
	for k in W*H:
		var v := velocity[k]
		var h := clampf(elevation[k],-.31,.38)
		if not v.is_finite() or not is_finite(h+air[k]):
			push_error("Nonfinite cell ",k)
			quit(1)
			return
		image.set_pixel(k%W,k/W,Color(v.x,v.y,h,clampf(air[k],0.,1.)))
		fastest = maxf(fastest,v.length())
		if v.y<-.05: reverse+=1
		if air[k]>.34: area+=1
	print("Speed ",fastest," m/s, reverse cells ",reverse,", aerated cells ",area)
	if fastest<3. or reverse<16 or area<128:
		quit(1)
		return
	var err := ResourceSaver.save(image,OUT,ResourceSaver.FLAG_COMPRESS)
	print("Flow field ",error_string(err))
	if err==OK: err=_paths(image)
	quit(0 if err==OK else 1)

# Seed by entrained air, then integrate the actual path at 20 Hz. Each
# row is independent. An ended path fades out before it is recycled.
func _paths(image: Image) -> Error:
	var rng := RandomNumberGenerator.new()
	rng.seed = 62731
	var traces := Image.create_empty(64,512,false,Image.FORMAT_RGBAH)
	var row := 0
	for attempt in 30000:
		var p := Vector2(rng.randf_range(-4.75,4.75),rng.randf_range(-16.,13.))
		var v := Reach.sample(image,p)
		if v.a<rng.randf_range(.07,.87) or v.g<.28: continue
		var steps := 0
		var start := p
		for i in 64:
			v = Reach.sample(image,p)
			var mid := Reach.sample(image,p+Vector2(v.r,v.g)*.025)
			var next := Vector2(mid.r,mid.g)
			if next.length_squared()<.024 or absf(p.x)>6.7 or p.y>18.: break
			traces.set_pixel(i,row,Color(p.x,p.y,next.x,next.y))
			steps=i+1
			p+=next*.05
		if steps<64 or p.distance_to(start)<1.6: continue
		row+=1
		if row==512: break
	print("Integrated traces ",row)
	if row<512: return ERR_INVALID_DATA
	return ResourceSaver.save(traces,OUT.replace("field","traces"),ResourceSaver.FLAG_COMPRESS)

func _point(x:int,z:int) -> Vector2:
	return (Vector2(x,z)+Vector2.ONE*.5)*DX-Reach.HALF

# Rasterise the top of the actual mesh into the same datum as the bed.
func _obstacle(rock: Vector4) -> void:
	var p := Reach.site(Vector2(rock.x,rock.y))
	var pose := Reach.pose(rock,Reach.floor_sample(atlas,p))
	var verts := scans.mesh("stone",int(rock.w),0).get_faces()
	for i in range(0,verts.size(),3):
		var a := pose*verts[i]
		var b := pose*verts[i+1]
		var c := pose*verts[i+2]
		var q := Reach.local(Vector2(a.x,a.z))
		var r := Reach.local(Vector2(b.x,b.z))
		var s := Reach.local(Vector2(c.x,c.z))
		var uv := (q+Reach.HALF)/DX
		var lo := Vector2i(((q.min(r).min(s)+Reach.HALF)/DX).floor())
		var hi := Vector2i(((q.max(r).max(s)+Reach.HALF)/DX).ceil())
		r = (r-q)/DX
		s = (s-q)/DX
		var det := r.cross(s)
		if absf(det)<.00001: continue
		for z in range(maxi(0,lo.y),mini(H,hi.y)):
			for x in range(maxi(0,lo.x),mini(W,hi.x)):
				var d := Vector2(x+.5,z+.5)-uv
				var u := d.cross(s)/det
				var v := r.cross(d)/det
				if u>=0. and v>=0. and u+v<=1.:
					var k := x+W*z
					floor_y[k] = maxf(floor_y[k],a.y+(b.y-a.y)*u+(c.y-a.y)*v)

func _solve() -> void:
	# Depth-weighted potential flow. Close flux through dry faces. Pin
	# the upstream/downstream head and relax the interior with SOR.
	var link := PackedFloat32Array()
	link.resize(4*W*H)
	for k in W*H:
		var q := _point(k%W,k/W)
		depth[k] = clampf(-.011*q.y-floor_y[k],0.,1.13)
	for k in range(W+1,W*(H-1)-1):
		var sum := .0
		var j := k*4
		for offset: int in [-1,1,-W,W]:
			var d := minf(depth[k],depth[k+offset])
			link[j] = d*sqrt(d)
			sum += link[j]
			j+=1
		if sum>.001:
			for i in 4: link[4*k+i] /= sum
	for iteration in 216:
		for z in range(1,H-1):
			for k in range(z*W+1,z*W+W-1):
				if depth[k]<=.018: continue
				var j := 4*k
				var phi := potential[k-1]*link[j]+potential[k+1]*link[j+1]+potential[k-W]*link[j+2]+potential[k+W]*link[j+3]
				potential[k] += 1.81*(phi-potential[k])
	for k in range(W+1,W*(H-1)-1):
		var q := _point(k%W,k/W)
		var j := 4*k
		var v := Vector2(link[j+1]*(potential[k+1]-potential[k])+link[j]*(potential[k]-potential[k-1]),
			link[j+3]*(potential[k+W]-potential[k])+link[j+2]*(potential[k]-potential[k-W]))
		var drive := 2.37*sqrt(minf(1.1,depth[k]*1.52))*smoothstep(.012,.23,depth[k])
		v = (v*(2.*drive/DX)).limit_length(4.28)
		velocity[k] = v
		elevation[k] = -.011*q.y+clampf(.019*(4.6-v.length_squared()),-.098,.107)
		var froude := v.length()/sqrt(9.81*maxf(.08,depth[k]))
		air[k] = .39*smoothstep(1.04,1.71,froude)

func _wakes() -> void:
	# Counter-rotating lee cells and oblique standing waves where the
	# split jets rejoin. Radius follows each oriented rock's scale.
	for rock: Vector4 in Reach.ROCKS:
		var r := .64*rock.z
		var center := Vector2(rock.x,rock.y)
		var lo := Vector2i((center+Reach.HALF-Vector2(3.,2.))/DX)
		var hi := Vector2i((center+Reach.HALF+Vector2(3.,6.))/DX)
		for z in range(maxi(0,lo.y),mini(H,hi.y)):
			for x in range(maxi(0,lo.x),mini(W,hi.x)):
				var k := z*W+x
				var d := (_point(x,z)-center)/r
				var wet := smoothstep(.015,.19,depth[k])
				if wet<=0.: continue
				var bow := exp(-6.2*pow(d.length()-1.09,2.))*smoothstep(.0,.91,-d.y)
				var train := absf(d.x)-.85-.33*d.y
				var trail := smoothstep(-.42,.75,d.y)*exp(-.33*maxf(.0,d.y))
				var shoulder := exp(-6.3*train*train)*trail
				var core := exp(-1.75*d.x*d.x-.55*pow(d.y-1.66,2.))*smoothstep(.0,.84,d.y)
				var swirl := Vector2(-d.x*(d.y-1.66),2.47*d.x*d.x-.97)
				velocity[k] = velocity[k].lerp(swirl,core)*wet
				elevation[k] += (.12*bow+.14*shoulder+.089*trail*sin(d.y*3.2+.57*absf(d.x))-.084*core)*wet
				air[k] = maxf(air[k],wet*(.88*bow+1.4*shoulder+.56*core))

func _transport() -> void:
	# Backtrace entrained air through the computed flow. Keep injecting
	# at converging fronts and damp the remaining foam in sheltered pools.
	var source := air.duplicate()
	var next := air.duplicate()
	for i in 38:
		for k in range(W*2,W*(H-2)):
			var delta := velocity[k]*(-.038/DX)
			var x := clampf(k%W+delta.x,0.,W-1.001)
			var y := k/W+delta.y
			var j := int(x)+int(y)*W
			var a := lerpf(air[j],air[j+1],x-int(x))
			var b := lerpf(air[j+W],air[j+W+1],x-int(x))
			next[k] = maxf(source[k],.961*lerpf(a,b,y-int(y)))
		var tmp := air
		air = next
		next = tmp
