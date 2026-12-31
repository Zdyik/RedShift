extends RefCounted
## Builds props out of simple solids into one mesh, so a whole workshop, stall or crane costs one draw.
## Every vertex carries its own paint: colour in COLOR, and roughness, metalness, glow and behaviour in CUSTOM0.
## relay_prop.gdshader reads them. UV is metres from the middle of a face and UV2 its half size, which is
## what the shader uses to wear the edges.
## Moving kinds take their numbers from 'pivot': the axle of a spinning part, or how far and how long for a
## sliding one (DOOR slides by pivot.x as its train tells it to). TROLLEY, HOOK and LOAD run one crane cycle together: across by pivot.x, down by pivot.y.
enum {PLAIN, LAMP, BLINK, SCREEN, WELD, CHASE, GLASS, SPIN_Y, SPIN_Z, SPIN_X, SWAY, PULSE, GOODS, ART, TINT, WINDOWS, SWING, TROLLEY, HOOK, LOAD, SLIDE_X, SLIDE_Y, SLIDE_Z, ARM, WATER, LEG_A, LEG_B, ARM_A, ARM_B, DOOR, PANE}
const GLOW_MAX := 12.0
const KINDS := 32.0
# Last encoded value for relay_prop. Cladding has a separate finish table.
const TIMBER := 32
var at := Transform3D.IDENTITY           # placed in front of everything that follows
var pivot := Vector2.INF                 # for the spinning kinds: where the axle is, in the finished mesh
var _pos := PackedVector3Array()
var _nor := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _col := PackedColorArray()
var _pay := PackedByteArray()
var _idx := PackedInt32Array()
var _c := Color.WHITE
# What sort of face is being laid down, carried in the alpha of COLOR: 0 curved, ROUND the end of a rod, and
# above that a rectangle whose UV2 is its half size, with a number of its own. shaders/relief.gdshaderinc
# fits rims, screws and louvres to the rectangles.
const ROUND := .04
var _tag := 0.
var _made := 0
var _p := PackedByteArray([128,0,0,0])
var _slot := ""
var _cached: ArrayMesh
var _simplified: ImporterMesh
var _store

# Restore geometry only. The builder still places collisions, signs, lights and doors.
func _init(loading = null, slot := ""):
	if not loading or slot.is_empty(): return
	_slot = slot
	_store = loading.cache.meshes
	_cached = _store.read(slot).get("mesh")

## Paint for what follows. Colour as you would pick it on screen; glow in emission units.
func paint(colour: Color, rough := .5, metal := 0., glow := 0., kind := PLAIN):
	if _cached: return
	if glow>0. and kind==PLAIN: kind = LAMP
	_c = colour
	_p = PackedByteArray([int(clampf(rough,0,1)*255.),int(clampf(metal,0,1)*255.),int(clampf(glow/GLOW_MAX,0,1)*255.),int(float(kind)/KINDS*255.+.5)])

## A crane's rope: its top runs with the trolley and its foot with the hook.
func rope(a: Vector3, b: Vector3, r: float, top := TROLLEY, foot := HOOK):
	if _cached: return
	var k := _pos.size()
	for j in 5:
		var q := TAU*j/4
		var n := Vector3(cos(q),0,sin(q))
		_p[3] = int(float(top)/KINDS*255.+.5)
		_v(a+n*r,n,Vector2.ZERO,Vector2(1e3,1e3))
		_p[3] = int(float(foot)/KINDS*255.+.5)
		_v(b+n*r,n,Vector2.ZERO,Vector2(1e3,1e3))
	for j in 4:
		var i := k+j*2
		_idx.append_array(PackedInt32Array([i,i+1,i+2,i+2,i+1,i+3]))

func _v(p: Vector3, n: Vector3, uv: Vector2, uv2: Vector2):
	_pos.append(at*p)
	_nor.append((at.basis*n).normalized())
	_uv.append(uv)
	_uv2.append(uv2 if pivot==Vector2.INF else pivot)
	_col.append(Color(_c.r,_c.g,_c.b,_tag) if _c.a == 1. else _c)
	_pay.append_array(_p)

func _rectangle():
	_made += 1
	_tag = .08+.92*fposmod(_made*.61803399,1.)

const FACES := [[Vector3(0,0,1),Vector3(1,0,0),Vector3(0,1,0)],[Vector3(0,0,-1),Vector3(-1,0,0),Vector3(0,1,0)],[Vector3(1,0,0),Vector3(0,0,-1),Vector3(0,1,0)],
	[Vector3(-1,0,0),Vector3(0,0,1),Vector3(0,1,0)],[Vector3(0,1,0),Vector3(1,0,0),Vector3(0,0,-1)],[Vector3(0,-1,0),Vector3(1,0,0),Vector3(0,0,1)]]

const CORNERS := [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(-1.,1.),Vector2(1.,1.)]

func box(centre: Vector3, size: Vector3, turn := Basis.IDENTITY):
	if _cached: return
	var h := size*.5
	_rectangle()
	var tint := Color(_c.r,_c.g,_c.b,_tag) if _c.a == 1. else _c
	# All four vertices on a flat share the transformed normal and pivot.
	# Keep the corner order and UVs used by the relief shader and mesh LODs.
	for f in FACES:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var w: Vector3 = f[2]
		var hu := absf(u.dot(h))
		var hw := absf(w.dot(h))
		var hn := absf(n.dot(h))
		var k := _pos.size()
		var normal := (at.basis*(turn*n)).normalized()
		var extent := Vector2(hu,hw)
		var chart := extent if pivot == Vector2.INF else pivot
		var mid := n*hn
		var across := u*hu
		var up := w*hw
		for corner:Vector2 in CORNERS:
			_pos.append(at*(centre+turn*(mid+across*corner.x+up*corner.y)))
			_nor.append(normal)
			_uv.append(extent*corner)
			_uv2.append(chart)
			_col.append(tint)
			_pay.append_array(_p)
		_idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	_tag = 0.

## Rolled or routed edges on hand-scale objects. The inset box is the
## centre of the fillet. Adjacent faces meet at the same point and share
## the same radial normal even where three edges meet. Keep UV in metres.
## 96 vertices, 108 triangles. Use bevel() for single-cut distant parts.
func soft_box(centre:Vector3,size:Vector3,radius:float,turn:=Basis.IDENTITY):
	if _cached: return
	var h:=size.abs()*.5
	var r:=minf(radius,h[h.min_axis_index()]*.96)
	if r<.00025:
		box(centre,size,turn)
		return
	var core:=h-Vector3.ONE*r
	for face in FACES:
		var n:Vector3=face[0]
		var u:Vector3=face[1]
		var v:Vector3=face[2]
		var limits:=Vector2(absf(h.dot(u)),absf(h.dot(v)))
		var first:=_pos.size()
		for y in 4:
			for x in 4:
				var axis:=n+u*(int(x==3)-int(x==0))+v*(int(y==3)-int(y==0))
				var normal:=axis.normalized()
				var corner:=n+u*signf(x-1.5)+v*signf(y-1.5)
				var pt:=core*corner+normal*r
				_v(centre+turn*pt,turn*normal,Vector2(pt.dot(u),pt.dot(v)),limits)
		for y in 3:
			for x in 3:
				var a:=first+y*4+x
				# Match each corner fan to the diagonal toward the flat.
				if x==y:
					_idx.append_array(PackedInt32Array([a,a+4,a+5,a,a+5,a+1]))
				else:
					_idx.append_array(PackedInt32Array([a,a+4,a+1,a+1,a+4,a+5]))

## A sawn length along local X. Only the shoulders recede. The bearing
## faces, axes of fasteners and the overall stock envelope stay put.
## Each pair of adjacent faces repeats exactly the same half-round sample
## with a separate metre chart. End caps have their own cross-cut chart.
func board(centre:Vector3,size:Vector3,turn:=Basis.IDENTITY,radius:=.009,exposure:=1.) -> void:
	if _cached:return
	var h:=size*.5
	var r:=minf(radius,minf(h.y,h.z)*.39)
	if h.x<.17 or r<.0006:
		bevel(centre,size,turn,radius)
		return
	var grain:=centre.dot(Vector3(4.341,79.481,23.575))+size.x*3.73
	var phase:=sin(grain)*.5+.5
	var cut:=h.x*lerpf(-.68,.65,phase)
	var dx:=minf(h.x*.17,.038+phase*.046)
	var end:=r*.42
	var stations:=[-h.x,-h.x+end,cut-dx,cut-.31*dx,cut+.11*dx,cut+dx,h.x-end,h.x]
	var strength:=clampf(exposure,0.,1.)
	var first:=_pos.size()
	var front:=1. if cos(1.71*grain)>.0 else -1.
	var ends:=PackedVector2Array()
	for row in stations.size():
		var x:float=stations[row]
		var tip:=row==0 or row==stations.size()-1
		var inset:=end if tip else 0.
		var wear:=strength*(1. if row==3 else (.63 if row==4 else .0))
		var crush:=r*wear*(.57+.75*phase)
		# top, front, underside, rear in order around the grain
		for face in 4:
			var n:Vector3=[Vector3.UP,Vector3.BACK,Vector3.DOWN,Vector3.FORWARD][face]
			var t:=Vector3.RIGHT.cross(n)
			var limit:=absf(t.dot(h))
			for k in 4:
				var side:=t*(-1. if k<2 else 1.)
				var corner:=n+side
				var hit:=corner.y>0. and corner.z==front
				var wave:=sin(grain+corner.z*4.1+corner.y+x*5.32)
				var wobble:=strength*(.19*wave+.12*corner.y)
				var fillet:=r*(1.+wobble)+(crush if hit else 0.)
				var radial:=corner.normalized() if k==0 or k==3 else n
				var pt:=Vector3.RIGHT*x+corner*(h-Vector3.ONE*(fillet+inset))+radial*fillet
				# One steep split face and one longer planed shoulder.
				if hit and k in [0,3]:
					pt-=corner*(.31*crush)
				var normal:=radial
				if tip:normal+=Vector3.RIGHT*signf(x)*.72
				elif hit and k in [0,3]:normal.x=wear*(.18 if row==3 else -.24)
				if tip and k<3:ends.append(Vector2(pt.z,pt.y))
				var uv:=Vector2(x,pt.dot(t))
				_v(centre+turn*pt,turn*normal.normalized(),uv,Vector2(h.x,limit))
				if row>0 and k>0:
					var a:=_pos.size()-18
					_idx.append_array(PackedInt32Array([a,a+16,a+1,a+1,a+16,a+17]))
	for cap in 2:
		var offset:=first+cap*(stations.size()-1)*16
		var sign_x:=1. if cap else -1.
		var axis:=turn*Vector3.RIGHT*sign_x
		var mid:=centre+axis*h.x
		var hub:=_pos.size()
		_v(mid,axis,Vector2.ZERO,Vector2(h.z,h.y))
		for arc in 12:
			var src:=offset+int(arc/3)*4+arc%3
			# Copy final positions to avoid a second application of at.
			_v(mid,axis,ends[cap*12+arc],Vector2(h.z,h.y))
			_pos[-1]=_pos[src]
			var a:=hub+1+arc
			var b:=hub+1+(arc+1)%12
			_idx.append_array(PackedInt32Array([hub,b,a] if cap else [hub,a,b]))

## Milled casing. Keep the outer span, pivot and paint of box(). Six flats,
## twelve tangent strips and eight corner cuts. Only used on close fittings.
func bevel(centre:Vector3,size:Vector3,turn:=Basis.IDENTITY,radius:=.018):
	if _cached: return
	var h:=size*.5
	var r:=minf(radius,minf(h.x,minf(h.y,h.z))*.42)
	if r<.0005:
		box(centre,size,turn)
		return
	var span:=h-Vector3.ONE*r
	_rectangle()
	for f in FACES:
		var n:Vector3=f[0]
		var u:Vector3=f[1]
		var v:Vector3=f[2]
		var limits:=Vector2(absf(span.dot(u)),absf(span.dot(v)))
		var k:=_pos.size()
		for sign2:Vector2 in CORNERS:
			var uv:Vector2=limits*sign2
			_v(centre+turn*(n*h+u*uv.x+v*uv.y),turn*n,uv,limits)
		_idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	_tag=0.
	# u cross v is the tangent. The UVs on the cut are separate from
	# the flats so no derivatives cross a texture seam.
	for pair in [[Vector3.RIGHT,Vector3.UP],[Vector3.UP,Vector3.BACK],[Vector3.BACK,Vector3.RIGHT]]:
		for i in [-1.,1.]:
			for j in [-1.,1.]:
				var u:Vector3=pair[0]*i
				var v:Vector3=pair[1]*j
				var t:=u.cross(v)
				var w:=absf(span.dot(t))
				var mid:=(u+v)*span
				var k:=_pos.size()
				for side in [-1.,1.]:
					for axis in [u,v]:
						var n:Vector3=(axis+.53*(u+v)).normalized()
						var uv:=Vector2((.707 if axis==v else -.707)*r,side*w)
						_v(centre+turn*(mid+t*w*side+axis*r),turn*n,uv,Vector2(999.,999.))
				_idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			for z in [-1.,1.]:
				var d:=Vector3(x,y,z)
				var k:=_pos.size()
				for axis in [Vector3(x,0,0),Vector3(0,y,0),Vector3(0,0,z)]:
					_v(centre+turn*(d*span+axis*r),turn*d.normalized(),Vector2(axis.x,axis.y)*r,Vector2(999.,999.))
				_idx.append_array(PackedInt32Array([k,k+2,k+1] if x*y*z>0. else [k,k+1,k+2]))

## A flat panel facing +z of 'turn'. uv covers a cell of an art sheet when cells is set.
# Planar support for the room_contact material. UV2 holds the true
# footprint, independent of overhang. Pigment is the occluder's tint.
func support_patch(centre:Vector3,size:Vector2,turn:Basis,feather:float,strength:float,curve:float,pigment:Color):
	if _cached: return
	paint(Color(pigment.srgb_to_linear(),strength),0.,curve)
	panel(centre,size+Vector2.ONE*(feather*2.),turn)
	for i in range(_uv2.size()-4,_uv2.size()):_uv2[i]=size*.5

func panel(centre: Vector3, size: Vector2, turn := Basis.IDENTITY, cell := -1, cells := Vector2.ONE):
	if _cached: return
	var k := _pos.size()
	_rectangle()
	for c in [[-.5,-.5],[.5,-.5],[-.5,.5],[.5,.5]]:
		var uv := Vector2(c[0]*size.x,c[1]*size.y)
		if cell>=0: uv = (Vector2(cell%int(cells.x),cell/int(cells.x))+Vector2(.5+c[0],.5-c[1]))/cells
		_v(centre+turn*Vector3(c[0]*size.x,c[1]*size.y,0),turn.z,uv,size*.5)
	_idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	_tag = 0.

func rod(a: Vector3, b: Vector3, r0: float, r1 := -1., segs := 10, caps := true):
	if _cached: return
	if r1<0.: r1 = r0
	var d := (b-a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y)<.95 else Vector3.RIGHT).normalized()
	var t := d.cross(s)
	var long := a.distance_to(b)
	var k := _pos.size()
	for j in segs+1:
		var q := TAU*j/segs
		var n := s*cos(q)+t*sin(q)
		_v(a+n*r0,n,Vector2(q*r0,-long*.5),Vector2(1e3,long*.5))
		_v(b+n*r1,n,Vector2(q*r0,long*.5),Vector2(1e3,long*.5))
	for j in segs:
		var i := k+j*2
		_idx.append_array(PackedInt32Array([i,i+1,i+2,i+2,i+1,i+3]))
	if not caps: return
	_tag = ROUND
	for e in [[a,-d,r0],[b,d,r1]]:
		if e[2]<.004: continue
		k = _pos.size()
		_v(e[0],e[1],Vector2.ZERO,Vector2(e[2],e[2]))
		for j in segs+1:
			var q := TAU*j/segs
			_v(e[0]+(s*cos(q)+t*sin(q))*e[2],e[1],Vector2(cos(q),sin(q))*e[2],Vector2(e[2],e[2])*1.01)
		for j in segs:
			if e[1]==d: _idx.append_array(PackedInt32Array([k,k+2+j,k+1+j]))
			else: _idx.append_array(PackedInt32Array([k,k+1+j,k+2+j]))
	_tag = 0.

## Open liquid in the same batch as its vessel. UV is the distance in
## metres from the centre, UV2 carries the finish, phase and inner radius.
## The last 4.2 mm climb the wall. No underside or doubled centre faces.
enum Drink { TEA = 970, COFFEE, LATTE, BROTH }
func drink(centre: Vector3, radius: float, segs: int, style := Drink.COFFEE) -> void:
	if _cached: return
	var saved := pivot
	var phase := fposmod((at*centre).dot(Vector3(2.715,7.51,3.94)),1.)
	pivot = Vector2(float(style)+.125+.75*phase,radius)
	var hub := _pos.size()
	_v(centre,Vector3.UP,Vector2.ZERO,pivot)
	var rings := [Vector3(radius*.58,0.,0.),Vector3(radius-.0042,0.,.024),
			Vector3(radius-.0012,.00052,.37),Vector3(radius,.00148,1.08)]
	for ring: Vector3 in rings:
		var start := _pos.size()
		for i in segs:
			var radial := Vector2.from_angle(TAU*i/segs)
			var side := Vector3(radial.x,0.,radial.y)
			_v(centre+side*ring.x+Vector3.UP*ring.y,Vector3.UP-side*ring.z,radial*ring.x,pivot)
			var a := start+i
			var b := start+(i+1)%segs
			if start==hub+1:
				_idx.append_array(PackedInt32Array([hub,a,b]))
			else:
				_idx.append_array(PackedInt32Array([a-segs,a,b,a-segs,b,b-segs]))
	pivot = saved

func pipe(path: Array, r: float, segs := 8):
	if _cached: return
	for i in path.size()-1:
		rod(path[i],path[i+1],r,r,segs,false)
		if i>0: ball(path[i],Vector3.ONE*r*1.02,segs,4)
	ball(path[0],Vector3.ONE*r,segs,4)
	ball(path[-1],Vector3.ONE*r,segs,4)

func ball(centre: Vector3, r: Vector3, segs := 14, rings := 8, turn := Basis.IDENTITY):
	if _cached: return
	var k := _pos.size()
	for i in rings+1:
		var b := PI*i/rings
		for j in segs+1:
			var a := TAU*j/segs
			var d := Vector3(sin(b)*cos(a),cos(b),sin(b)*sin(a))
			_v(centre+turn*(d*r),turn*(d/r).normalized(),Vector2(a*maxf(r.x,r.z),(b-PI*.5)*r.y),Vector2(1e3,1e3))
	for i in rings:
		for j in segs:
			var q := k+i*(segs+1)+j
			_idx.append_array(PackedInt32Array([q,q+segs+1,q+1,q+1,q+segs+1,q+segs+2]))

func ring(centre: Vector3, axis: Vector3, big: float, small: float, segs := 28, section := 8, from := 0., to := TAU):
	if _cached: return
	var s := axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
	var t := axis.cross(s).normalized()
	var k := _pos.size()
	for i in segs+1:
		var a := lerpf(from,to,float(i)/segs)
		var d := s*cos(a)+t*sin(a)
		for j in section+1:
			var b := TAU*j/section
			var n := d*cos(b)+axis.normalized()*sin(b)
			_v(centre+d*big+n*small,n,Vector2(a*big,b*small),Vector2(1e3,1e3))
	for i in segs:
		for j in section:
			var q := k+i*(section+1)+j
			_idx.append_array(PackedInt32Array([q,q+1,q+section+1,q+1,q+section+2,q+section+1]))

## A turned form: points are (radius, height). 'inside' paints the inner face instead, for bowls and dishes.
func turned(centre: Vector3, profile: Array, segs := 24, turn := Basis.IDENTITY, inside := false):
	if _cached: return
	if profile[0].y>profile[-1].y:
		profile = profile.duplicate()
		profile.reverse()
	var n := profile.size()
	var k := _pos.size()
	for i in n:
		var d: Vector2 = profile[mini(i+1,n-1)]-profile[maxi(i-1,0)]
		var q := Vector2(d.y,-d.x).normalized()*(-1. if inside else 1.)
		for j in segs+1:
			var a := TAU*j/segs
			var c := Vector3(cos(a),0,sin(a))
			_v(centre+turn*(c*profile[i].x+Vector3.UP*profile[i].y),turn*(c*q.x+Vector3.UP*q.y),Vector2(a*maxf(.2,profile[i].x),profile[i].y),Vector2(1e3,1e3))
	for i in n-1:
		for j in segs:
			var q := k+i*(segs+1)+j
			_idx.append_array(PackedInt32Array([q,q+segs+1,q+1,q+1,q+segs+1,q+segs+2] if inside else [q,q+1,q+segs+1,q+1,q+segs+2,q+segs+1]))

## A lattice girder from a to b: four chords and a zigzag on each side.
func truss(a: Vector3, b: Vector3, wide: float, deep: float, r: float, bays := 0, up := Vector3.UP):
	if _cached: return
	var d := (b-a).normalized()
	var s := d.cross(up).normalized()
	var t := s.cross(d).normalized()
	var long := a.distance_to(b)
	if bays<1: bays = maxi(1,int(round(long/maxf(wide,deep))))
	var c := [s*wide*.5+t*deep*.5,-s*wide*.5+t*deep*.5,-s*wide*.5-t*deep*.5,s*wide*.5-t*deep*.5]
	for q in c: rod(a+q,b+q,r,r,6,false)
	for i in bays+1:
		var p := a+d*long*i/bays
		for j in 4: rod(p+c[j],p+c[(j+1)%4],r*.6,r*.6,5,false)
		if i==bays: break
		var e := p+d*long/bays
		for j in 4: rod(p+c[j],e+c[(j+1)%4],r*.6,r*.6,5,false) if (i+j)%2 else rod(p+c[(j+1)%4],e+c[j],r*.6,r*.6,5,false)

func is_cached() -> bool: return _cached != null
func empty() -> bool: return not is_cached() and _pos.is_empty()

const FORM := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

func _arrays() -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _pos
	arrays[Mesh.ARRAY_NORMAL] = _nor
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	arrays[Mesh.ARRAY_COLOR] = _col
	arrays[Mesh.ARRAY_CUSTOM0] = _pay
	arrays[Mesh.ARRAY_INDEX] = _idx
	return arrays

func _source() -> ImporterMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES,_arrays(),[],{},null,"",FORM)
	return im

## A mesh above 2,000 triangles also carries its lower levels of detail.
func mesh() -> ArrayMesh:
	if _cached: return _cached
	var result := _build_mesh()
	if _store: _store.save(_slot, result)
	return result

# Called only after the last vertex. A worker can simplify its own CPU
# arrays ahead of time. The final GPU mesh stays on the scene thread.
func prepare_lods() -> void:
	if _idx.size()>6000 and not _simplified:
		_simplified = _source()
		_simplified.generate_lods(55.,-1.,[])

func _build_mesh() -> ArrayMesh:
	prepare_lods()
	if _simplified:
		var result := _simplified.get_mesh()
		_simplified = null
		return result
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_arrays(),[],{},FORM)
	return m

## Put the finished mesh in the scene. 'range_end' hides it beyond that distance.
## Pass a loader only for static props whose mesh won't be read until reveal.
func place(parent: Node3D, title: String, mat: Material, range_end := 0., shadows := false, loading = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	if loading and not _cached and _idx.size() > 6000:
		loading.schedule_lods(_source(), mi, _slot)
	else:
		mi.mesh = mesh()
	mi.material_override = mat
	_common(mi,range_end,shadows)
	parent.add_child(mi)
	return mi

## Many copies of one mesh. They are split into blocks along the ring, because the engine culls and fades a
## MultiMesh as a whole: without blocks a bench 600 m away would keep every other bench in the scene.
static func many(parent: Node3D, title: String, m: Mesh, mat: Material, spots: Array, custom := [], range_end := 0., shadows := false, margin := 0., cell := 0., group: StringName = &"") -> MultiMeshInstance3D:
	var blocks := partition(spots,range_end,cell)
	var last: MultiMeshInstance3D
	for key in blocks:
		last = batch(parent,key,blocks[key],title,m,mat,spots,custom,range_end,shadows,margin,blocks.size()==1,group)
	return last

static func partition(spots: Array, range_end: float, cell: float) -> Dictionary:
	if cell<=0.: cell = clampf(range_end*.55,70.,1500.) if range_end>0. else 1500.
	var blocks := {}
	for i in spots.size():
		var o: Vector3 = spots[i].origin
		var key := Vector3i((o/cell).round())
		if not blocks.has(key): blocks[key] = []
		blocks[key].append(i)
	return blocks

static func batch(parent: Node3D, key: Vector3i, list: Array, title: String, m: Mesh, mat: Material,
		spots: Array, custom: Array, range_end: float, shadows: bool, margin: float, single: bool, group: StringName = &"") -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not custom.is_empty()
	mm.mesh = m
	mm.instance_count = list.size()
	for j in list.size():
		mm.set_instance_transform(j,spots[list[j]])
		if not custom.is_empty(): mm.set_instance_custom_data(j,custom[list[j]])
	var last := MultiMeshInstance3D.new()
	last.name = title if single else "%s_%d_%d" % [title,key.x,key.y]
	last.multimesh = mm
	last.material_override = mat
	last.extra_cull_margin = margin
	# Repeated architectural details and foliage can switch before the
	# subpixel threshold used on isolated close models.
	if mat is ShaderMaterial and mat.shader:
		var shader: String = mat.shader.resource_path.get_file()
		if range_end >= 90. and shader in ["relay_clad.gdshader","relay_prop.gdshader","relay_leaf.gdshader","relay_bark.gdshader","relay_rainscreen.gdshader"]:
			last.lod_bias = .56
		elif range_end == 0. and shader in ["relay_clad.gdshader","relay_prop.gdshader","relay_rainscreen.gdshader"]:
			# Full-length facade rows remain visible across the entire ring.
			last.lod_bias = .7
	_common(last,range_end,shadows)
	if not group.is_empty():
		last.add_to_group(group)
		# Streamed cells can be created after the initial reflection and quality passes.
		if group == &"street_reflector":
			last.layers |= RingCity.StreetLights.MIRROR
		else:
			var host := parent
			while host and not host.has_method(&"apply_detail_batch"):
				host = host.get_parent_node_3d()
			if host: host.call(&"apply_detail_batch", last)
	parent.add_child(last)
	return last

static func _common(mi: GeometryInstance3D, range_end: float, shadows: bool):
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if range_end>0.:
		mi.visibility_range_end = range_end
		mi.visibility_range_end_margin = range_end*.08
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
