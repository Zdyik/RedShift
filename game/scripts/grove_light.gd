extends RefCounted
## Sparse, near-field tree list. One address per metre in a 256 m torus.
## Both planets shift by multiples of 512 m. The outer band of stems only
## supplies neighbours, so moving the working set cannot cut a visible pair.
const SIDE := 256
const CAPACITY := 8192
const BIN := 16
const RADIUS := 110.
const REACH := 26.
var table := Image.create(SIDE,SIDE+64,false,Image.FORMAT_RGBAF)
var texture := ImageTexture.create_from_image(table)
var materials: Array[ShaderMaterial] = []
var patches := {}
var enabled := true
var dirty := false
var centre := Vector2.INF
var count := 0
var pairs := 0
var elapsed_us := 0

class Stem:
	var at: Vector2
	var centre: Vector3
	var radius: float
	var vertical: float
	var density: float
	var cell: Vector2i
	var slot: int

func set_enabled(value: bool) -> void:
	enabled = value
	for mat in materials: mat.set_shader_parameter(&"grove_light",value)

func retire(key: Variant) -> void:
	if not patches.has(key): return
	if not dirty:
		for stem:Stem in patches[key]:
			if stem.at.distance_squared_to(centre)<=RADIUS*RADIUS:
				dirty=true
				break
	patches.erase(key)

func focus(at: Vector2) -> void:
	var next := at.snapped(Vector2(16,16))
	if next!=centre:
		centre=next
		dirty=true

func record(key: Variant, corner: Vector2, kind: String, poses: Array, mesh: Mesh, surface:=0) -> void:
	if poses.is_empty() or not mesh or surface>=mesh.get_surface_count(): return
	var material := mesh.surface_get_material(surface) as ShaderMaterial
	if not material: return
	if material not in materials:
		materials.append(material)
		material.set_shader_parameter(&"grove_neighbours",texture)
		material.set_shader_parameter(&"grove_light",enabled)
	var box:=mesh.get_aabb()
	var size:=box.size
	var evergreen:=kind in ["pine","scots","juniper","dawn_redwood"]
	var weeping:=kind=="willow"
	var wide:=kind=="banyan"
	var ratio:=.57 if evergreen or weeping else .68
	var spread:=.43 if evergreen else (.46 if wide else .42)
	var density:=.8 if evergreen else (.53 if weeping else (.82 if wide else .68))
	var patch:Array=patches.get(key,[])
	for pose:Transform3D in poses:
		var tree:=Stem.new()
		tree.at=corner+Vector2(pose.origin.x,pose.origin.z)
		var top:=size.y*pose.basis.y.length()
		var shift:=pose.basis*Vector3(box.get_center().x,0.,box.get_center().z)
		tree.centre=Vector3(tree.at.x+shift.x,pose.origin.y+ratio*top,tree.at.y+shift.z)
		tree.radius=clampf(spread*.5*(size.x*pose.basis.x.length()+size.z*pose.basis.z.length()),.75,10.)
		tree.vertical=clampf(top*(1.-ratio),1.,11.)
		tree.density=density
		tree.cell=Vector2i((tree.at+Vector2.ONE*.5).floor().posmod(SIDE))
		patch.append(tree)
		if tree.at.distance_squared_to(centre)<=RADIUS*RADIUS: dirty=true
	patches[key]=patch

func publish() -> void:
	if not dirty: return
	var start:=Time.get_ticks_usec()
	dirty=false
	var trees:Array[Stem]=[]
	var bins:={}
	var keys:=patches.keys()
	keys.sort()
	for key in keys:
		for stem:Stem in patches[key]:
			if stem.at.distance_squared_to(centre)>RADIUS*RADIUS: continue
			if trees.size()>=CAPACITY: break
			stem.slot=trees.size()
			trees.append(stem)
			var cell:=Vector2i((stem.at/BIN).floor())
			if not bins.has(cell): bins[cell]=[]
			bins[cell].append(stem)
	if trees.is_empty() and count==0: return
	table.fill(Color(0.,0.,0.,0.))
	count=trees.size()
	pairs=0
	for tree in trees:
		# Each entry is shared across receivers. Store the stem and the
		# asymmetric horizontal crown offset separately to reject self hits.
		var pos:=tree.at.posmod(256.)
		var delta:=Vector2(tree.centre.x,tree.centre.z)-tree.at
		var ix:=tree.slot%128*2
		var iy:=SIDE+tree.slot/128
		table.set_pixel(ix,iy,Color(pos.x,tree.centre.y,pos.y,tree.radius))
		table.set_pixel(ix+1,iy,Color(delta.x,tree.vertical,delta.y,tree.density))
		if tree.at.distance_squared_to(centre)>(RADIUS-REACH)*(RADIUS-REACH):continue
		var rank:=Vector4.ZERO
		var ids:=Color(0.,0.,0.,0.)
		var low:=Vector2i(((tree.at-Vector2.ONE*REACH)/BIN).floor())
		var high:=Vector2i(((tree.at+Vector2.ONE*REACH)/BIN).floor())
		for z in range(low.y,high.y+1):
			for x in range(low.x,high.x+1):
				var candidates:Variant=bins.get(Vector2i(x,z))
				if not candidates: continue
				for other:Stem in candidates:
					if tree.cell==other.cell: continue
					var d2:=other.at.distance_squared_to(tree.at)
					if d2>REACH*REACH: continue
					var dy:float=other.centre.y-tree.centre.y
					var radius2:=other.radius*other.radius
					var score:=radius2*other.density/(d2+radius2+dy*dy*.64)
					if score<=maxf(.009,rank.w): continue
					var j:=3
					while j>0 and rank[j-1]<score:
						ids[j]=ids[j-1]
						rank[j]=rank[j-1]
						j-=1
					rank[j]=score
					ids[j]=float(other.slot+1)
		if ids.r>0.:
			table.set_pixelv(tree.cell,ids)
			pairs+=1
	texture.update(table)
	elapsed_us=Time.get_ticks_usec()-start
