extends RefCounted
## Imported CC0 meshes. Assemble each closed case once per world, preserving
## local hinges and handles. All copies of a given finish share a draw stream.
const Batch = preload("batch.gd")
const Instruments = preload("instruments.gd")
const Footings = preload("counter_footings.gd")
const CASES = preload("goods/vintage_suitcase/vintage_suitcase_1k.gltf")
const LANTERN = preload("goods/Lantern_01/Lantern_01_1k.gltf")
const SOURCES = {
	"case": CASES, "trunk": CASES,
	"chest": preload("goods/wooden_crate_01/wooden_crate_01_1k.gltf"),
	"basket": preload("goods/wicker_basket_01/wicker_basket_01_1k.gltf")
}
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const RIM = Color("332e28")
const GILT = Color("ab804c")
const OAK = Color("6a4029")
const INK = Color("202d2e")

static func _assemble(b: Batch, kind: String) -> void:
	var scene: Node3D = SOURCES[kind].instantiate()
	var mesh: Mesh
	var mat: Material
	var combined := SurfaceTool.new()
	combined.begin(Mesh.PRIMITIVE_TRIANGLES)
	for child: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		# The two skins in the suitcase pack are adjacent complete models.
		if kind=="case" and not "_01_" in child.name: continue
		if kind=="trunk" and not "_02_" in child.name: continue
		mat = child.get_active_material(0)
		if kind=="basket":
			mesh = child.mesh
		else:
			combined.append_from(child.mesh,0,child.transform)
	if not mesh: mesh = combined.commit()
	scene.free()
	assert(mesh and mat,"Missing freight mesh: "+kind)
	b.palette.meshes[kind] = mesh
	b.palette[kind] = mat

static func hurricane(b: Batch, p: Vector3) -> void:
	if not b.palette.has("burner"):
		var source := LANTERN.instantiate()
		for part: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
			if "glass" in part.name:
				b.palette.meshes.chimney_bell = part.mesh
				var glass := ShaderMaterial.new()
				glass.shader = preload("hurricane.gdshader")
				for key in ["deposits","scratches","touch"]:
					glass.set_shader_parameter(key,b.palette.surface.get_shader_parameter(key))
				b.palette.chimney_bell = glass
			else:
				b.palette.meshes.burner = part.mesh
				var metal := part.get_active_material(0).duplicate() as BaseMaterial3D
				metal.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				metal.refraction_enabled = false
				b.palette.burner = metal
		source.free()
	var spin := Basis(Y,-.49)
	for kind in ["burner","chimney_bell"]:
		b.part(kind,p,Vector3.ONE*1.61,Color.WHITE,kind,spin)
	# The wire cage overhangs the smaller rolled circular base.
	var diameter := .0972*1.61
	Footings.place(b,p,spin,diameter,diameter,.069,true,.58)
	var light := OmniLight3D.new()
	light.name = "HurricaneLamp"
	light.position = p+b.shift+Y*.15
	light.light_color = Color("ffba72")
	light.light_energy = .39
	light.light_size = .039
	light.light_specular = .13
	light.light_volumetric_fog_energy = .14
	light.omni_attenuation = 1.17
	light.omni_range = 2.83
	light.distance_fade_enabled = true
	light.distance_fade_begin = 17.
	light.distance_fade_length = 9.
	b.root.add_child(light)
	# A side opening below the rim casts the shadows of the string and
	# the parcel stack. Reuse the station's limited shadow slots.
	b.task(p+Y*.14-X*.093,p-X*.36,Color("ffbe73"),.21,1.31,62.,.032,
			Color("8c5031"),.74)

## Place by bottom centre and overall length in metres. Return the point
## that supports another object. A protruding latch cannot support a tray.
static func place(b: Batch, kind: String, ground: Vector3, length: float, yaw := 0.,
		on_trolley := false) -> Vector3:
	if not b.palette.meshes.has(kind): _assemble(b,kind)
	var bounds: AABB = b.palette.meshes[kind].get_aabb()
	var scale := length/bounds.size.x
	var size := bounds.size*scale
	var bottom := bounds.get_center()-Y*bounds.size.y*.5
	var frame := Basis(Y,yaw)
	b.part(kind,ground-frame*bottom*scale,Vector3.ONE*scale,Color.WHITE,kind,frame)
	# Dimensions below are taken from the first two millimetres of the
	# corresponding source scans, relative to the bottom centre used above.
	match kind:
		"case","trunk":
			# The skin hangs above four studs. Keep just a broad, weak term
			# under the case, and put the short-range loss at each stud.
			Footings.place(b,ground,frame,.638*scale,.184*scale,.066*scale,false,.16)
			for x: float in [-.2604,.2594]:
				for z: float in [-.0471,.0621]:
					var pin := ground+frame*Vector3(x,0.,z)*scale
					Footings.place(b,pin,frame,.012*scale,.012*scale,.019*scale,true,.43)
		"basket":
			Footings.place(b,ground,frame,.329*scale,.251*scale,.037*scale,false,.33)
		"chest":
			if on_trolley:
				Footings.place(b,ground-frame.z*.008*scale,frame,.682*scale,.381*scale,.052*scale,false,.37)
			else:
				b.footprint(ground,length*1.39,size.z*1.68,.72,.09,yaw,Vector2(.682,.381)*scale)
			# The latch sits 12.7 mm above the planks before scaling.
			return ground+Y*(.3369*scale)
	return ground+Y*size.y

static func parcels(b: Batch, p: Vector3, yaw: float) -> void:
	place(b,"basket",p,.473,yaw)
	var frame := Basis(Y,yaw)
	for i in 3:
		var box := p+Y*(.045+.052*i)+frame*X*(i-1)*.018
		var turn := yaw+.085*sin(4.1*i)
		var axis := Basis(Y,turn)
		b.box(box,Vector3(.297,.05,.196),Color("b79a71") if i!=1 else Color("997250"),"paper",turn)
		b.box(box,Vector3(.004,.052,.198),OAK,"rope",turn)
		b.box(box,Vector3(.299,.052,.004),OAK,"rope",turn)
		b.box(box+Y*.026+axis*Vector3(.066,0.,-.045),Vector3(.093,.002,.059),Color("d4c4a4"),"paper",turn)
		b.part("cylinder",box+Y*.027,Vector3(.033,.007,.031),Color("6f281d"),"wax")

static func trolley(b: Batch, p: Vector3, city: int) -> void:
	# Handcart parked parallel to the station railings, with a clear aisle on
	# both sides. The undercarriage persists beyond the small hardware range.
	var fittings: Batch = b.detail(p+Y*.7,38.)
	var cargo: Batch = b.detail(p+Y*.8,76.)
	var bed := p+Y*.57
	b.solid(p+Y*.68,Vector3(2.23,1.36,1.03))
	b.footprint(p,3.34,1.88,.68,.24)
	for i in 6:
		b.box(bed-Y*.033+Z*(i-2.5)*.138,Vector3(2.24,.064,.135),OAK.lightened(.023*(i%3)),"wood")
	for side: float in [-1.,1.]:
		b.box(bed+Z*.421*side-Y*.06,Vector3(2.31,.119,.046),INK,"enamel")
		var axle := p+X*side*.774+Y*.255
		b.rod(axle-Z*.525,axle+Z*.525,.042,RIM,"iron")
		for face: float in [-1.,1.]:
			# Hang the axle inside the rotating wheel. The straps terminate
			# on a bearer beneath the deck, not in the plane of the spokes.
			var flange := axle+Z*face*.353
			b.rod(flange-Z*face*.046,flange+Z*face*.073,.066,INK,"iron")
			b.box(flange+Y*.23,Vector3(.46,.04,.112),INK,"iron")
			for s: float in [-1.,1.]:
				var shoe := flange+X*s*.188+Y*.224
				b.beam(flange+X*s*.035+Y*.026,shoe,.046,.047,RIM,"iron")
				fittings.box(shoe-Y*.015,Vector3(.073,.032,.066),INK,"iron")
				var pin := shoe+Y*.033+Z*face*.099
				fittings.rod(pin,pin+Z*face*.009,.014,GILT,"brass")
			var clamp_plate := axle+Y*.254+Z*face*.448
			fittings.box(clamp_plate,Vector3(.454,.089,.01),RIM,"iron")
			fittings.rod(flange+Z*face*.065,flange+Z*face*.093,.06,GILT,"brass")
			var hub := axle+Z*face*.497
			b.part("torus",hub,Vector3(.51,.83,.51),RIM,"iron",Basis(X,PI*.5))
			b.rod(hub-Z*.05,hub+Z*.05,.075,INK,"iron")
			b.footprint(hub-Y*.255,.54,.209,.82,.85,0.,Vector2(.061,.038))
			fittings.rod(hub,hub+Z*face*.069,.046,GILT,"brass")
			for j in 5:
				var u := X.rotated(Z,j*PI/5.)*.214
				fittings.rod(hub-u,hub+u,.012,INK,"iron")
			for j in 6:
				var stud := hub+Z*face*.048+X.rotated(Z,TAU*j/6.)*.054
				fittings.rod(stud,stud+Z*face*.007,.0065,GILT,"brass")
		var rail := bed-X*1.072+Z*side*.37
		b.rod(rail-Y*.1,rail+Y*.64,.027,INK,"iron")
		b.rod(rail+Y*.64,rail+Y*.73-X*.186,.027,INK,"iron")
		fittings.rod(rail+Y*.58,rail+Y*.636,.034,GILT,"brass")
		for j in 13:
			if absf(absf(j-6)*.173-.774)<.227: continue
			var pin := bed+Z*side*.441-Y*.049+X*(j-6)*.173
			fittings.rod(pin,pin+Z*side*.011,.011,GILT,"brass")
	b.rod(bed+Y*.73-X*1.258+Z*.37,bed+Y*.73-X*1.258-Z*.37,.034,OAK,"wood")
	var plate := bed+Z*.45-Y*.05
	fittings.box(plate,Vector3(.59,.112,.012),GILT,"brass")
	Instruments.print_mark(fittings,plate+Z*.00625,Z,Y,"PARCELS   %03d"%(137+city*43),.504,.072,INK,false)
	# The boards are 64 mm thick and centred 33 mm below the frame datum.
	var boards := bed-Y*.001
	var top := place(cargo,"chest",boards+X*.52-Z*.07,1.036,.053,true)
	place(cargo,"case" if city%2 else "trunk",boards-X*.571-Z*.111,.798,.076)
	place(cargo,"trunk" if city%2 else "case",boards-X*.538+Z*.207,.669,-.05)
	parcels(fittings,top-X*.115-Z*.041,-.12)
	hurricane(fittings,top+X*.245+Z*.052)
	# Fold the docket over the rounded lid. Its face, printed ink and
	# retaining tacks follow the same frame as the scanned chest.
	var paper := Color("c4aa81")
	var lid := Basis(Y,.053)
	var lip := top+lid*Vector3(-.182,.00084,.2252)
	var back := lip-lid.z*.032
	fittings.part("box",back,Vector3(.224,.0017,.065),paper,"paper",lid)
	const TURN := .0116
	for j in 5:
		var angle := (j+.5)*PI*.1
		var joint := lip+Y*TURN*(cos(angle)-1.)+lid.z*TURN*sin(angle)
		fittings.part("box",joint,Vector3(.224,.0017,.00392),paper,"paper",lid*Basis(X,angle))
	for side: float in [-1.,1.]:
		var tack := back+lid.x*side*.091
		fittings.rod(tack,tack+Y*.003,.0054,GILT,"brass")
	var docket := lip+lid.z*TURN-Y*(TURN+.063)
	fittings.part("box",docket,Vector3(.224,.126,.0018),paper,"paper",lid)
	Footings.place(fittings,docket-lid.z*.0015,lid*Basis(X,PI*.5),.224,.126,.005,false,.31)
	Instruments.print_mark(fittings,docket+lid.z*.00111,lid.z,Y,"VIA RAIL\nB  %04d"%(3571+city),.176,.047,INK,false)
