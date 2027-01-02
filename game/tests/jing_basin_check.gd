extends SceneTree
const Atlas=preload("res://worlds/jing/atlas.gd")
const District=preload("res://worlds/jing/districts.gd")
const Ground=preload("res://worlds/jing/terrain.gd")
var failures:=0
func _initialize():run.call_deferred()

func check(ok:bool,label:String):
	if ok:return
	if failures<8:printerr("FAIL ",label)
	failures+=1

func run():
	for photo in [false,true]:
		var atlas:=Atlas.new()
		atlas.photo=photo
		var ground:=Ground.new()
		ground.setup(atlas)
		root.add_child(ground)
		var district:=District.new()
		district.ground=ground
		district.atlas=atlas
		district.settlements.set_photo(photo)
		root.add_child(district)
		for kind in ["s_pond","s_canal","s_well"]:
			for lod in 3:
				var mesh:=district.settlements.mesh(kind,0,lod)
				var last:=mesh.get_surface_count()-1
				check(last==2,"missing surface "+kind)
				check(mesh.surface_get_material(last)==district.settlements._street.pools.water,"not water")
				var bounds:=mesh.get_aabb()
				var span:=Vector2(152.,16.) if kind=="s_canal" else Vector2(12.,20.)
				if kind!="s_well":
					check(bounds.size.x<span.x+.06 and bounds.size.z<span.y+.06,"wall outside "+kind)
					# A sideways strip through the water is visible even if below its surface.
					var solid:=mesh.surface_get_arrays(0)
					var tags:PackedByteArray=solid[Mesh.ARRAY_CUSTOM0]
					var v:PackedVector3Array=solid[Mesh.ARRAY_VERTEX]
					for i in v.size():
						if roundi(tags[4*i+3]*32./255.)!=2:continue
						check(absf(v[i].x)>span.x*.5-.39 or absf(v[i].z)>span.y*.5-.39,"stray wall")
				var arrays:=mesh.surface_get_arrays(last)
				check(arrays[Mesh.ARRAY_VERTEX].size()>8,"water grid")
				check(mesh==district.settlements.mesh(kind,1,lod),"unshared mesh")
		var counts:={}
		var wet_sites:=0
		for key:Vector2i in atlas.sites:
			district._layout(key)
			if not district.basins[key].is_empty():wet_sites+=1
			for page:Vector2i in district.layouts[key]:
				for item in district.pages[page]:
					var kind:String=item[0]
					if kind not in ["s_pond","s_well","s_canal"]:continue
					counts[kind]=counts.get(kind,0)+1
					var t:Transform3D=item[2]
					t.origin+=Vector3(page.x*64.,0.,page.y*64.)
					var solid:=StaticBody3D.new()
					district._append({},solid,kind,0,t)
					check(solid.get_child_count()>=4,"missing collider "+kind)
					if kind!="s_well":
						check(solid.get_child_count()==5,"water sealed")
						var span:=District.Basin.POND if kind=="s_pond" else District.Basin.CANAL
						for sample in [Vector3(0,.085,0),Vector3(span.x-.09,.12,span.y-.09),Vector3(-span.x+.08,.11,.0)]:
							var p:Vector3=t*sample
							check(district.in_basin(Vector2(p.x,p.z),p.y),"lost water "+str(key))
							check(not district.in_basin(Vector2(p.x,p.z),p.y+.55),"wet above pool")
					solid.free()
			district.pages.clear()
			district.layouts.clear()
			district.basins.erase(key)
		print("BASINS photo=",photo," sites=",atlas.sites.size()," pond/canal sites=",wet_sites," counts=",counts)
		district.queue_free()
		ground.queue_free()
		await process_frame
		await process_frame
	print("BASIN CHECK ",failures," failures")
	quit(int(failures!=0))
