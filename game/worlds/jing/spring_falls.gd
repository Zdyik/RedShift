extends RefCounted
## All springs share the stream mesh, crests and mist. Motions use the shader
## clock so the world can rebase and unload without particle state.
const UP := Vector3.UP
const NO_CAST := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const FLOW: Image = preload("spring_flow.res")
const BED = "res://worlds/brumere/nature/trackbed/gravel_stones_"
var water := ArrayMesh.new()
var spray := ShaderMaterial.new()
var glints := ShaderMaterial.new()
var drops := MultiMesh.new()
var puff := QuadMesh.new()
var wet_stone: ShaderMaterial
var fine: bool
var compact_stone: ArrayMesh
var bed := ArrayMesh.new()
var splinters := ArrayMesh.new()
var flecks:=QuadMesh.new()
var bubbles:=MultiMesh.new()
var strikes:=MultiMesh.new()
var crests: MultiMesh
var pressure: ImageTexture
var table: ImageTexture
var xyz := PackedVector3Array()
var uvs := PackedVector2Array()
var idx := PackedInt32Array()

func _init(material: ShaderMaterial, premium:=true) -> void:
	fine=premium
	material.set_shader_parameter("photo",fine)
	table = ImageTexture.create_from_image(_surface_profile())
	spray.shader = preload("spring_spray.gdshader")
	puff.material = spray
	puff.size = Vector2.ONE
	# A single analytic parcel mesh follows every spring. The wet rocks,
	# shallow water and detailed breakup retain their own shorter ranges.
	glints.shader=preload("fall_drops.gdshader")
	drops.mesh=QuadMesh.new()
	drops.mesh.material=glints
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.instance_count=3072 if fine else 830
	for i in drops.instance_count:drops.set_instance_transform(i,Transform3D.IDENTITY)
	drops.custom_aabb=AABB(Vector3(-56.,-218.,-14.),Vector3(112.,225.,122.))
	for surface:ShaderMaterial in [material,spray,glints]:
		surface.set_shader_parameter("reach_map",table)
	_impact_mesh()
	material.set_shader_parameter("pressure_map",pressure)
	preload("res://scripts/ripple_spectrum.gd").bind(material)
	material.set_shader_parameter("foam_film",preload("river_foam.res"))
	material.render_priority = -4
	var bottom := ShaderMaterial.new()
	bottom.shader=preload("spring_bed.gdshader")
	bottom.set_shader_parameter("reach_map",table)
	bottom.set_shader_parameter("grit",preload(BED+"diff_2k.jpg"))
	bottom.set_shader_parameter("pits",preload(BED+"nor_gl_2k.jpg"))
	bottom.set_shader_parameter("relief",preload(BED+"disp_2k.jpg"))
	_grid(64 if fine else 24,120 if fine else 42,-1)
	_finish(bed,bottom)
	_grid(128 if fine else 36,240 if fine else 64,-1)
	# Each channel starts as a thin double-sided film and rolls into a
	# complete tube. The two charts touch all along the release line.
	var lanes:=32 if fine else 16
	for lane in lanes:_grid(8 if fine else 6,114 if fine else 67,lane,lanes)
	_finish(water,material)
	if not fine:
		# Retain one imported boulder (including its native LOD chain)
		# without initialising the entire high-detail geology library.
		var src:Node=preload("materials/scans/boulder_01_1k.gltf").instantiate()
		compact_stone=src.find_children("*","MeshInstance3D",true,false)[0].mesh
		src.free()
		return
	var droplets := ShaderMaterial.new()
	droplets.shader=preload("spring_breakup.gdshader")
	droplets.render_priority=5
	droplets.set_shader_parameter("reach_map",table)
	droplets.set_shader_parameter("pressure_map",pressure)
	# Unit quadrilateral for a droplet, a curved short strip for a finger.
	# The shader projects each one along its instantaneous velocity.
	for i in 9088:
		var count:=6 if i<384 else 1
		for j in count+1:
			for side in 2:
				var k:=xyz.size()
				xyz.append(Vector3(side-.5,float(j)/count,i))
				uvs.append(Vector2(side,float(j)/count))
				if side==0 and j<count:
					idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	_finish(splinters,droplets)
	var scum:=ShaderMaterial.new()
	scum.shader=preload("spring_flecks.gdshader")
	var trails:=ImageTexture.create_from_image(FLOW.get_meta("tracks"))
	scum.set_shader_parameter("paths",trails)
	var cap:=ShaderMaterial.new()
	crests=preload("crest_parcels.gd").make(cap,928,AABB(Vector3(-3.,-.8,-10.),Vector3(6.,3.,12.)))
	cap.set_shader_parameter("cascade",true)
	cap.set_shader_parameter("paths",trails)
	cap.set_shader_parameter("reach_map",table)
	cap.set_shader_parameter("pressure_map",pressure)
	scum.set_shader_parameter("reach_map",table)
	scum.set_shader_parameter("pressure_map",pressure)
	scum.render_priority=1
	flecks.material=scum
	bubbles.mesh=flecks
	bubbles.transform_format=MultiMesh.TRANSFORM_3D
	bubbles.instance_count=3840
	for i in bubbles.instance_count:bubbles.set_instance_transform(i,Transform3D.IDENTITY)
	bubbles.custom_aabb=AABB(Vector3(-3.,-.5,-10.),Vector3(6.,2.,12.))

# At a hydraulic jump a one-cell depth change can be taller than the cell
# is wide. Resolve the rounded toe over neighbouring wet cells. Keep the
# solver velocities, depths, entrainment history and dry banks untouched.
static func _surface_profile() -> Image:
	var render_map := Image.create_from_data(128,480,false,Image.FORMAT_RGBAH,FLOW.get_data())
	for y in range(2,238):
		for x in range(2,126):
			var q := FLOW.get_pixel(x,y)
			if q.a<.007: continue
			var mass := 4.
			var level := q.r*mass
			for step: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var wall := FLOW.get_pixel(x+step.x,y+step.y)
				if wall.a<.007:continue
				var edge := FLOW.get_pixel(x+2*step.x,y+2*step.y)
				level += wall.r*2.
				mass += 2.
				if edge.a>.007:
					level += edge.r
					mass += 1.
			q.r=level/mass
			render_map.set_pixel(x,y,q)
	return render_map

# The same boulders as the shallow-water solver. Drive a pressure ridge
# only where an approaching parcel still carries enough momentum. Store
# the crest, the two shoulders and the arc phase on its native grid.
func _impact_mesh() -> void:
	var rocks: PackedFloat32Array=FLOW.get_meta("rocks")
	var impulses:=Image.create_empty(128,240,false,Image.FORMAT_RGBAH)
	var sources: Array[Color]=[]
	for i in range(0,rocks.size(),5):
		var centre:=Vector2(rocks[i],rocks[i+1])
		var r:=Vector2(rocks[i+2],rocks[i+3])
		var q:=FLOW.get_pixel(int((centre.x+2.)*32),maxi(0,int((centre.y-r.y-.18)*32)))
		var head:=q.b*q.b/(2.*9.81)
		if q.b<1.2 or q.a<.025: continue
		sources.append(Color(centre.x,centre.y-7.5,r.x,r.y))
		for y in range(maxi(0,int((centre.y-r.y-.48)*32)),mini(240,int((centre.y+r.y+.57)*32))):
			for x in range(maxi(0,int((centre.x-r.x-.52+2.)*32)),mini(128,int((centre.x+r.x+.52+2.)*32))):
				var d:=(Vector2((x+.5)/32.-2.,(y+.5)/32.)-centre)/r
				var a:=atan2(d.x,-d.y)
				var gap:=(d.length()-1.)*minf(r.x,r.y)
				var crest:=exp(-pow((gap-.035)/.107,2.))*smoothstep(-.12,.92,cos(a))
				var wing:=exp(-pow((gap-.084)/.17,2.))*smoothstep(.32,.91,absf(sin(a)))
				var gain:=minf(1.,head*1.47)
				var old:=impulses.get_pixel(x,y)
				if gain*(crest+wing)>old.r+old.g:
					impulses.set_pixel(x,y,Color(gain*crest,gain*wing,centre.y-7.5,a))
	pressure=ImageTexture.create_from_image(impulses)
	var shader:=ShaderMaterial.new()
	shader.shader=preload("spring_strike.gdshader")
	shader.set_shader_parameter("reach_map",table)
	shader.set_shader_parameter("pressure_map",pressure)
	shader.set_shader_parameter("foam_film",preload("river_foam.res"))
	shader.render_priority=3
	# The main lobes have a closed cross section. Reserve UV.x >= 2
	# for those lobes. Smaller airborne flecks still become landing rings.
	const Jets=preload("breaking_water.gd")
	for i in 24:
		Jets.append_volume(xyz,uvs,idx,Vector2(2+i,0.),12)
	for i in range(24,24+652):
		var v:=xyz.size()
		for p in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
			xyz.append(Vector3(p.x,p.y,i))
			uvs.append(p)
		idx.append_array(PackedInt32Array([v,v+2,v+1,v+1,v+2,v+3]))
	var mesh:=ArrayMesh.new()
	_finish(mesh,shader)
	strikes.mesh=mesh
	strikes.transform_format=MultiMesh.TRANSFORM_3D
	strikes.use_custom_data=true
	strikes.instance_count=sources.size()
	for i in sources.size():
		strikes.set_instance_transform(i,Transform3D.IDENTITY)
		strikes.set_instance_custom_data(i,sources[i])
	strikes.custom_aabb=AABB(Vector3(-3.,-.5,-9.),Vector3(6.,2.6,11.))

func _grid(cols: int,rows: int,lane: int,lanes:=0) -> void:
	for j in rows+1:
		for i in cols+1:
			var u:=float(i)/cols
			var t:=float(j)/rows
			var k:=xyz.size()
			var p:=Vector2((u-.5)*4.,(t-1.)*7.5)
			if lane>=0:
				var span:=3./lanes
				p=Vector2((lane+.5-.5*cos(u*TAU))*span-1.5,t*(.45+.55*t))
			xyz.append(Vector3(u,t,lane))
			uvs.append(p)
			if j<rows and i<cols:
				idx.append_array(PackedInt32Array([k,k+cols+1,k+1,k+1,k+cols+1,k+cols+2]))

func _finish(mesh: ArrayMesh,mat: ShaderMaterial) -> void:
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=xyz
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,mat)
	xyz.clear()
	uvs.clear()
	idx.clear()

func time_of_day(index: int) -> void:
	strikes.mesh.surface_get_material(0).set_shader_parameter("sky_energy",[1.,.51,.068,.82][index])
	if fine:splinters.surface_get_material(0).set_shader_parameter("sky_energy",[1.,.51,.068,.82][index])
	var sky:Color=[
		Color(.64,.72,.75),Color(.67,.45,.34),Color(.032,.062,.098),Color(.63,.66,.67)
	][index]
	for mist:ShaderMaterial in [spray,glints]:
		mist.set_shader_parameter("sun_axis",preload("daylight.gd").sun_vector(index))
		mist.set_shader_parameter("daylight",[1.,.75,.0,.55][index])
		mist.set_shader_parameter("sky_tint",Vector3(sky.r,sky.g,sky.b))

func _batch(parent: Node3D,mesh: Mesh,poses: Array[Transform3D],reach: float,bank := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.use_custom_data = bank
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		if bank:
			var p := poses[i].origin
			mm.set_instance_custom_data(i,Color(p.x,p.y,p.z,1.))
	var obj := MultiMeshInstance3D.new()
	obj.multimesh = mm
	obj.visibility_range_end = reach
	obj.visibility_range_end_margin = 16.
	parent.add_child(obj)
	return obj

func place(group: Node3D, pos: Vector3, drop: float, scan: Mesh=null, fern: Mesh=null) -> void:
	if not scan:scan=compact_stone
	var out := pos.normalized()
	var root := Node3D.new()
	root.name = "MountainSpring"
	root.transform = Transform3D(Basis(UP.cross(out),UP,out),pos)
	group.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(group.position+pos)
	var size_ratio := clampf(pos.length()/23.92,.72,1.12)
	var scale_x := size_ratio*1.42
	var phase := rng.randf()*TAU
	var length := size_ratio*rng.randf_range(6.1,8.2)
	# Water disperses into cloud before reaching roofs or the ground.
	var params := Vector4(drop,scale_x,length,phase)
	var sheet := MeshInstance3D.new()
	sheet.mesh = water
	sheet.custom_aabb = AABB(Vector3(-42.,-drop-5.,-12.),Vector3(84.,drop+10.,92.))
	sheet.cast_shadow = NO_CAST
	sheet.set_instance_shader_parameter("stream",params)
	root.add_child(sheet)
	if fine:
		var lace:=MultiMeshInstance3D.new()
		lace.multimesh=bubbles
		lace.set_instance_shader_parameter("stream",params)
		lace.cast_shadow=NO_CAST
		lace.visibility_range_end=21.
		root.add_child(lace)
		var patch:=preload("crest_parcels.gd").attach(root,crests,17.)
		patch.set_instance_shader_parameter("stream",params)
		var splash:=MultiMeshInstance3D.new()
		splash.name="StoneImpacts"
		splash.multimesh=strikes
		splash.set_instance_shader_parameter("stream",params)
		splash.cast_shadow=NO_CAST
		splash.visibility_range_end=29.
		root.add_child(splash)
	for mesh: ArrayMesh in ([bed,splinters] if fine else [bed]):
		var extra:=MeshInstance3D.new()
		extra.mesh=mesh
		extra.name="Riverbed" if mesh==bed else "Breakup"
		extra.custom_aabb=sheet.custom_aabb
		extra.cast_shadow=NO_CAST
		extra.visibility_range_end=88. if mesh==bed else 62.
		extra.visibility_range_end_margin=6.
		extra.set_instance_shader_parameter("stream",params)
		root.add_child(extra)

	# Raised spring lips, a split rock over the source, and low banks.
	# Yaw is applied after fitting each scan to its target extent.
	var bounds := scan.get_aabb()
	var rocks: Array[Transform3D] = []
	for side: float in [-1.,1.]:
		for j in 9:
			var t := j/8.
			var z := -length*t
			var bend := sin(t*6.1+phase)*.45*t
			var span := 1.38-.63*t+.38*sin(PI*t)
			var x := (bend+side*(span+rng.randf_range(-.09,.21)))*scale_x
			var height := rng.randf_range(.34,.79)
			if j==8: height = 1.65
			var size := Vector3(rng.randf_range(.9,1.38)*scale_x,height*1.23,rng.randf_range(1.14,1.7)*scale_x)
			var turn := Basis(UP,rng.randf_range(-.54,.54)+PI*(j%2))
			var b := turn.scaled_local(size/bounds.size)
			rocks.append(Transform3D(b,Vector3(x,height*.25+.071,z)-b*bounds.get_center()))
		# Wedge a lower overlapping course into the cracks, including the
		# outside of the bend where the free surface rises against the bank.
		for j in 23:
			var t:=float(j)/22.
			var s:=float(j)*2.16+phase+side
			var bend:=sin(t*6.1+phase)*.45*t
			var w:=1.38-.63*t+.38*sin(PI*t)
			var x:float=(bend+side*(w+.034+.077*sin(s)))*scale_x
			var size:=Vector3((.65+.25*sin(s*.67))*scale_x,.49+.18*cos(s),(.79+.12*sin(s))*scale_x)
			var b:=Basis(UP,.42*sin(s)).scaled_local(size/bounds.size)
			rocks.append(Transform3D(b,Vector3(x,.235+.076*sin(s*.74),-length*t)-b*bounds.get_center()))
	var cover := Basis(UP,.12).scaled_local(Vector3(2.51*scale_x,1.15,1.54)/bounds.size)
	var source := Vector3(.45*sin(6.1+phase)*scale_x,.8,-length-.08)
	rocks.append(Transform3D(cover,source-cover*bounds.get_center()))
	# The twelve submerged and emergent obstructions used by the solver.
	# Keep the random stream for vegetation independent of their count.
	var stones: PackedFloat32Array=FLOW.get_meta("rocks")
	for i in range(0,stones.size(),5):
		var t:=1.-stones[i+1]/7.5
		var x:float=(stones[i]+sin(t*6.1+phase)*.45*t)*scale_x
		var h:=stones[i+4]
		var size:=Vector3(stones[i+2]*scale_x*2.32,h*1.82,stones[i+3]*length/7.5*2.27)
		var b:=Basis(UP,sin(2.79*i)*.32).scaled_local(size/bounds.size)
		var pos_m:=Vector3(x,.023+.148*t+.412*h,-length*t)
		rocks.append(Transform3D(b,pos_m-b*bounds.get_center()))
	# Undercut rock below the brink hides the open reverse side of
	# the riverbed. The ledge remains clear of the falling trajectory.
	for i in 9:
		var a:=float(i)*3.97+phase
		var size:=Vector3((.91+.22*cos(a))*scale_x,.91+.36*sin(a),1.39+.16*cos(a*4.))
		var b:=Basis(UP,.41*sin(a)).scaled_local(size/bounds.size)
		var side:=smoothstep(1.8,3.9,absf(i-4.))
		var c:=Vector3((i-4.)*.46*scale_x,-.46*size.y+.025+.23*side,.09+.061*cos(a))
		rocks.append(Transform3D(b,c-b*bounds.get_center()))
	# Set the two overhanging shoulders into the ledge rather than
	# leaving a slice of the underside suspended over the cliff face.
	for sign_x: float in [-1.,1.]:
		var b:=Basis(UP,.24*sign_x).scaled_local(Vector3(1.94*scale_x,1.59,1.74)/bounds.size)
		var centre:=Vector3(sign_x*1.71*scale_x,-.52,-.13)
		rocks.append(Transform3D(b,centre-b*bounds.get_center()))
	# Damp, stepped rock shoulders shelter the sides of the discharge.
	for side:float in [-1.,1.]:
		for step in 4:
			var sway:=sin(2.51*step+phase)
			var size:=Vector3(1.84+.54*sway,1.72+.38*side,2.37+.69*sway)
			var b:=(Basis(UP,.28*side+sway*.3)*Basis(Vector3.RIGHT,-.21+.16*sway)).scaled_local(size/bounds.size)
			var ledge:=Vector3(side*(1.48*scale_x+.53+.28*sway),-1.04-step*.9,.23+.28*sway-.27*step)
			rocks.append(Transform3D(b,ledge-b*bounds.get_center()))
	preload("rock_contacts.gd").batch(root,scan,rocks,"SpringBank",520)
	var bank := _batch(root,scan,rocks,365.,true)
	bank.lod_bias = .19 if fine else .057
	if not wet_stone:
		var material: StandardMaterial3D = scan.surface_get_material(0)
		wet_stone = ShaderMaterial.new()
		wet_stone.shader = preload("spring_stone.gdshader")
		wet_stone.set_shader_parameter("reach_map",table)
		wet_stone.set_shader_parameter("pressure_map",pressure)
		wet_stone.set_shader_parameter("albedo_map",material.albedo_texture)
		wet_stone.set_shader_parameter("pore_map",material.normal_texture)
		wet_stone.set_shader_parameter("arm_map",material.roughness_texture)
	bank.material_override = wet_stone
	bank.set_instance_shader_parameter("stream",params)
	bank.set_instance_shader_parameter("outward",Vector2(out.x,out.z))

	# Fronds rooted on solid ground soften the transition into the turf.
	# Keep the mouth clear where the island rim is exposed to the air.
	var shoots: Array[Transform3D] = []
	for side: float in [-1.,1.]:
		for j in 18:
			var t := rng.randf_range(.29,1.04)
			var x := (sin(t*6.1+phase)*.45*t + side*(2.14-.62*t+rng.randf_range(-.13,1.02)))*scale_x
			var b := Basis(UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.73,1.73)*scale_x)
			shoots.append(Transform3D(b,Vector3(x,-.025,-length*t)))
	if fern:_batch(root,fern,shoots,61.).lod_bias = .31

	# Particle seeds come from INSTANCE_ID, stable across origin changes.
	var motes: Array[Transform3D] = []
	for i in (108 if fine else 64):
		motes.append(Transform3D.IDENTITY)
	var glimmer:=MultiMeshInstance3D.new()
	glimmer.name="FallingSpray"
	glimmer.multimesh=drops
	glimmer.custom_aabb=sheet.custom_aabb
	glimmer.cast_shadow=NO_CAST
	glimmer.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	glimmer.visibility_range_end=171.
	glimmer.set_instance_shader_parameter("stream",params)
	root.add_child(glimmer)
	var cloud := _batch(root,puff,motes,1180.)
	cloud.cast_shadow = NO_CAST
	cloud.custom_aabb = AABB(Vector3(-52.,-drop-18.,-20.),Vector3(104.,drop+41.,121.))
	cloud.set_instance_shader_parameter("stream",params)
