extends RefCounted
## The outside of the High Council relay, drawn in the Kestrel's language: swept pearl shells, dark continuous
## glass, floating arcs, energy that runs somewhere. Everything is a surface swept along the ring, so 25 km of
## station costs a few dozen draws. All positions are station-local. Rim frame: x along the ring, y toward the
## axis from the outer radius, z proud of the front face.
const SEG := 384
const PORT_X := 262.0                    # half width of the Bay 3 fairing, along the ring
const PORT_Y := 100.0                    # the opening's centre in the rim frame
const PROUD := 48.0                      # Station.resolve() treats the ring as solid this far out
const FUNNEL := Vector3(206,112,66)      # outer half size of the Bay 3 funnel and how far it stands proud
const DOCK_Z := 104.0                    # the floating arcs, ahead of the front face
const DOCK_R := 170.0
const RELAY_R := 3050.0                  # the inner ring
const RELAY_HR := 98.0                   # its radial half extent, for collision
const RELAY_HZ := 104.0                   # and axial
const RADIATOR_R := 4410.0
var st: Station
var root: Node3D
var relay: Node3D
var arcs: Array[Node3D] = []
var arc_mats: Array[ShaderMaterial] = []
var port_mat: ShaderMaterial
var lane_mats: Array[ShaderMaterial] = []
var turn := 0.0
var locked := 0.0
var _drive_hold := -1.

func build(station: Station, loading = null) -> Node3D:
	st = station
	root = Node3D.new()
	root.name = "RelayExterior"
	st.add_child(root)
	_skin()
	if loading: await loading.step()
	_ribs()
	_locks()
	if loading: await loading.step()
	_radiators()
	_relay()
	if loading: await loading.step()
	_adverts()
	_port()
	return root

# ------------------------------------------------------------------ surfaces
# Only the space-facing instances get the larger service modules. Several
# pedestrian-scale meshes reuse the same shaders inside the station.
static func _yard(name: String, params := {}) -> ShaderMaterial:
	var m := Mats.sm(name,params)
	m.set_shader_parameter("orbital_finish",true)
	m.set_shader_parameter("yard_hull",preload("res://assets/exterior/hull.png"))
	m.set_shader_parameter("yard_heat",preload("res://assets/exterior/heat.png"))
	m.set_shader_parameter("yard_orbital",preload("res://assets/exterior/orbital.png"))
	if name=="relay_port":
		m.set_shader_parameter("yard_alloy",preload("res://assets/exterior/alloy.png"))
	if name=="relay_shell":
		m.set_shader_parameter("yard_city",preload("res://assets/exterior/city.png"))
		m.set_shader_parameter("carry",2.25)
	return m

func _mi(mesh: Mesh, mat: Material, title: String, parent: Node3D = null, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.name = title
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if solid: mi.add_to_group("relay_hull")
	(parent if parent else root).add_child(mi)
	return mi

func _many(mesh: Mesh, mat: Material, at: Array, title: String) -> MultiMeshInstance3D:
	var mi := Kit.multi(root,mesh,mat,at,false)
	mi.name = title
	mi.add_to_group("relay_hull")
	return mi

static func _surface(pos: PackedVector3Array, nor: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, rows: int, cols: int) -> ArrayMesh:
	# A grid of rows x cols points. Winding follows the normals (Godot: clockwise from the front).
	var idx := PackedInt32Array()
	var r := rows/2
	var a := r*cols
	var probe := (pos[a+1]-pos[a]).cross(pos[a+cols]-pos[a]).dot(nor[a])
	var flip := probe>0.
	for i in rows-1:
		for j in cols-1:
			var k := i*cols+j
			if flip: idx.append_array(PackedInt32Array([k,k+cols,k+1,k+1,k+cols,k+cols+1]))
			else: idx.append_array(PackedInt32Array([k,k+1,k+cols,k+1,k+cols+1,k+cols]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

## Sweep a profile round the axis. Points are (radius, station z). 'out' says which side is the outside.
static func sweep(profile: PackedVector2Array, out: Vector2, phi0 := 0., phi1 := TAU, segs := SEG) -> ArrayMesh:
	var n := profile.size()
	var run := PackedFloat32Array([0.])
	for j in range(1,n): run.append(run[j-1]+profile[j].distance_to(profile[j-1]))
	var side := PackedVector2Array()
	for j in n:
		var t := (profile[mini(j+1,n-1)]-profile[maxi(j-1,0)]).normalized()
		var q := Vector2(t.y,-t.x)
		side.append(q)
	var mid := n/2
	if side[mid].dot(out)<0.:
		for j in n: side[j] = -side[j]
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in segs+1:
		var phi := lerpf(phi0,phi1,float(i)/segs)
		var d := Vector3(sin(phi),-cos(phi),0)
		for j in n:
			pos.append(d*profile[j].x+Vector3(0,Station.AY,profile[j].y))
			nor.append(d*side[j].x+Vector3(0,0,side[j].y))
			uv.append(Vector2(phi*4000.,run[j]))
			uv2.append(Vector2(run[n-1],run[j]/run[n-1]))
	return _surface(pos,nor,uv,uv2,segs+1,n)

## A swelling plate between two rim heights, as a (radius, z) profile on one face of the ring.
static func swell(y0: float, y1: float, base: float, rise: float, face: float, power := 2.4, n := 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n+1:
		var t := .5-.5*cos(PI*k/n)
		var h := pow(maxf(0.,1.-pow(absf(2.*t-1.),power)),1./power)
		var z := base+rise*h
		out.append(Vector2(4000.-lerpf(y0,y1,t),861.+z if face>0. else -40.-z))
	return out

## Closed rings of points, each [half width, half height, z, squareness, y], lofted into one surface.
## UV is metres on the wall unless 'around' is set, when UV.x is the share of the way round.
static func loft(rings: Array, around := true, segs := 128, under := false, station_uv := false) -> ArrayMesh:
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var rows := rings.size()
	var cols := segs+1
	var width := 0.
	for i in range(1,rows): width += Vector2(rings[i][0]-rings[i-1][0],rings[i][2]-rings[i-1][2]).length()
	var run := 0.
	for i in rows:
		var q: Array = rings[i]
		if i>0: run += Vector2(q[0]-rings[i-1][0],q[2]-rings[i-1][2]).length()
		for j in cols:
			var p := _super(TAU*j/segs,q[0],q[1],q[3])
			p.y += q[4] if q.size()>4 else 0.
			pos.append(Vector3(p.x,p.y,q[2]))
			uv.append(Vector2(float(j)/segs,run) if around else p)
			uv2.append(Vector2(width,run/width))
	# A superellipse advances very unevenly with angle around its four axes.
	# Use the centre course as a common distance reference so panels and
	# guidance lamps remain aligned through the whole flared entrance.
	if station_uv and around:
		var ref := (rows >> 1)*cols
		var arc := PackedFloat32Array([0.])
		for j in range(1,cols):
			arc.append(arc[j-1]+pos[ref+j].distance_to(pos[ref+j-1]))
		for i in rows:
			for j in cols:
				uv[i*cols+j].x=arc[j]/arc[segs]
	var nor := _normals(pos,rows,cols,true)
	if under:                    # seen from the other side
		for k in nor.size(): nor[k] = -nor[k]
	return _surface(pos,nor,uv,uv2,rows,cols)

static func _super(a: float, hx: float, hy: float, n: float) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	return Vector2(signf(c)*hx*pow(absf(c),2./n),signf(s)*hy*pow(absf(s),2./n))

static func _normals(pos: PackedVector3Array, rows: int, cols: int, closed: bool) -> PackedVector3Array:
	var nor := PackedVector3Array()
	nor.resize(pos.size())
	var sum := 0.
	for i in rows:
		for j in cols:
			var j0 := j-1
			var j1 := j+1
			if closed:
				if j0<0: j0 = cols-2
				if j1>cols-1: j1 = 1
			else:
				j0 = maxi(j0,0)
				j1 = mini(j1,cols-1)
			var u := pos[i*cols+j1]-pos[i*cols+j0]
			var v := pos[mini(i+1,rows-1)*cols+j]-pos[maxi(i-1,0)*cols+j]
			var q := u.cross(v)
			q = q.normalized() if q.length_squared()>1e-10 else Vector3.BACK
			nor[i*cols+j] = q
			sum += q.z
	if sum<0.:
		for k in nor.size(): nor[k] = -nor[k]
	return nor

## A tapered blade along a path, in the section of the Kestrel's collar: dark inlay on the 'face' side,
## pearl behind. Half widths and half thicknesses are given per point.
static func blade(path: PackedVector3Array, face: PackedVector3Array, wide: PackedFloat32Array, thick: PackedFloat32Array, section := 20) -> ArrayMesh:
	var n := path.size()
	var cols := section+1
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var run := PackedFloat32Array([0.])
	for i in range(1,n): run.append(run[i-1]+path[i].distance_to(path[i-1]))
	for i in n:
		var t := (path[mini(i+1,n-1)]-path[maxi(i-1,0)]).normalized()
		var f := (face[i]-t*face[i].dot(t)).normalized()
		var s := t.cross(f)
		for j in cols:
			var a := TAU*j/section
			pos.append(path[i]+s*wide[i]*sin(a)-f*thick[i]*cos(a))
			nor.append((s*sin(a)/maxf(wide[i],.01)-f*cos(a)/maxf(thick[i],.01)).normalized())
			uv.append(Vector2(run[i]/run[n-1],float(j)/section))
			uv2.append(Vector2(run[n-1],0))
	return _surface(pos,nor,uv,uv2,n,cols)

static func curve(points: Array, n: int) -> PackedVector3Array:
	# Catmull-Rom through the given points.
	var out := PackedVector3Array()
	var m := points.size()
	for k in n+1:
		var u := float(k)/n*(m-1)
		var i := mini(int(u),m-2)
		var a: Vector3 = points[maxi(i-1,0)]
		var d: Vector3 = points[mini(i+2,m-1)]
		out.append((points[i] as Vector3).cubic_interpolate(points[i+1],a,d,u-i))
	return out

static func rim(phi: float) -> Transform3D:
	return Transform3D(Station.ring_basis(phi),Station.ring_at(phi,4000,861))

# ------------------------------------------------------------------ the ring
func _skin():
	# Front and back wear the same coat. The front lower bands stop at the Bay 3 fairing.
	var gap := (PORT_X-7.)/4000.       # runs under the claw beside the fairing
	var dock := _yard("relay_shell",{"belt":Vector2(.05,.95),"deck":21.,"life":.95,"glow":Color(.40,.76,1.),"glow_b":Color(.62,.42,1.),"neon":Color(.1,.9,.8)})
	var trade := _yard("relay_shell",{"belt":Vector2(.03,.97),"deck":16.,"life":1.6,"glow":Color(1.,.58,.30),"glow_b":Color(1.,.20,.52),"neon":Color(1.,.06,.46)})
	var living := _yard("relay_shell",{"belt":Vector2(.27,.70),"deck":11.,"life":1.1,"plate":48.,"glow":Color(.66,.50,1.),"glow_b":Color(.24,.78,1.)})
	var conduit := _yard("relay_shell",{"belt":Vector2(0,0),"rails":Vector2(.5,-1),"plate":40.})
	var twin := _yard("relay_shell",{"belt":Vector2(0,0),"rails":Vector2(.34,.66),"plate":54.,"flow":-540.})
	var edge := _yard("relay_shell",{"belt":Vector2(0,0),"rails":Vector2(.72,-1),"plate":70.})
	for face in [1.,-1.]:
		var out := Vector2(0,face)
		var a := gap if face>0. else 0.
		var b := TAU-a
		var tag := "Front" if face>0. else "Back"
		# The rim rolls over from the outer skin to the face in one curve.
		var roll := PackedVector2Array()
		for k in 11:
			var w := PI*.5*k/10.
			var z := -34.+62.*sin(w)
			roll.append(Vector2(4013.-37.*(1.-cos(w)),861.+z if face>0. else -40.-z))
		_mi(sweep(roll,Vector2(.6,face*.6),a,b),edge,tag+"Rim")
		_mi(sweep(swell(20,154,10,12,face),out,a,b),dock,tag+"DockBelt")
		_mi(sweep(swell(150,214,6,32,face,2.),out,a,b),twin,tag+"Conduit")
		_mi(sweep(swell(208,392,8,14,face),out,a,b),trade,tag+"TradeBelt")
		_mi(sweep(swell(386,428,6,30,face,2.),out,a,b),conduit,tag+"Upper")
		_mi(sweep(swell(422,584,8,22,face,3.),out,a,b),living,tag+"Living")
		var lip := PackedVector2Array()
		for k in 11:
			var w := PI*.5*k/10.
			var z := 26.*cos(w)-20.*sin(w)
			lip.append(Vector2(4000.-(580.+30.*sin(w)),861.+z if face>0. else -40.-z))
		_mi(sweep(lip,Vector2(-.5,face*.5),a,b),conduit,tag+"Lip")
	# The inner skin, facing the relay: a shoulder each side of the terrace roof. Homes and parks show through
	# the roof itself. The bottom of the ring keeps its clear glass: that is the terrace you can walk (RingCity).
	var garden := _yard("relay_shell",{"belt":Vector2(.02,.98),"deck":37.,"life":1.1,"glow":Color(1.,.80,.5),"neon":Color(.05,.75,.34)})
	var shoulder := _yard("relay_shell",{"belt":Vector2(.56,.86),"rails":Vector2(.3,-1),"deck":20.,"life":1.,"plate":76.})
	for band in [[588.,852.],[270.,-31.]]:
		var inner := PackedVector2Array()
		for k in 13:
			var t := .5-.5*cos(PI*k/12.)
			inner.append(Vector2(3397.-11.*pow(1.-pow(absf(2.*t-1.),2.8),1./2.8),lerpf(band[0],band[1],t)))
		_mi(sweep(inner,Vector2(-1,0)),shoulder,"Shoulder")
	var roof := PackedVector2Array()
	for k in 9:
		var t := k/8.
		roof.append(Vector2(3395.-5.*sin(PI*t),lerpf(276.,582.,t)))
	_mi(sweep(roof,Vector2(-1,0),deg_to_rad(34.6),TAU-deg_to_rad(34.6),320),garden,"Roof")
	# The outer skin, seen from below: plating, a glazed keel gallery and two conduits.
	var keel := PackedVector2Array()
	for k in 15:
		var t := .5-.5*cos(PI*k/14.)
		keel.append(Vector2(4003.+10.*pow(1.-pow(absf(2.*t-1.),2.6),1./2.6),lerpf(-30.,851.,t)))
	_mi(sweep(keel,Vector2(1,0)),_yard("relay_shell",{"belt":Vector2(.40,.60),"rails":Vector2(.2,.8),"deck":26.,"life":.7,"plate":90.}),"Keel")

func _ribs():
	# Claws every 7.5 degrees clamp the shells and carry current from the conduits in to the relay.
	var points := [Vector3(0,-15,-96),Vector3(0,-19,-30),Vector3(0,-8,16),Vector3(0,40,38),Vector3(0,110,42),Vector3(0,200,42),Vector3(0,320,39),Vector3(0,440,41),Vector3(0,540,38),Vector3(0,600,22),Vector3(0,634,-14)]
	var path := curve(points,44)
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in path.size():
		var t := float(i)/(path.size()-1)
		var d := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		face.append(Vector3(0,-d.z,d.y))
		wide.append(lerpf(5.,17.,smoothstep(0.,.3,t))*lerpf(1.,.2,smoothstep(.45,1.,t)))
		thick.append(lerpf(3.,6.,smoothstep(0.,.2,t))*lerpf(1.,.4,smoothstep(.6,1.,t)))
	var mesh := blade(path,face,wide,thick)
	var at := []
	for k in 48:
		var f := rim(deg_to_rad(3.75+7.5*k))
		at.append(f)
		at.append(f*Transform3D(Basis(Vector3(-1,0,0),Vector3(0,1,0),Vector3(0,0,-1)),Vector3(0,0,-901)))
	_many(mesh,_yard("relay_arc",{"scales":14.,"drive":.5,"comets":1.,"speed":.22,"energy_b":Color(1.,.08,.55)}),at,"Ribs")

func _locks():
	# Freight locks: the same mouth as Bay 3 at a third of the size, in plain white light. No lane colours.
	var rings := [[40,22,20,7.],[41,23,25,6.],[45,26,33,5.],[53,32,41,3.6],[63,40,45,3.],[72,47,42,2.8],[76,50,32,2.7],[77,51,14,2.7]]
	var mesh := loft(rings,true,72,false,true)
	var at := []
	var bays := []
	for k in range(1,48):
		for face in [1.,-1.]:
			var f := rim(deg_to_rad(7.5*k))
			if face<0.: f = f*Transform3D(Basis(Vector3(-1,0,0),Vector3(0,1,0),Vector3(0,0,-1)),Vector3(0,0,-901))
			at.append(f*Transform3D(Basis.IDENTITY,Vector3(0,88,0)))
			bays.append(f*Transform3D(Basis.from_scale(Vector3(80,44,1)),Vector3(0,88,23.5)))
	_many(mesh,_yard("relay_port",{"lanes":false,"drive":.25}),at,"FreightLocks")
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_many(quad,Mats.sm("relay_lock",{"size":Vector2(80,44)}),bays,"FreightBays")

func _adverts():
	# Adverts the width of a dock, hung clear of the trade belt. None within 2 km of Bay 3: that sky is 03's.
	for n in 4:
		var at := []
		for k in range(4,46,3):
			if (k/3)%4!=n: continue
			for face in [1.,-1.]:
				var f := rim(deg_to_rad(7.5*k+3.75))
				if face<0.: f = f*Transform3D(Basis(Vector3(-1,0,0),Vector3(0,1,0),Vector3(0,0,-1)),Vector3(0,0,-901))
				at.append(f*Transform3D(Basis.IDENTITY,Vector3(0,318,74)))
		var quad := QuadMesh.new()
		quad.size = Vector2(440,220)
		var mi := Kit.multi(root,quad,Mats.sm("relay_neon",{"art":load("res://assets/ui/signs/neon_ring%d.png" % n),"energy":2.3,"plate_alpha":.55}),at,false)
		mi.name = "Adverts%d" % n
	# And five the size of a town, afloat off the far half of the rim, where they cannot be taken for the way in.
	for n in 5:
		var quad := QuadMesh.new()
		quad.size = Vector2(1040,520)
		var mi := _mi(quad,Mats.sm("relay_neon",{"art":load("res://assets/ui/signs/neon_ring%d.png" % (n%4)),"energy":1.9,"plate_alpha":.35}),"FarAdvert%d" % n,null,false)
		var turn := deg_to_rad(90.+45.*n)
		mi.transform = Transform3D(Basis.IDENTITY,Station.ring_at(turn,4460.,Station.RING_CZ))

func _radiators():
	# Eight fans of blades between the freight locks. Three rows deep, longest in the middle.
	var cols := 9
	var rows := 9
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in rows:
		var t := float(i)/(rows-1)
		# A turbine blade: straight at the root, swept with the spin, cut off square to the sweep.
		var w := lerpf(55.,21.,pow(t,1.25))
		for j in cols:
			var s := float(j)/(cols-1)*2.-1.
			pos.append(Vector3(s*w+58.*t*t,12.-404.*t+s*t*20.,-30.*t*t+5.*(1.-s*s)*(1.-.5*t)+s*t*16.))
			uv.append(Vector2(s*w,t))
			uv2.append(Vector2(w,t))
	var front := _surface(pos,_normals(pos,rows,cols,false),uv,uv2,rows,cols)
	var at := []
	for k in 8:
		for i in 7:
			var phi := deg_to_rad(22.3+45.*k+(i-3)*1.78)
			var long := [.62,.8,.92,.96,.92,.8,.62][i] as float
			for z in [-120.,-450.,-780.]:
				var f := rim(phi)
				at.append(f*Transform3D(Basis.from_scale(Vector3(1,long,1)),Vector3(0,-6,z)))
	var mat := _yard("relay_radiator",{"heat":1.})
	_many(front,mat,at,"Radiators")

func _relay():
	# The relay itself: a segmented ring that floats in the hollow and turns. Nothing touches it.
	relay = Node3D.new()
	relay.name = "Relay"
	relay.position = Vector3(0,Station.AY,Station.RING_CZ)
	root.add_child(relay)
	var n := 72
	var span := deg_to_rad(32.)
	var path := PackedVector3Array()
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in n+1:
		var t := float(i)/n
		var a := (t-.5)*span
		var d := Vector3(sin(a),-cos(a),0)
		var body := pow(sin(PI*clampf(t,.004,.996)),.42)
		path.append(d*(RELAY_R+18.*(1.-body)))
		face.append(d*.66+Vector3(0,0,.75))
		wide.append(22.+104.*body)
		thick.append(7.+19.*body)
	var mesh := blade(path,face,wide,thick,28)
	var at := []
	for k in 10: at.append(Transform3D(Basis(Vector3(0,0,1),TAU*k/10.),Vector3.ZERO))
	var mi := Kit.multi(relay,mesh,_yard("relay_arc",{"scales":26.,"drive":1.3,"comets":2.,"speed":.16,"energy_b":Color(1.,.08,.55)}),at,false)
	mi.name = "RelayArcs"
	# Energy crosses the gap to the claws.
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in 257:
		var a := TAU*i/256.
		for j in 7:
			var t := j/6.
			var r := lerpf(RELAY_R+46.,3384.,t)
			pos.append(Vector3(r*sin(a),-r*cos(a),24.*sin(PI*t)))
			nor.append(Vector3.BACK)
			uv.append(Vector2(i/256.,t))
			uv2.append(Vector2(1,t))
	var veil := _mi(_surface(pos,nor,uv,uv2,257,7),Mats.sm("relay_beam",{"form":2,"power":.8,"tint":Color(.2,.7,1.)}),"Veil",null,false)
	veil.position = relay.position

# ------------------------------------------------------------------ Bay 3
func _port():
	var mouth := st.mouth
	# The fairing: one plate swelling up to the funnel and the canopy, open at the mouth.
	var nx := 88
	var ny := 104
	var height := func(q: Vector2) -> float:
		var e := minf(PORT_X-absf(q.x),minf(q.y+114.,504.-q.y))
		var f := maxf(absf(q.x)/FUNNEL.x,0.)
		var ring := pow(pow(f,2.7)+pow(absf(q.y)/FUNNEL.y,2.7),1./2.7)
		var spine := exp(-pow(q.x/120.,2.))*smoothstep(90.,190.,q.y)
		return 4.+13.*sqrt(clampf(e/46.,0.,1.))+13.*exp(-pow(maxf(ring-1.,0.)*3.2,2.))+8.*spine
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in ny+1:
		for j in nx+1:
			var q := Vector2(lerpf(-PORT_X-3.,PORT_X+3.,float(j)/nx),lerpf(-114.,504.,float(i)/ny))
			var dx: float = height.call(q+Vector2(2,0))-height.call(q-Vector2(2,0))
			var dy: float = height.call(q+Vector2(0,2))-height.call(q-Vector2(0,2))
			var frame := Station.ring_basis(q.x/4000.)
			pos.append(Station.ring_at(q.x/4000.,4000.-(q.y+PORT_Y),861.+height.call(q)))
			nor.append(frame*Vector3(-dx/4.,-dy/4.,1).normalized())
			# Plating runs in rings round the mouth. The seam of the angle hides under the lower lip.
			var around := (pow(pow(absf(q.x)/FUNNEL.x,2.7)+pow(absf(q.y)/FUNNEL.y,2.7),1./2.7)-1.)*110.
			uv.append(Vector2(atan2(q.x,q.y)*260.,around))
			uv2.append(Vector2(260,around/260.))
			if i==ny or j==nx: continue
			var mid := q+Vector2(PORT_X/nx,309./ny)
			if pow(absf(mid.x)/(FUNNEL.x-14.),2.7)+pow(absf(mid.y)/(FUNNEL.y-12.),2.7)<1.: continue
			var k := i*(nx+1)+j
			idx.append_array(PackedInt32Array([k,k+nx+1,k+1,k+1,k+nx+1,k+nx+2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var fairing := ArrayMesh.new()
	fairing.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_mi(fairing,_yard("relay_shell",{"belt":Vector2(0,0),"rails":Vector2(.055,.21),"plate":68.,"flow":-420.}),"Fairing")
	_brow()
	# The funnel.
	port_mat = _yard("relay_port",{"lanes":true,"drive":.6})
	var rings := [[62.4,30.4,-4,9.],[63.2,31.2,4,8.],[67,35,13,6.5],[74,41,24,5.2],[86,49,36,4.2],[102,60,47,3.6],[122,72,56,3.2],[144,84,63,2.9],[166,95,66,2.8],[184,103,63,2.7],[197,109,54,2.7],[204,112,38,2.7],[206,112,6,2.7]]
	var funnel := _mi(loft(rings,true,160,false,true),port_mat,"Funnel")
	funnel.position = mouth
	preload("res://scripts/relay_port_fittings.gd").fit(root,funnel,161)
	# Port control: a dark canopy over the mouth, and the backing for the number.
	var visor := []
	for k in 10:
		var t := k/9.
		var s := cos(PI*.5*t)
		visor.append([maxf(.5,212.*s),maxf(.5,146.*s),12.+32.*sin(PI*.5*t),lerpf(2.8,2.2,t),424.-PORT_Y])
	var canopy := _mi(loft(visor,false,128),_yard("relay_shell",{"belt":Vector2(.045,2.),"deck":15.,"life":.16}),"Canopy")
	canopy.position = mouth
	# 03, large enough to read from orbit.
	var quad := QuadMesh.new()
	quad.size = Vector2(425,340)
	var number := _mi(quad,Mats.sm("relay_holo",{"art":load("res://assets/ui/signs/holo_03.png"),"energy":1.25,"lines":190.,"depth":.012}),"BayNumber",null,false)
	number.position = mouth+Vector3(0,424.-PORT_Y,84)
	# The same number again below the rim, three times the size, for a pilot still in orbit. It fades out before
	# the approach begins, so close in there is only the one over the door.
	var beacon := QuadMesh.new()
	beacon.size = Vector2(1200,960)
	var mark := _mi(beacon,Mats.sm("relay_holo",{"art":load("res://assets/ui/signs/holo_03.png"),"energy":1.7,"lines":170.,"depth":.01,"far_only":Vector2(3300,4600)}),"OrbitNumber",null,false)
	mark.position = Station.ring_at(0,4660,930)
	# Exterior cameras retain the distant sign. The pilot uses the in-visor
	# tracker on the actual portal, so a second 03 must not cover the sight.
	mark.layers = 2
	_arcs(mouth)
	_streams()

func _brow():
	# Two long blades rise from the rim, pass the mouth and fold in over the canopy.
	var path := curve([Vector3(247,-6,-6),Vector3(240,40,24),Vector3(236,120,33),Vector3(235,220,35),Vector3(234,330,38),Vector3(233,430,39),Vector3(216,528,33),Vector3(160,594,16),Vector3(96,612,2)],44)
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	var last := path.size()-1
	for i in last+1:
		var t := float(i)/last
		var d := (path[mini(i+1,last)]-path[maxi(i-1,0)]).normalized()
		face.append((Vector3(0,0,1)-d*d.z+Vector3(.25,0,0)).normalized())
		var body := pow(sin(PI*clampf(t,.01,.99)),.5)
		wide.append(2.+7.5*body)
		thick.append(1.2+3.6*body)
	var mat := _yard("relay_arc",{"scales":16.,"drive":.6,"comets":1.,"speed":.3,"energy_b":Color(1.,.08,.55)})
	arc_mats.append(mat)
	var right := blade(path,face,wide,thick)
	for i in path.size():
		path[i].x = -path[i].x
		face[i].x = -face[i].x
	_mi(right,mat,"BrowRight").transform = rim(0)
	_mi(blade(path,face,wide,thick),mat,"BrowLeft").transform = rim(0)

func _arcs(mouth: Vector3):
	# Four floating arcs, and a slim set inside them that turns the other way. Kestrel's collar, forty times over.
	for set in 2:
		var hub := Node3D.new()
		hub.name = "DockArcs%d" % set
		hub.position = mouth+Vector3(0,0,DOCK_Z-(0. if set==0 else 16.))
		root.add_child(hub)
		var n := 40
		var r := DOCK_R if set==0 else 144.
		var span := deg_to_rad(80. if set==0 else 46.)
		var path := PackedVector3Array()
		var face := PackedVector3Array()
		var wide := PackedFloat32Array()
		var thick := PackedFloat32Array()
		for i in n+1:
			var t := float(i)/n
			var a := (t-.5)*span
			var d := Vector3(cos(a),sin(a),0)
			var body := pow(sin(PI*clampf(t,.004,.996)),.55)
			path.append(d*r+Vector3(0,0,14.*(1.-body)*(1. if set==0 else -1.)))
			face.append(Vector3(0,0,.86)-d*.5)
			wide.append((4.+15.*body) if set==0 else (1.6+4.*body))
			thick.append((1.6+3.8*body) if set==0 else (.8+1.4*body))
		var mat := _yard("relay_arc",{"scales":9. if set==0 else 5.,"drive":.4,"comets":1.,"speed":.4 if set==0 else -.5,"energy_b":Color(1.,.10,.55)})
		arc_mats.append(mat)
		var at := []
		for k in 4: at.append(Transform3D(Basis(Vector3(0,0,1),TAU*k/4.+PI*.25*(1. if set==0 else 0.)),Vector3.ZERO))
		var mi := Kit.multi(hub,blade(path,face,wide,thick),mat,at,false)
		mi.name = "Arcs"
		arcs.append(hub)

func _streams():
	# The lanes: a trough of light under each path. Green runs in on the right, red runs out on the left.
	for s in [1.,-1.]:
		var pos := PackedVector3Array()
		var nor := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for i in 49:
			var t := i/48.
			var rx := 62.+38.*t
			var ry := 48.+32.*t
			for j in 13:
				var a := deg_to_rad(lerpf(-84.,-8.,j/12.))
				pos.append(Vector3(s*(18.+cos(a)*rx),-141.+sin(a)*ry,lerpf(980.,1820.,t)))
				nor.append(Vector3(-s*cos(a),-sin(a),0))
				uv.append(Vector2(j/12.,t))
				uv2.append(Vector2(1,t))
		var mat := Mats.sm("relay_beam",{"form":0,"tint":Color(.08,1.,.42) if s>0. else Color(1.,.17,.08),"speed":1. if s>0. else -1.,"power":.8,"lines":11.})
		lane_mats.append(mat)
		_mi(_surface(pos,nor,uv,uv2,49,13),mat,"LaneIn" if s>0. else "LaneOut",null,false)

static var _skiff := {}
## Local traffic: a dart in the station's own finish, 18 m long at scale 1, nose toward -z.
static func skiff(seed: int) -> Node3D:
	if _skiff.is_empty():
		var path := PackedVector3Array()
		var face := PackedVector3Array()
		var wide := PackedFloat32Array()
		var thick := PackedFloat32Array()
		for i in 25:
			var t := i/24.
			path.append(Vector3(0,.5*sin(PI*t),lerpf(-10.,8.,t)))
			face.append(Vector3.UP)
			wide.append(3.5*pow(t,.8)*lerpf(1.,.62,smoothstep(.72,1.,t))+.05)
			thick.append(1.35*pow(sin(PI*clampf(t*.86+.02,0.,1.)),.7)+.05)
		_skiff["hull"] = blade(path,face,wide,thick,16)
		var burn := SphereMesh.new()
		burn.radius = .5
		burn.height = 1.
		burn.radial_segments = 12
		burn.rings = 6
		_skiff["burn"] = burn
		_skiff["fire"] = Mats.fixture(Color(.2,.5,.9),.4,0.,Color(.45,.8,1.),7.)
		var trail := PackedVector3Array()
		var nor := PackedVector3Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		for x in [-1.45,1.45]:
			for up in [Vector3.UP,Vector3.RIGHT]:
				var k := trail.size()
				for c in [[-1.,0.],[1.,0.],[-1.,1.],[1.,1.]]:
					trail.append(Vector3(x,.1,8.2+15.*c[1])+up*c[0]*lerpf(.75,.2,c[1]))
					nor.append(Vector3.UP)
					uv.append(Vector2(c[0]*.5+.5,1.-c[1]))
				idx.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = trail
		arrays[Mesh.ARRAY_NORMAL] = nor
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = idx
		var plume := ArrayMesh.new()
		plume.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		_skiff["trail"] = plume
		_skiff["wake"] = Mats.sm("relay_beam",{"form":1,"tint":Color(.25,.65,1.),"power":3.})
		_skiff["skins"] = [Color(.17,.55,1.),Color(1.,.42,.12),Color(.1,.9,.7)].map(func(c): return _yard("relay_arc",{"scales":5.,"comets":1.,"speed":.8,"drive":.8,"energy":c}))
	var s := Node3D.new()
	for part in [[_skiff.hull,_skiff.skins[seed%3],Vector3.ZERO,Vector3.ONE],[_skiff.trail,_skiff.wake,Vector3.ZERO,Vector3.ONE],
			[_skiff.burn,_skiff.fire,Vector3(-1.45,.1,8.),Vector3(1.5,.9,.7)],[_skiff.burn,_skiff.fire,Vector3(1.45,.1,8.),Vector3(1.5,.9,.7)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.material_override = part[1]
		mi.position = part[2]
		mi.scale = part[3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(mi)
	return s

# ------------------------------------------------------------------ per frame
func tick(delta: float):
	relay.rotation.z = fposmod(relay.rotation.z+delta*deg_to_rad(.55),TAU)
	# Idle, the arcs wheel past each other. Once a ship is on the lane they close into one ring and light up.
	var want := 1. if st.guiding or st.pad_state=="launch" else 0.
	locked = move_toward(locked,want,delta*.32)
	var hold := smoothstep(0.,1.,locked)
	turn += delta*.16*(1.-hold)
	for i in 2:
		var a := turn*(1. if i==0 else -1.7)
		var rest := snappedf(a,PI*.5)
		arcs[i].rotation.z = lerp_angle(a,rest,hold)
	if hold == _drive_hold: return
	_drive_hold = hold
	for m in arc_mats: m.set_shader_parameter("drive",lerpf(.4,1.9,hold))
	port_mat.set_shader_parameter("drive",lerpf(.55,1.3,hold))
	for m in lane_mats: m.set_shader_parameter("power",lerpf(.7,1.25,hold))
