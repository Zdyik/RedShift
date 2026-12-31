extends SceneTree
## Verify actual tree distributions and distance tiers independently of GPU readback.
const Species=preload("res://worlds/brumere/forest_species.gd")
const Atlas=preload("res://worlds/brumere/atlas.gd")
class Census:
	extends "res://worlds/brumere/terrain.gd"
	var here:Vector2
	var locations:={}
	func _bind_bank(_mat:ShaderMaterial)->void: pass
	func _add(batches:Dictionary,kind:String,style:int,t:Transform3D)->void:
		super._add(batches,kind,style,t)
		if kind not in Species.KINDS:return
		if not locations.has(kind):locations[kind]=[]
		locations[kind].append(here+Vector2(t.origin.x,t.origin.z))
	func count(stop:int)->Dictionary:
		locations.clear()
		var centre:=atlas.stops[stop]
		var home:=(centre/96.).round()*96.
		for j in [-1,0]:
			for i in [-1,0]:
				here=home+Vector2(i,j)*96.
				var k:=Vector3i(roundi(here.x),roundi(here.y),96)
				var patch:=Node3D.new()
				var body:=StaticBody3D.new()
				patch.add_child(body)
				var points:=PackedVector3Array()
				var fields:=PackedVector2Array()
				for y in STRIDE:
					for x in STRIDE:
						var q:=Vector2(x*4,y*4)
						points.append(Vector3(q.x,atlas.sample(here+q).x,q.y))
						fields.append(Vector2.ZERO)
				_scatter(patch,k,points,body,fields,PackedVector2Array())
				patch.free()
		var result:={}
		for kind:String in locations:
			var best:=1e8
			var point:=Vector2.ZERO
			for q:Vector2 in locations[kind]:
				if q.distance_squared_to(centre)<best:point=q;best=q.distance_squared_to(centre)
			result[kind]=locations[kind].size()
			print("Site ",stop," ",kind," count ",result[kind]," nearest ",point," offset ",point-centre)
		return result

var failures:=0

func verify_grasses(sward)->void:
	sward.build(true)
	var arrays:Array=sward.leaves.surface_get_arrays(0)
	var tags:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var roots:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var faces:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var census:={}
	for i in range(0,faces.size(),3):
		var tag:=roundi(tags[faces[i]].r*8.)
		census[tag]=census.get(tag,0)+1
		check(roots[faces[i]]==roots[faces[i+1]] and roots[faces[i]]==roots[faces[i+2]],"floating grass")
	check(census.get(1,0)>1300 and census.get(4,0)>225 and census.get(5,0)>150,"missing species")
	check(sward.habitat(1.,.0,.0,0.)==sward.SHORE,"salt marsh")
	check(sward.habitat(41.,.0,.41,0.)==sward.WOOD,"closed canopy")
	check(sward.habitat(31.,.0,.03,0.)==sward.PASTURE,"grassland")
	check(sward.habitat(179.,.0,.03,0.)==sward.RIDGE,"uplands")
	check(sward.habitat(71.,.34,.03,0.)==sward.RIDGE,"steep")
	print("Grass close cell triangles per family ",census)
func check(ok:bool,msg:String)->void:
	if ok:return
	if failures<12:printerr("FAIL ",msg)
	failures+=1

func _initialize()->void:
	var world:=Census.new()
	verify_grasses(world.sward)
	world.atlas=Atlas.new()
	for kind in ["birch","alder","scots"]:
		for t in 3:
			var sizes:=[]
			for lod in 3:
				var mesh:=world.flora.mesh(kind,t,lod)
				var arrays:=mesh.surface_get_arrays(0)
				var faces:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
				var geometry:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
				var tips:=0
				var fruit:=0
				for j in geometry.size():
					check(geometry[j].is_finite(),"Invalid vertex")
					if tags[j].x>=10.5:tips+=1
					if tags[j].x==15.:fruit+=1
				for i in faces:check(i>=0 and i<geometry.size(),"Index outside canopy")
				sizes.append(faces.size()/3)
				check(tips>600 if lod==0 else tips==0,"fine tier "+kind)
				check(fruit>0 if kind=="alder" and lod==0 else fruit==0,"cones "+kind)
			check(sizes[0]>sizes[1] and sizes[1]>sizes[2],"distance order "+kind)
			print(kind,t," triangles ",sizes)
	var plain:=world.count(6)
	var ridge:=world.count(7)
	var bay:=world.count(8)
	check(plain.get("birch",0)>0,"no birch in lowland")
	check(bay.get("alder",0)>0,"no alder along water")
	check(ridge.get("scots",0)>0,"no highland pines")
	check(plain.get("scots",0)==0 and ridge.get("alder",0)==0,"specialists outside habitat")
	world.lake.free()
	world.surf.free()
	world.free()
	print("Brumere botany ",failures," failures")
	quit(failures)
