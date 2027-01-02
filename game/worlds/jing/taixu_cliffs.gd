extends RefCounted
## The island caps keep the authored landings. Broken rock underneath
## comes from the same closed, pre-baked surface for contact and display.
const Contacts=preload("rock_contacts.gd")
const SCARPS:=[preload("materials/taixu_sill0.res"),preload("materials/taixu_sill1.res"),preload("materials/taixu_sill2.res")]
const ROOTS:=[preload("materials/taixu_roots0.res"),preload("materials/taixu_roots1.res"),preload("materials/taixu_roots2.res")]
var granite:=ShaderMaterial.new()
var vines:=ShaderMaterial.new()

func _init() -> void:
	granite.shader=preload("taixu_granite.gdshader")
	preload("geology.gd").mineral_maps(granite)
	granite.set_shader_parameter("marble",preload("materials/forest/marble_cliff_03_diff_2k.jpg"))
	granite.set_shader_parameter("cleavage",preload("materials/forest/marble_cliff_03_nor_gl_2k.jpg"))
	granite.set_shader_parameter("weather",preload("materials/forest/marble_cliff_03_arm_2k.jpg"))
	granite.set_shader_parameter("strata",preload("materials/forest/marble_cliff_03_disp_2k.jpg"))
	vines.shader=preload("taixu_roots.gdshader")
	vines.set_shader_parameter("branch",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
	vines.set_shader_parameter("blade",preload("materials/forest/island_tree_02_leaves_diff_1k.jpg"))
	vines.set_shader_parameter("coverage",preload("materials/forest/island_tree_02_leaves_alpha_1k.jpg"))
	vines.set_shader_parameter("veins",preload("materials/forest/island_tree_02_leaves_nor_gl_1k.jpg"))

func mount(group:Node3D,isle:MeshInstance3D,form:int,district,photo:bool) -> void:
	var side:=isle.get_node("IslandStrata") as MeshInstance3D
	Contacts.batch(group,side.mesh,[isle.transform],"FlightWall",1450)
	var mass:=MeshInstance3D.new()
	mass.name="PendantCliffs"
	mass.mesh=SCARPS[form]
	mass.material_override=granite
	mass.transform=isle.transform
	mass.lod_bias=.79 if photo else .43
	group.add_child(mass)
	Contacts.batch(group,SCARPS[form],[isle.transform],"FlightCliffs",13200)
	var hanging:=MeshInstance3D.new()
	hanging.mesh=ROOTS[form]
	hanging.name="ClingingRoots"
	hanging.material_override=vines
	hanging.extra_cull_margin=.52
	hanging.lod_bias=.65 if photo else .32
	hanging.visibility_range_end=595. if photo else 326.
	hanging.visibility_range_end_margin=14.
	mass.add_child(hanging)
	if "garden" in district:
		_grow(group,isle.transform,SCARPS[form].get_meta("sockets"),district,photo)

func _grow(group:Node3D,pose:Transform3D,sockets:PackedVector3Array,district,photo:bool) -> void:
	var trunks:=StaticBody3D.new()
	trunks.name="LedgePines"
	group.add_child(trunks)
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(group.position)
	var stands:=[[],[]]
	var scale_m:=pose.basis.y.length()
	var mouth:=.62025 if is_equal_approx(scale_m,1.) else (.2994 if is_equal_approx(scale_m,.72) else -.249)
	for point in sockets:
		var p:=pose*point
		var out:=p.slide(Vector3.UP).normalized()
		var angle:=atan2(out.x,out.z)
		var gap:=absf(wrapf(angle-mouth,-PI,PI))
		if is_equal_approx(scale_m,1.):gap=minf(gap,absf(wrapf(angle+mouth,-PI,PI)))
		# Leave a window for the streams and a clear passage at either bridge.
		if gap<.27 or (absf(out.z)<.21 and p.y> -8.):continue
		var age:=1 if rng.randf()<.53 else 2
		var size:=rng.randf_range(.46,.94)*scale_m
		var lift:=(Vector3.UP+out*rng.randf_range(.63,1.93)).normalized()
		var tilt:=Basis(Quaternion(Vector3.UP,lift))*Basis(Vector3.UP,rng.randf()*TAU)
		var frame:=Transform3D(tilt.scaled_local(Vector3.ONE*size),p-out*.26-Vector3.UP*.16)
		stands[age-1].append(frame)
		district.trunks.fit(trunks,"pine",age,frame,photo)
		if trunks.get_child_count()>=(18 if photo else 10):break
	const Forge=preload("res://scripts/relay_forge.gd")
	for age in [1,2]:
		var frames:Array=stands[age-1]
		if not frames.is_empty():
			var pine:Mesh=district.garden.mesh("pine",age,1 if photo else 2)
			Forge.many(group,"CliffPine%d"%age,pine,null,frames,[],0.,true,1.)
