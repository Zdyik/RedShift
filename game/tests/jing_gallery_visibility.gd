extends SceneTree
## Inspect the actual far index sets and the 2.6 km view across the pass.
const Atlas=preload("res://worlds/jing/atlas.gd")
const Ground=preload("res://worlds/jing/terrain.gd")
const District=preload("res://worlds/jing/districts.gd")
const Houses=preload("res://worlds/jing/architecture.gd")
var errors:=0
var levels:=0

func _initialize(): run.call_deferred()

func check(ok:bool,why:String)->void:
	if ok:return
	if errors<6:printerr("FAIL ",why)
	errors+=1

func rails(prototype:ArrayMesh,high:bool)->void:
	var data:=prototype.surface_get_arrays(0)
	var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var rails_by_vertex:=PackedByteArray()
	rails_by_vertex.resize(verts.size())
	# Both lips of the outer handrail are supported over a real deck.
	for j in verts.size():
		var p:=verts[j]
		var storey:=roundi((p.y-2.61)/4.48)
		if storey<1 or storey>6:continue
		if roundi(colors[j].a*255.)%32!=Houses.POST: continue
		var half:=5.-.38*storey
		if absf(absf(p.y-2.61-4.48*storey)-.057)<.002 and absf(absf(p.x)-half-.964)<.002 and absf(p.z)>half+.8:
			rails_by_vertex[j]=1<<(storey-1)
	var lods:Array=prototype.get("_surfaces")[0].get("lods",[])
	for i in range(-2,lods.size(),2):
		var mask:=0
		if i<0:
			for j:int in data[Mesh.ARRAY_INDEX]:mask |= rails_by_vertex[j]
		else:
			var indices:PackedByteArray=lods[i+1]
			var short:=verts.size()<=65536
			for j in range(0,indices.size(),2 if short else 4):
				var idx:=indices.decode_u16(j) if short else indices.decode_u32(j)
				mask |= rails_by_vertex[idx]
		check(mask==63,"lost a gallery in profile %s tier %d"%[high,i])
		levels+=1

func run()->void:
	var houses:=Houses.new()
	for detail in 3:rails(houses.mesh("pagoda",0,detail),false)
	houses.set_photo(true)
	for style in 3:rails(houses.projected("pagoda",style),true)
	var atlas:=Atlas.new()
	var ground:=Ground.new()
	ground.setup(atlas)
	root.add_child(ground)
	var district:=District.new()
	district.ground=ground
	district.atlas=atlas
	root.add_child(district)
	for key:Vector2i in Atlas.CITIES:
		var pos:Vector2=atlas.sites[key].pos
		for distance in [2150.,2170.,2610.,3320.]:
			district.plan(pos+Vector2.DOWN*distance)
			var total:=0
			var missing:=0
			for page:Vector2i in district.layouts[key]:
				for item:Array in district.pages[page]:
					if item[0] not in ["house","shop","pagoda","hall","tower","wall","gate","pavilion"]:continue
					total+=1
					if not district.wanted.has(page):missing+=1
			check(total>250 and missing==0,"city %s at %d m, missing %d of %d"%[key,distance,missing,total])
			print("RESIDENT ",key," at ",distance," m, ",total," models, missing ",missing)
		district.plan(pos+Vector2.DOWN*5200.)
		check(not district.layouts.has(key),"distant city retained")
	district.queue_free()
	ground.queue_free()
	for j in 6:await process_frame
	print("GALLERIES ",levels," profiles, ",errors," failures")
	quit(int(errors>0))
